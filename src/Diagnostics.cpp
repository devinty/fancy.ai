#include "Diagnostics.h"

#include <QDir>
#include <QFile>
#include <QLockFile>
#include <QMutex>
#include <QStandardPaths>
#include <cstdio>

namespace {
QString logPath;
QMutex logMutex;
constexpr qint64 logLimit = 2 * 1024 * 1024;

void logMessage(QtMsgType type, const QMessageLogContext &context, const QString &message)
{
    const auto line = qFormatLogMessage(type, context, message).toUtf8() + '\n';
    QMutexLocker guard(&logMutex);
    std::fwrite(line.constData(), 1, line.size(), stderr);
    std::fflush(stderr);
    if (logPath.isEmpty())
        return;

    QLockFile lock(logPath + ".lock");
    if (!lock.tryLock(0))
        return;
    QFile file(logPath);
    if (file.size() + line.size() > logLimit) {
        const auto previous = logPath + ".1";
        if (QFile::exists(previous))
            QFile::remove(previous);
        if (!file.rename(previous))
            return;
        file.setFileName(logPath);
    }
    if (file.open(QIODevice::WriteOnly | QIODevice::Append,
                  QFileDevice::ReadOwner | QFileDevice::WriteOwner))
        file.write(line);
}
}

QString startDiagnostics()
{
    const auto data = QStandardPaths::writableLocation(QStandardPaths::AppLocalDataLocation);
    if (!data.isEmpty() && QDir().mkpath(data + "/logs")) {
        QFile file(data + "/logs/fancy.ai.log");
        if (file.open(QIODevice::WriteOnly | QIODevice::Append,
                      QFileDevice::ReadOwner | QFileDevice::WriteOwner))
            logPath = file.fileName();
    }
    if (qEnvironmentVariableIsEmpty("QT_MESSAGE_PATTERN"))
        qSetMessagePattern("%{time yyyy-MM-ddTHH:mm:ss.zzz} [%{pid}] %{type} %{category}: %{message}");
    qInstallMessageHandler(logMessage);
    if (logPath.isEmpty())
        qWarning("Could not open the diagnostics log. Logging to stderr.");
    return logPath;
}
