#ifndef TELEMETRY_H
#define TELEMETRY_H

#endif // TELEMETRY_H

#pragma once

#include <QObject>
#include <QNetworkAccessManager>
#include <QNetworkRequest>
#include <QNetworkReply>
#include <QJsonObject>
#include <QJsonDocument>
#include <QUrl>
#include <QVariantMap>

class TelemetryWorker : public QObject {
    Q_OBJECT // This macro is what causes the linker errors if not handled correctly
public:
    explicit TelemetryWorker(QObject* parent = nullptr);
    void setHostAddress(QString address);

public slots:
    void sendTelemetry(QVariantMap stats);

private:
    QNetworkAccessManager* m_Nam;
    QString m_HostAddress;
};
