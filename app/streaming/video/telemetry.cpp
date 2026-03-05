#include "telemetry.h"

#include <QDialog>
#include <QVBoxLayout>
#include <QLabel>
#include <QLineEdit>
#include <QPushButton>
#include <QApplication>
#include <QEventLoop>
#include <QRegularExpression>
#include <QRegularExpressionValidator>
#include <QFont>
#include <QUuid>

TelemetryWorker::TelemetryWorker(QObject* parent) : QObject(parent) {
    m_Nam = new QNetworkAccessManager(this);
}

void TelemetryWorker::setHostAddress(QString address) {
    m_HostAddress = address;
}

// ─────────────────────────────────────────────
// initAuth
// Called once after setHostAddress().
// Loads a saved token from QSettings if one exists for this host,
// otherwise triggers the /auth/status check → PIN dialog flow.
// ─────────────────────────────────────────────
void TelemetryWorker::initAuth() {
    QSettings settings("Moonlight", "Telemetry");
    m_DeviceId = settings.value("device_id").toString();
    if (m_DeviceId.isEmpty()) {
        m_DeviceId = QUuid::createUuid().toString(QUuid::WithoutBraces);
        settings.setValue("device_id", m_DeviceId);
    }
    QString savedHost  = settings.value("host").toString();
    QString savedToken = settings.value("token").toString();

    if (!savedToken.isEmpty() && savedHost == m_HostAddress) {
        // Have a saved token for this host — use it directly.
        // If it has expired the server will return 401 and we'll re-auth then.
        m_SessionToken = savedToken;
        qDebug() << "Telemetry: loaded saved session token for" << m_HostAddress;
    } else {
        // No saved token — check registration status then show PIN dialog
        QMetaObject::invokeMethod(this, "checkAndAuthenticate", Qt::QueuedConnection);
    }
}

// ─────────────────────────────────────────────
// checkAndAuthenticate
// Hits /auth/status to find out if this client is registered,
// then shows the appropriate PIN dialog (setup vs login).
// ─────────────────────────────────────────────
void TelemetryWorker::checkAndAuthenticate() {
    if (m_HostAddress.isEmpty()) return;

    QUrl statusUrl(QString("http://%1:47999/auth/status").arg(m_HostAddress));
    QNetworkRequest req(statusUrl);
    req.setRawHeader("X-Device-ID", m_DeviceId.toUtf8());
    req.setTransferTimeout(5000);
    QNetworkReply* reply = m_Nam->get(req);

    connect(reply, &QNetworkReply::finished, [this, reply]() {
        reply->deleteLater();

        if (reply->error() != QNetworkReply::NoError) {
            qWarning() << "Telemetry: auth status check failed:" << reply->errorString();
            qWarning() << "Telemetry: running without auth (data will not be saved)";
            return;
        }

        QJsonObject json = QJsonDocument::fromJson(reply->readAll()).object();
        bool registered  = json["registered"].toBool();

        // Must show dialog on the main/UI thread
        QMetaObject::invokeMethod(qApp, [this, registered]() {
            showPinDialog(registered);
        }, Qt::QueuedConnection);
    });
}

// ─────────────────────────────────────────────
// showPinDialog
// Blocks until the user submits a PIN or skips.
// On success the token is saved to QSettings and m_SessionToken is set.
// ─────────────────────────────────────────────
void TelemetryWorker::showPinDialog(bool registered) {
    QDialog dialog;
    dialog.setWindowTitle(registered ? "Telemetry Login" : "Set Up Telemetry PIN");
    dialog.setFixedWidth(320);
    dialog.setWindowFlags(dialog.windowFlags() | Qt::WindowStaysOnTopHint);

    QVBoxLayout* layout = new QVBoxLayout(&dialog);
    layout->setSpacing(10);
    layout->setContentsMargins(20, 20, 20, 20);

    // Title
    QLabel* titleLabel = new QLabel(registered ? "Telemetry Authentication" : "Set Up Telemetry PIN");
    QFont titleFont = titleLabel->font();
    titleFont.setPointSize(12);
    titleFont.setBold(true);
    titleLabel->setFont(titleFont);
    titleLabel->setAlignment(Qt::AlignCenter);
    layout->addWidget(titleLabel);

    // Subtitle
    QLabel* subLabel = new QLabel(registered
                                      ? "Enter your PIN to authenticate with the telemetry server."
                                      : "Choose a 4–8 digit PIN.\nYou'll need this on each new device.");
    subLabel->setWordWrap(true);
    subLabel->setAlignment(Qt::AlignCenter);
    subLabel->setStyleSheet("color: #888;");
    layout->addWidget(subLabel);

    layout->addSpacing(4);

    // PIN input
    QLineEdit* pinInput = new QLineEdit();
    pinInput->setEchoMode(QLineEdit::Password);
    pinInput->setPlaceholderText("Enter PIN (4–8 digits)");
    pinInput->setMaxLength(8);
    pinInput->setAlignment(Qt::AlignCenter);
    pinInput->setStyleSheet("font-size: 18px; padding: 6px;");
    // Only allow digits
    pinInput->setInputMethodHints(Qt::ImhDigitsOnly);
    QRegularExpressionValidator* validator = new QRegularExpressionValidator(
        QRegularExpression("[0-9]{0,8}"), pinInput);
    pinInput->setValidator(validator);
    layout->addWidget(pinInput);

    // Confirm input (setup only)
    QLineEdit* confirmInput = nullptr;
    if (!registered) {
        confirmInput = new QLineEdit();
        confirmInput->setEchoMode(QLineEdit::Password);
        confirmInput->setPlaceholderText("Confirm PIN");
        confirmInput->setMaxLength(8);
        confirmInput->setAlignment(Qt::AlignCenter);
        confirmInput->setStyleSheet("font-size: 18px; padding: 6px;");
        QRegularExpressionValidator* v2 = new QRegularExpressionValidator(
            QRegularExpression("[0-9]{0,8}"), confirmInput);
        confirmInput->setValidator(v2);
        layout->addWidget(confirmInput);
    }

    // Error label
    QLabel* errorLabel = new QLabel();
    errorLabel->setStyleSheet("color: #e05555;");
    errorLabel->setAlignment(Qt::AlignCenter);
    errorLabel->setWordWrap(true);
    errorLabel->hide();
    layout->addWidget(errorLabel);

    layout->addSpacing(4);

    // Action button
    QPushButton* actionBtn = new QPushButton(registered ? "Login" : "Set PIN");
    actionBtn->setStyleSheet(
        "QPushButton { background: #2d7dd2; color: white; padding: 8px; border-radius: 4px; }"
        "QPushButton:disabled { background: #555; }"
        );
    layout->addWidget(actionBtn);

    // Skip button
    QPushButton* skipBtn = new QPushButton("Skip (telemetry will be disabled)");
    skipBtn->setFlat(true);
    skipBtn->setStyleSheet("color: #666; font-size: 11px;");
    layout->addWidget(skipBtn);

    connect(skipBtn, &QPushButton::clicked, &dialog, &QDialog::reject);

    // Submit logic — runs a synchronous-style auth POST using a local event loop
    connect(actionBtn, &QPushButton::clicked, [&]() {
        QString pin = pinInput->text().trimmed();

        if (pin.length() < 4) {
            errorLabel->setText("PIN must be at least 4 digits.");
            errorLabel->show();
            return;
        }
        if (!registered && confirmInput && pin != confirmInput->text().trimmed()) {
            errorLabel->setText("PINs do not match.");
            errorLabel->show();
            return;
        }

        actionBtn->setEnabled(false);
        actionBtn->setText("Please wait...");
        errorLabel->hide();

        QString endpoint = registered ? "/auth/login" : "/auth/setup";
        QUrl url(QString("http://%1:47999%2").arg(m_HostAddress).arg(endpoint));
        QNetworkRequest req(url);
        req.setRawHeader("X-Device-ID", m_DeviceId.toUtf8());
        req.setHeader(QNetworkRequest::ContentTypeHeader, "application/json");
        req.setTransferTimeout(5000);

        QJsonObject payload;
        payload["pin"] = pin;
        QNetworkReply* authReply = m_Nam->post(req, QJsonDocument(payload).toJson());

        // Use a local event loop so the dialog stays responsive
        QEventLoop loop;
        connect(authReply, &QNetworkReply::finished, &loop, &QEventLoop::quit);
        loop.exec();

        int status = authReply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        QJsonObject respJson = QJsonDocument::fromJson(authReply->readAll()).object();
        authReply->deleteLater();

        if (status == 200 && respJson.contains("token")) {
            m_SessionToken = respJson["token"].toString();
            saveToken(m_SessionToken);
            qDebug() << "Telemetry: authenticated successfully";
            dialog.accept();
        } else {
            QString errMsg = respJson["error"].toString();
            if (errMsg.isEmpty()) errMsg = QString("Server returned HTTP %1").arg(status);
            errorLabel->setText(errMsg);
            errorLabel->show();
            actionBtn->setEnabled(true);
            actionBtn->setText(registered ? "Login" : "Set PIN");
        }
    });

    // Also trigger on Enter key in PIN field
    connect(pinInput, &QLineEdit::returnPressed, actionBtn, &QPushButton::click);
    if (confirmInput) {
        connect(confirmInput, &QLineEdit::returnPressed, actionBtn, &QPushButton::click);
    }

    dialog.exec();
}

// ─────────────────────────────────────────────
// saveToken
// Persists token + host to QSettings so it survives app restarts.
// ─────────────────────────────────────────────
void TelemetryWorker::saveToken(const QString& token) {
    QSettings settings("Moonlight", "Telemetry");
    settings.setValue("token", token);
    settings.setValue("host", m_HostAddress);
}

// ─────────────────────────────────────────────
// sendTelemetry
// Called every stats window from ffmpeg.cpp via QMetaObject::invokeMethod.
// Silently skips if no token (user skipped auth).
// Re-triggers auth if server returns 401 (token expired).
// ─────────────────────────────────────────────
void TelemetryWorker::sendTelemetry(QVariantMap stats) {
    if (m_HostAddress.isEmpty()) return;

    // No token = user skipped, don't send
    if (m_SessionToken.isEmpty()) return;

    QString urlStr = QString("http://%1:47999/telemetry").arg(m_HostAddress);
    QUrl url(urlStr);
    QNetworkRequest request;
    request.setUrl(url);
    request.setHeader(QNetworkRequest::ContentTypeHeader, "application/json");
    request.setRawHeader("Authorization",
                         QString("Bearer %1").arg(m_SessionToken).toUtf8());
    request.setRawHeader("X-Device-ID", m_DeviceId.toUtf8());
    request.setTransferTimeout(3000);

    QJsonObject json = QJsonObject::fromVariantMap(stats);
    QNetworkReply* reply = m_Nam->post(request, QJsonDocument(json).toJson());

    connect(reply, &QNetworkReply::finished, [this, reply, urlStr]() {
        int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();

        if (status == 401) {
            // Token expired — clear it and re-authenticate
            qWarning() << "Telemetry: session expired, re-authenticating...";
            m_SessionToken.clear();
            QSettings settings("Moonlight", "Telemetry");
            settings.remove("token");
            QMetaObject::invokeMethod(this, "checkAndAuthenticate", Qt::QueuedConnection);
        } else if (reply->error() != QNetworkReply::NoError) {
            qWarning() << "TELEMETRY ERROR:" << reply->errorString() << "Dest:" << urlStr;
        }

        reply->deleteLater();
    });
}
