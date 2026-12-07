#include "../src/Backend.h"

#include <QCoreApplication>
#include <QFile>
#include <QFileInfo>
#include <QEventLoop>
#include <QTimer>
#include <QJsonDocument>
#include <QJsonArray>
#include <QJsonObject>
#include <QTemporaryDir>
#include <QDateTime>
#include <sqlite3.h>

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

    const auto textUrl = QUrl::fromLocalFile(directory.filePath("encoding-fixture.txt"));
    const auto writeText = [&](const QByteArray &data) {
        QFile file(textUrl.toLocalFile());
        return file.open(QIODevice::WriteOnly) && file.write(data) == data.size();
    };
    const auto validUtf8 = QByteArray::fromHex("efbbbf636166c3a920f09f8c8d");
    if (!writeText(validUtf8) || backend.readFile(textUrl) != QString::fromUtf8("café 🌍"))
        return 20;
    for (const auto &invalid : {QByteArray::fromHex("61c328"), QByteArray::fromHex("61e282"), QByteArray::fromHex("610062")}) {
        if (!writeText(invalid) || !backend.readFile(textUrl).isEmpty())
            return 21;
    }

    const auto digest = [](const QString &json) { return QJsonDocument::fromJson(json.toUtf8()).object(); };
    const auto migrated = backend.loadLibrary();
    const auto reference = digest(migrated).value("attemptReviews").toObject().value("attempt").toString();
    QFile rollback(path + ".pre-review-migration");
    if (reference.isEmpty() || !rollback.open(QIODevice::ReadOnly) || rollback.readAll() != bytes)
        return 4;
    const auto publicPermissions = QFileDevice::ReadGroup | QFileDevice::WriteGroup | QFileDevice::ExeGroup
        | QFileDevice::ReadOther | QFileDevice::WriteOther | QFileDevice::ExeOther;
    for (const auto &name : {"library.json", "library.json.pre-review-migration", "reviews.sqlite3"}) {
        if (QFileInfo(directory.filePath(name)).permissions() & publicPermissions)
            return 18;
    }
    const auto privateExport = QUrl::fromLocalFile(directory.filePath("synthetic-backup.json"));
    if (!backend.exportFile(privateExport, "{}") || QFileInfo(privateExport.toLocalFile()).permissions() & publicPermissions)
        return 19;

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
    const QJsonObject synthetic{{"uid", "synthetic"}, {"prompt", "What follows one?"}, {"topic", "Numbers"}};
    cleared.insert("bank", QJsonArray{synthetic});
    cleared.insert("history", QJsonArray{QJsonObject{{"sessionId", "completed"}}});
    cleared.insert("lastMissed", QJsonArray{"synthetic", "synthetic"});
    cleared.insert("flashcards", QJsonArray{QJsonObject{{"uid", "synthetic"}, {"front", "Synthetic card"}}});
    const auto serialize = [](const QJsonObject &object) { return QString::fromUtf8(QJsonDocument(object).toJson()); };
    if (!backend.saveLibrary(serialize(cleared)))
        return 11;
    const auto now = QDateTime::currentMSecsSinceEpoch();
    const auto due = backend.dueStudyReview(now + 1000);
    const QVariantMap rating{{"ease", 2.6}, {"interval", 1}, {"repetitions", 1}, {"due", now + 86400000}};
    if (due.value("count").toInt() != 2 || due.value("key") != "card:synthetic"
        || !backend.rateStudyReview(due, rating) || backend.rateStudyReview(due, rating)
        || !backend.saveLibrary(serialize(cleared)))
        return 12;
    const auto remaining = backend.dueStudyReview(now + 1000);
    if (remaining.value("count").toInt() != 1 || remaining.value("key") != "question:synthetic")
        return 13;

    auto changed = cleared;
    auto edited = synthetic;
    edited.insert("topic", "Arithmetic");
    changed.insert("bank", QJsonArray{edited});
    const QVariantMap change{{"uid", "synthetic"}, {"field", "topic"}, {"before", "Numbers"}, {"after", "Arithmetic"}};
    const QVariantMap audit{{"operation", "topic"}, {"changes", QVariantList{change}}};
    sqlite3 *raw = nullptr;
    const auto sqlPath = directory.filePath("reviews.sqlite3").toUtf8();
    if (sqlite3_open(sqlPath.constData(), &raw) != SQLITE_OK) {
        sqlite3_close(raw);
        return 14;
    }
    const std::unique_ptr<sqlite3, decltype(&sqlite3_close)> database(raw, sqlite3_close);
    const auto exec = [&](const char *sql) { return sqlite3_exec(raw, sql, nullptr, nullptr, nullptr) == SQLITE_OK; };
    if (!exec("CREATE TRIGGER reject_audit BEFORE INSERT ON bulk_edit_log"
              " BEGIN SELECT RAISE(ABORT,'synthetic failure'); END;")
        || backend.saveBulkLibrary(serialize(changed), audit)
        || digest(backend.loadLibrary()).value("bank") != cleared.value("bank") || !backend.bulkEditLog(0).isEmpty())
        return 15;
    if (!exec("DROP TRIGGER reject_audit") || !backend.saveBulkLibrary(serialize(changed), audit)
        || digest(backend.loadLibrary()).value("bank") != changed.value("bank")
        || backend.bulkEditLog(0).size() != 1
        || backend.bulkEditChanges(backend.bulkEditLog(0).first().toMap().value("id").toLongLong()) != QVariantList{change}
        || QFile::exists(path))
        return 16;
    changed.insert("bank", QJsonArray{synthetic});
    if (!backend.saveLibrary(serialize(changed)) || digest(backend.loadLibrary()).value("bank") != changed.value("bank")
        || backend.bulkEditLog(0).size() != 1)
        return 17;
    return 0;
}
