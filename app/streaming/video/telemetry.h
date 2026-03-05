#pragma once

#include <QObject>
#include <QNetworkAccessManager>
#include <QNetworkRequest>
#include <QNetworkReply>
#include <QJsonObject>
#include <QJsonDocument>
#include <QUrl>
#include <QVariantMap>
#include <QSettings>

class TelemetryWorker : public QObject {
    Q_OBJECT

public:
    explicit TelemetryWorker(QObject* parent = nullptr);
    void setHostAddress(QString address);

public slots:
    void initAuth();
    void sendTelemetry(QVariantMap stats);
    void checkAndAuthenticate();

private:
    void showPinDialog(bool registered);
    void saveToken(const QString& token);

    QNetworkAccessManager* m_Nam;
    QString m_HostAddress;
    QString m_SessionToken;
    QString m_DeviceId;
};
