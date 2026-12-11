#include "../src/Backend.h"

#include <QCoreApplication>
#include <QFile>
#include <QFileInfo>
#include <QSettings>
#include <QEventLoop>
#include <QTimer>
#include <QJsonDocument>
#include <QJsonArray>
#include <QJsonObject>
#include <QTemporaryDir>
#include <QDateTime>
#include <sqlite3.h>
#include <cstdio>

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    QCoreApplication::setApplicationName("fancy.ai-storage-test");
    QCoreApplication::setOrganizationName("fancy.ai-tests");
    const auto fail = [](int code, const QString &message) {
        std::fprintf(stderr, "review_storage: %s\n", qPrintable(message));
        return code;
    };
    QTemporaryDir directory;
    if (!directory.isValid())
        return fail(1, "Could not create the temporary test directory.");
    QSettings::setDefaultFormat(QSettings::IniFormat);
    QSettings::setPath(QSettings::IniFormat, QSettings::UserScope, directory.filePath("config"));

    Backend backend;
    const auto openError = backend.openDatabase(QUrl::fromLocalFile(directory.path()));
    if (!openError.isEmpty()) {
        return fail(2, "Could not open the temporary database: " + openError);
    }

    const QJsonObject review{{"questions", QJsonArray{QJsonObject{{"prompt", "Synthetic test prompt"}}}}};
    const QJsonObject original{{"bank", QJsonArray{}}, {"lastResult", QJsonObject{{"sessionId", "attempt"}}},
        {"lastReview", review}, {"attemptReviews", QJsonObject{{"attempt", review}}}};
    const auto bytes = QByteArray::fromHex("efbbbf") + QJsonDocument(original).toJson();
    const auto path = directory.filePath("library.json");
    QFile legacy(path);
    if (!legacy.open(QIODevice::WriteOnly) || legacy.write(bytes) != bytes.size())
        return fail(3, "Could not write the legacy library fixture.");
    legacy.close();

    const auto textUrl = QUrl::fromLocalFile(directory.filePath("encoding-fixture.txt"));
    const auto writeText = [&](const QByteArray &data) {
        QFile file(textUrl.toLocalFile());
        return file.open(QIODevice::WriteOnly) && file.write(data) == data.size();
    };
    const auto validUtf8 = QByteArray::fromHex("efbbbf636166c3a920f09f8c8d");
    if (!writeText(validUtf8))
        return fail(20, "Could not write the valid UTF-8 fixture.");
    if (backend.readFile(textUrl) != QString::fromUtf8("café 🌍"))
        return fail(20, "Valid UTF-8 with a BOM did not round-trip.");
    const QList<QPair<QString, QByteArray>> invalidInputs{
        {"malformed UTF-8", QByteArray::fromHex("61c328")},
        {"truncated UTF-8", QByteArray::fromHex("61e282")},
        {"embedded NUL", QByteArray::fromHex("610062")}
    };
    for (const auto &[label, invalid] : invalidInputs) {
        if (!writeText(invalid))
            return fail(21, "Could not write the " + label + " fixture.");
        if (!backend.readFile(textUrl).isEmpty())
            return fail(21, "Backend::readFile accepted " + label + " (hex " + QString::fromLatin1(invalid.toHex()) + ").");
    }
    if (!backend.readFile(QUrl::fromLocalFile(directory.path())).isEmpty())
        return fail(22, "Backend::readFile accepted a directory as a regular file.");

    const auto digest = [](const QString &json) { return QJsonDocument::fromJson(json.toUtf8()).object(); };
    const auto migrated = backend.loadLibrary();
    const auto reference = digest(migrated).value("attemptReviews").toObject().value("attempt").toString();
    QFile rollback(path + ".pre-review-migration");
    if (reference.isEmpty() || !rollback.open(QIODevice::ReadOnly) || rollback.readAll() != bytes)
        return fail(4, "Migration did not preserve the original library bytes or produce a review reference.");
    rollback.close();
#ifdef Q_OS_UNIX
    // On Windows Qt's permission bits do not represent native ACLs.
    const auto publicPermissions = QFileDevice::ReadGroup | QFileDevice::WriteGroup | QFileDevice::ExeGroup
        | QFileDevice::ReadOther | QFileDevice::WriteOther | QFileDevice::ExeOther;
    for (const auto &name : {"library.json", "library.json.pre-review-migration", "reviews.sqlite3"}) {
        if (QFileInfo(directory.filePath(name)).permissions() & publicPermissions)
            return fail(18, QString("%1 has group or other permission bits.").arg(name));
    }
#endif
    const auto privateExport = QUrl::fromLocalFile(directory.filePath("synthetic-backup.json"));
    if (!backend.exportFile(privateExport, "{}"))
        return fail(19, "Could not write the export fixture.");
#ifdef Q_OS_UNIX
    if (QFileInfo(privateExport.toLocalFile()).permissions() & publicPermissions)
        return fail(19, "The export has group or other permission bits.");
#endif

    if (digest(backend.loadReview(reference)) != review || digest(backend.expandReviews(migrated)) != original)
        return fail(5, "Archived review or expanded library did not match the source.");

    backend.saveDashboardSnapshot({{"stats", QVariantMap{{"totalAttempts", 1}}}});
    if (backend.loadDashboardSnapshot().isEmpty() || !backend.saveAttempt("{}")
        || !backend.loadDashboardSnapshot().isEmpty() || !backend.saveAttempt(""))
        return fail(6, "Attempt checkpoints did not invalidate the dashboard cache correctly.");
    auto expanded = original;
    expanded.insert("savedSets", QJsonArray{});
    if (!backend.saveLibrary(QString::fromUtf8(QJsonDocument(expanded).toJson())) || !backend.loadDashboardSnapshot().isEmpty())
        return fail(7, "Saving the updated library did not invalidate the dashboard cache.");
    QFile questions(directory.filePath("fixture.json"));
    if (!questions.open(QIODevice::WriteOnly)
        || questions.write(R"({"prompt":"Synthetic import","choices":["Yes","No"],"correct":[0]})") < 0)
        return fail(8, "Could not write the asynchronous import fixture.");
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
        return fail(9, "Asynchronous question import did not return the expected fixture.");

    auto cleared = digest(backend.loadLibrary());
    cleared.remove("lastReview");
    cleared.remove("lastResult");
    cleared.insert("attemptReviews", QJsonObject{});
    if (!backend.saveLibrary(QString::fromUtf8(QJsonDocument(cleared).toJson()))
        || !backend.removeReviewRollback() || !backend.loadReview(reference).isEmpty() || rollback.exists())
        return fail(10, "Could not clear saved reviews and remove the rollback file.");
    const QJsonObject synthetic{{"uid", "synthetic"}, {"prompt", "What follows one?"}, {"topic", "Numbers"}};
    cleared.insert("bank", QJsonArray{synthetic});
    cleared.insert("history", QJsonArray{QJsonObject{{"sessionId", "completed"}}});
    cleared.insert("lastMissed", QJsonArray{"synthetic", "synthetic"});
    cleared.insert("flashcards", QJsonArray{QJsonObject{{"uid", "synthetic"}, {"front", "Synthetic card"}}});
    const auto serialize = [](const QJsonObject &object) { return QString::fromUtf8(QJsonDocument(object).toJson()); };
    if (!backend.saveLibrary(serialize(cleared)))
        return fail(11, "Could not save the review-queue fixture.");
    const auto now = QDateTime::currentMSecsSinceEpoch();
    const auto due = backend.dueStudyReview(now + 1000);
    const QVariantMap rating{{"ease", 2.6}, {"interval", 1}, {"repetitions", 1}, {"due", now + 86400000}};
    if (due.value("count").toInt() != 2 || due.value("key") != "card:synthetic"
        || !backend.rateStudyReview(due, rating) || backend.rateStudyReview(due, rating)
        || !backend.saveLibrary(serialize(cleared)))
        return fail(12, "Review rating or duplicate-rating protection failed.");
    const auto remaining = backend.dueStudyReview(now + 1000);
    if (remaining.value("count").toInt() != 1 || remaining.value("key") != "question:synthetic")
        return fail(13, "Review queue did not retain the expected due question.");

    const auto backupUrl = QUrl::fromLocalFile(directory.filePath("scheduled-backup.json"));
    QEventLoop exportLoop;
    bool exported = false;
    QObject::connect(&backend, &Backend::analyticsExportFinished, &exportLoop,
                     [&](const QString &, bool success) {
        exported = success;
        exportLoop.quit();
    });
    QTimer::singleShot(3000, &exportLoop, &QEventLoop::quit);
    backend.writeAnalyticsExport(backupUrl, serialize(cleared), "backup");
    exportLoop.exec();
    QTemporaryDir restoredDirectory;
    Backend restored;
    if (!exported || !restoredDirectory.isValid()
        || !restored.openDatabase(QUrl::fromLocalFile(restoredDirectory.path())).isEmpty()
        || !restored.restoreLibrary(backend.readFile(backupUrl)))
        return fail(25, "Could not export and restore the scheduled review backup.");
    if (restored.dueStudyReview(now + 1000).value("count").toInt() != 1
        || restored.dueStudyReview(now + 86400001).value("count").toInt() != 2)
        return fail(25, "The restored backup lost the flashcard schedule.");
    if (!restored.rateStudyReview(remaining, rating))
        return fail(25, "Could not advance the restored question schedule.");
    const auto restoredCard = restored.dueStudyReview(now + 86400001);
    for (const auto &field : rating.keys())
        if (restoredCard.value(field) != rating.value(field))
            return fail(25, "The restored backup changed a flashcard rating field.");

    auto invalidBackup = digest(backend.readFile(backupUrl));
    invalidBackup.insert("reviewQueue", QJsonArray{QJsonObject{}});
    if (restored.restoreLibrary(serialize(invalidBackup))
        || restored.dueStudyReview(now + 86400001) != restoredCard)
        return fail(25, "A failed schedule restore changed the review queue.");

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
        return fail(14, "Could not open SQLite for transaction assertions.");
    }
    const std::unique_ptr<sqlite3, decltype(&sqlite3_close)> database(raw, sqlite3_close);
    const auto exec = [&](const char *sql) { return sqlite3_exec(raw, sql, nullptr, nullptr, nullptr) == SQLITE_OK; };
    if (!exec("CREATE TRIGGER reject_audit BEFORE INSERT ON bulk_edit_log"
              " BEGIN SELECT RAISE(ABORT,'synthetic failure'); END;")
        || backend.saveBulkLibrary(serialize(changed), audit)
        || digest(backend.loadLibrary()).value("bank") != cleared.value("bank") || !backend.bulkEditLog(0).isEmpty())
        return fail(15, "Failed bulk edit did not roll back the bank and audit log together.");
    if (!exec("DROP TRIGGER reject_audit") || !backend.saveBulkLibrary(serialize(changed), audit)
        || digest(backend.loadLibrary()).value("bank") != changed.value("bank")
        || backend.bulkEditLog(0).size() != 1
        || backend.bulkEditChanges(backend.bulkEditLog(0).first().toMap().value("id").toLongLong()) != QVariantList{change}
        || QFile::exists(path))
        return fail(16, "Successful bulk edit did not persist the bank, audit entry, or SQLite migration.");
    changed.insert("bank", QJsonArray{synthetic});
    if (!backend.saveLibrary(serialize(changed)) || digest(backend.loadLibrary()).value("bank") != changed.value("bank")
        || backend.bulkEditLog(0).size() != 1)
        return fail(17, "Subsequent library save did not preserve the bulk edit audit log.");
    if (backend.saveLibrary("{}") || backend.restoreLibrary("[]") || backend.restoreLibrary(QStringLiteral("{\"bank\":[]}\0")))
        return fail(23, "A malformed or structurally invalid library was accepted for writing.");
    if (digest(backend.loadLibrary()).value("bank") != changed.value("bank"))
        return fail(23, "An invalid save modified the healthy snapshot.");

    const auto verifyCorrupt = [&](const char *update, const char *description) {
        if (!exec(update))
            return fail(24, QString("Could not seed the corrupt SQLite snapshot: %1.").arg(description));
        const auto loaded = backend.loadLibrary();
        // Valid UTF-8 with malformed JSON is returned to the UI for recovery handling.
        if (QString::fromLatin1(description) == "invalid JSON" ? loaded != "{" : !loaded.isEmpty())
            return fail(24, QString("Unexpected result reading the corrupt SQLite snapshot: %1.").arg(description));
        if (backend.saveLibrary(serialize(changed)))
            return fail(24, QString("Saving overwrote a corrupt SQLite snapshot: %1.").arg(description));
        if (!backend.restoreLibrary(serialize(changed)) || digest(backend.loadLibrary()).value("bank") != changed.value("bank"))
            return fail(24, QString("Explicit recovery failed after %1.").arg(description));
        return 0;
    };
    if (const auto result = verifyCorrupt("UPDATE library_snapshot SET payload=CAST(X'61C328' AS TEXT)", "invalid UTF-8"))
        return result;
    if (const auto result = verifyCorrupt("UPDATE library_snapshot SET payload=CAST(X'7B007D' AS TEXT)", "embedded NUL"))
        return result;
    if (const auto result = verifyCorrupt("UPDATE library_snapshot SET payload='{'", "invalid JSON"))
        return result;
    return 0;
}
