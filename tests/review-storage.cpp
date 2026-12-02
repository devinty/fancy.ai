#include "../src/Backend.h"

#include <QCoreApplication>
#include <QFile>
#include <QJsonDocument>
#include <QJsonArray>
#include <QJsonObject>
#include <QTemporaryDir>

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    QCoreApplication::setApplicationName("fancy.ai-storage-test");
    QCoreApplication::setOrganizationName("fancy.ai-tests");
    QTemporaryDir directory;
    if (!directory.isValid())
        return 1;
    qputenv("XDG_CONFIG_HOME", directory.filePath("config").toUtf8());

    Backend backend;
    const auto openError = backend.openDatabase(QUrl::fromLocalFile(directory.path()));
    if (!openError.isEmpty()) {
        qWarning() << openError;
        return 2;
    }

    const QJsonObject review{{"questions", QJsonArray{QJsonObject{{"prompt", "Synthetic test prompt"}}}}};
    const QJsonObject original{{"bank", QJsonArray{}}, {"lastResult", QJsonObject{{"sessionId", "attempt"}}},
        {"lastReview", review}, {"attemptReviews", QJsonObject{{"attempt", review}}}};
    const auto bytes = QJsonDocument(original).toJson();
    const auto path = directory.filePath("library.json");
    QFile legacy(path);
    if (!legacy.open(QIODevice::WriteOnly) || legacy.write(bytes) != bytes.size())
        return 3;
    legacy.close();

    const auto digest = [](const QString &json) { return QJsonDocument::fromJson(json.toUtf8()).object(); };
    const auto migrated = backend.loadLibrary();
    const auto reference = digest(migrated).value("attemptReviews").toObject().value("attempt").toString();
    QFile rollback(path + ".pre-review-migration");
    if (reference.isEmpty() || !rollback.open(QIODevice::ReadOnly) || rollback.readAll() != bytes)
        return 4;
    if (digest(backend.loadReview(reference)) != review || digest(backend.expandReviews(migrated)) != original)
        return 5;

    backend.saveDashboardSnapshot({{"stats", QVariantMap{{"totalAttempts", 1}}}});
    if (backend.loadDashboardSnapshot().isEmpty() || !backend.saveAttempt("{}")
        || !backend.loadDashboardSnapshot().isEmpty() || !backend.saveAttempt(""))
        return 6;
    auto expanded = original;
    expanded.insert("savedSets", QJsonArray{});
    if (!backend.saveLibrary(QString::fromUtf8(QJsonDocument(expanded).toJson())) || !backend.loadDashboardSnapshot().isEmpty())
        return 7;
    return 0;
}
