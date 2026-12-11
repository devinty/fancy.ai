#pragma once

#include <QNetworkAccessManager>
#include <QElapsedTimer>
#include <QObject>
#include <QStringList>
#include <QUrl>
#include <QTimer>
#include <QThreadPool>
#include <QVariantMap>
#include <memory>

class QLockFile;

class Backend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(double setsExamSeconds READ setsExamSeconds NOTIFY setsClockChanged)
    Q_PROPERTY(double setsPracticeSeconds READ setsPracticeSeconds NOTIFY setsClockChanged)
    Q_PROPERTY(bool setsPracticeRunning READ setsPracticeRunning NOTIFY setsClockChanged)
    Q_PROPERTY(bool skipMastered READ skipMastered WRITE setSkipMastered NOTIFY skipMasteredChanged)
    Q_PROPERTY(bool systemReducedMotion READ systemReducedMotion NOTIFY systemReducedMotionChanged)
    Q_PROPERTY(QString defaultDatabaseFolder READ defaultDatabaseFolder CONSTANT)
    Q_PROPERTY(QString configuredDatabaseFolder READ configuredDatabaseFolder CONSTANT)
    Q_PROPERTY(QString databaseFolder READ databaseFolder NOTIFY databaseFolderChanged)
    Q_PROPERTY(QString clockBootId READ clockBootId CONSTANT)
    Q_PROPERTY(QString legacyPlanFolder READ legacyPlanFolder CONSTANT)
public:
    explicit Backend(QObject *parent = nullptr);
    ~Backend() override;

    Q_INVOKABLE double monotonicNow() const;
    Q_INVOKABLE void notifyTestDue(const QString &name) const;
    QString clockBootId() const { return m_clockBootId; }
    QString legacyPlanFolder() const { return m_legacyPlanFolder; }
    bool systemReducedMotion() const { return m_systemReducedMotion; }
    Q_INVOKABLE QVariantMap dashboardSample() const;
    Q_INVOKABLE QVariantMap dashboardStats(const QVariantList &history, const QVariantList &bank,
                                           const QStringList &masteredUids) const;

    double setsExamSeconds() const { return m_setsExamSeconds; }
    double setsPracticeSeconds() const { return m_setsPracticeSeconds; }
    bool setsPracticeRunning() const { return m_setsPracticeDeadline > 0; }
    Q_INVOKABLE void setSetsExamDeadline(double deadline);
    Q_INVOKABLE void toggleSetsPracticeTimer(double duration);
    Q_INVOKABLE void resetSetsPracticeTimer(double duration);
    Q_INVOKABLE QVariantMap setsDashboard(const QVariantList &history, const QVariantList &bank,
                                         const QStringList &masteredUids, const QVariantList &imports, bool preview) const;
    Q_INVOKABLE QVariantList setsActivity(const QVariantList &history, int days, bool preview) const;
    Q_INVOKABLE QStringList setKeywordMatches(const QVariantList &questions, const QString &query) const;
    Q_INVOKABLE QVariantMap setsDraftSummary(int eligible, const QVariantList &picks) const;

    bool skipMastered() const { return m_skipMastered; }
    void setSkipMastered(bool enabled);
    Q_INVOKABLE QVariantMap simulatorPlan(const QVariantList &bank, const QVariantList &sets,
                                         const QStringList &excluded, const QString &source,
                                         const QString &plannedSet, int limit, double minutes, bool includePool) const;

    Q_INVOKABLE QVariantMap analytics(const QVariantList &history, bool preview) const;
    Q_INVOKABLE void writeAnalyticsExport(const QUrl &url, const QString &contents, const QString &operation);

    Q_INVOKABLE QVariantMap bankSample() const;
    Q_INVOKABLE void setBankSearchSource(const QVariantList &questions);
    Q_INVOKABLE void searchBank(int revision, const QVariantMap &annotations,
                                const QStringList &mastered, const QVariantMap &filters);
    Q_INVOKABLE QVariantList optionShares(const QVariantList &history, const QString &uid, const QStringList &choices, bool legacyOrderKnown) const;
    Q_INVOKABLE void copyText(const QString &text) const;

    QString defaultDatabaseFolder() const;
    QString configuredDatabaseFolder() const;
    QString databaseFolder() const { return m_databaseFolder; }
    Q_INVOKABLE QString openDatabase(const QUrl &folder);
    Q_INVOKABLE QString openDefaultDatabase();
    Q_INVOKABLE QString openConfiguredDatabase();
    Q_INVOKABLE void protectLibrary();
    Q_INVOKABLE QString loadAttempt();
    Q_INVOKABLE bool saveAttempt(const QString &contents);
    Q_INVOKABLE QString loadLibrary();
    Q_INVOKABLE QVariantMap loadDashboardSnapshot() const;
    Q_INVOKABLE void saveDashboardSnapshot(const QVariantMap &snapshot) const;
    Q_INVOKABLE QVariantMap dueStudyReview(qint64 cutoff) const;
    Q_INVOKABLE bool rateStudyReview(const QVariantMap &previous, const QVariantMap &next);
    Q_INVOKABLE QString loadReview(const QString &reference) const;
    Q_INVOKABLE QString expandReviews(const QString &library) const;
    Q_INVOKABLE QVariantMap savedReviewReferences() const { return m_savedReviewReferences; }
    Q_INVOKABLE bool saveBulkLibrary(const QString &contents, const QVariantMap &audit);
    Q_INVOKABLE QVariantList bulkEditLog(qint64 beforeId) const;
    Q_INVOKABLE QVariantList bulkEditChanges(qint64 id) const;
    Q_INVOKABLE bool saveLibrary(const QString &contents);
    Q_INVOKABLE bool restoreLibrary(const QString &contents);
    Q_INVOKABLE QString loadAnswerHistory();
    Q_INVOKABLE bool saveAnswerHistory(const QString &contents);
    Q_INVOKABLE bool exportFile(const QUrl &url, const QString &contents);
    Q_INVOKABLE void cancelNormalization();
    Q_INVOKABLE QString readFile(const QUrl &url);
    Q_INVOKABLE void readQuestionFile(const QUrl &url, int revision);
    Q_INVOKABLE bool removeReviewRollback();
    Q_INVOKABLE void discover(const QString &endpoint, const QString &key, const QString &token);
    Q_INVOKABLE void studio(const QString &endpoint, const QString &key, const QString &model,
                            int task, const QString &source);
    Q_INVOKABLE void suggestFields(const QString &endpoint, const QString &key, const QString &model,
                                   const QString &source);
    Q_INVOKABLE void normalize(const QString &endpoint, const QString &key,
                               const QString &model, const QString &source);

signals:
    void databaseFolderChanged();
    void bankSearchFinished(int revision, const QVariantMap &result);
    void analyticsExportFinished(const QString &operation, bool success);
    void skipMasteredChanged();
    void setsClockChanged();
    void setsPracticeEnded();
    void systemReducedMotionChanged();
    void modelsReady(const QString &endpoint, const QStringList &models, const QString &error, const QString &token);
    void studioChunk(const QString &text);
    void normalized(const QString &result, const QString &error);
    void questionFileRead(int revision, const QString &source, const QVariantMap &normalized, const QString &error);
    void fileError(const QString &error);

private:
    QString openDatabaseFolder(const QString &folder);
    QString readDatabaseFile(const QString &name);
    QString m_databaseFolder;
    QString m_legacyPlanFolder;
    QString m_clockBootId;
    QElapsedTimer elapsedClock;
    std::unique_ptr<QLockFile> m_databaseLock;
    bool m_sqlLibrary = false;
    bool m_libraryReadOnly = false;
    QVariantMap m_savedReviewReferences;
    bool writeLibrary(const QString &contents, bool preserveLegacy = false, const QByteArray &bulkAudit = {}, bool restoring = false);
    void updateSetsClocks();
    QTimer setsClock;
    double m_setsExamDeadline = 0;
    double m_setsExamSeconds = 0;
    double m_setsPracticeDeadline = 0;
    double m_setsPracticeSeconds = 15 * 60;
    double m_setsPracticeStored = 15 * 60 * 1000;
    bool m_skipMastered = false;
    bool m_systemReducedMotion = false;
    void requestCompletion(const QString &endpoint, const QString &key, const QString &model,
                           const QString &instruction, const QString &source, bool stream = false);
    QNetworkAccessManager &networkFor(bool local);
    std::unique_ptr<QNetworkAccessManager> network;
    QNetworkReply *normalizationReply = nullptr;
    std::unique_ptr<QNetworkAccessManager> localNetwork;
    void discoverAt(const QString &endpoint, const QString &key, const QString &token, bool ollamaTags);
    QThreadPool analyticsWriter;
    QThreadPool bankSearchWorker;
    QThreadPool questionFileReader;
    QVariantList bankSearchSource;
};
