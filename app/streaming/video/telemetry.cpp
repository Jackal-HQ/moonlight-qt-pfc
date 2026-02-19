#include "telemetry.h"

TelemetryWorker::TelemetryWorker(QObject* parent) : QObject(parent) {
    m_Nam = new QNetworkAccessManager(this);
}

void TelemetryWorker::setHostAddress(QString address) {
    m_HostAddress = address;
}

void TelemetryWorker::sendTelemetry(QVariantMap stats) {
    if (m_HostAddress.isEmpty()) return;

    QString urlStr = QString("http://%1:47999/telemetry").arg(m_HostAddress);
    QUrl url(urlStr);

    QNetworkRequest request(url);
    request.setHeader(QNetworkRequest::ContentTypeHeader, "application/json");

    QJsonObject json = QJsonObject::fromVariantMap(stats);
    QJsonDocument doc(json);

    QNetworkReply* reply = m_Nam->post(request, doc.toJson());

    // --- NEW: LOGGING ---
    // This will print "Telemetry Error: ..." to the Application Output in Qt Creator if it fails
    connect(reply, &QNetworkReply::finished, [reply, urlStr](){
        if (reply->error() != QNetworkReply::NoError) {
            qWarning() << "TELEMETRY ERROR:" << reply->errorString() << "Dest:" << urlStr;
        } else {
            // Uncomment this if you want to see successes too
            // qDebug() << "Telemetry sent successfully to" << urlStr;
        }
        reply->deleteLater();
    });
    // --------------------
}
