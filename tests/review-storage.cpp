#include "../src/Backend.h"

#include <QCoreApplication>
#include <QFile>
#include <QEventLoop>
#include <QTimer>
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
    QFile questions(directory.filePath("fixture.json"));
    if (!questions.open(QIODevice::WriteOnly)
        || questions.write(R"({"prompt":"Synthetic import","choices":["Yes","No"],"correct":[0]})") < 0)
        return 8;
    questions.close();
    QEventLoop readLoop;
    bool imported = false;
    QObject::connect(&backend, &Backend::questionFileRead, &readLoop,
                     [&](int revision, const QString &, const QVariantMap &result, const QString &error) {
        const auto rows = result.value("questions").toList();
        imported = revision == 1 && error.isEmpty() && rows.size() == 1
            && rows.first().toMap().value("prompt").toString() == "Synthetic import";
        readLoop.quit();
    });
    QTimer::singleShot(3000, &readLoop, &QEventLoop::quit);
    backend.readQuestionFile(QUrl::fromLocalFile(questions.fileName()), 1);
    readLoop.exec();
    if (!imported)
        return 9;

    auto cleared = digest(backend.loadLibrary());
    cleared.remove("lastReview");
    cleared.remove("lastResult");
    cleared.insert("attemptReviews", QJsonObject{});
    if (!backend.saveLibrary(QString::fromUtf8(QJsonDocument(cleared).toJson()))
        || !backend.removeReviewRollback() || !backend.loadReview(reference).isEmpty() || rollback.exists())
        return 10;
    return 0;
}
