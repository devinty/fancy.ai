import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs as NativeDialogs
import QtCore
import "Import.js" as QuestionImport
import "Practice.js" as Practice
import "AnswerHistory.js" as AnswerHistory
import "Exam.js" as Exam
import "SpacedReview.js" as SpacedReview
import "SectionTiming.js" as SectionTiming
import "BulkEdit.js" as BulkEdit

ApplicationWindow {
    id: app
    width: 1440
    height: 900
    minimumWidth: 480
    minimumHeight: 620
    visible: true
    title: "fancy.ai"
    color: appearance.background
    font.family: Qt.fontFamilies().includes("Google Sans Flex") ? "Google Sans Flex" : "sans-serif"



    Appearance {
        id: appearance
        dark: app.dark
        preset: 0
    }
    font.pixelSize: 14

    property alias dark: preferences.dark
    readonly property color ink: Theme.dashboardInk
    readonly property color muted: Theme.dashboardMuted
    readonly property color line: appearance.line
    readonly property color accent: Theme.dashboardAccent
    readonly property color accentText: Theme.dashboardOnAccent
    readonly property color tint: appearance.tint
    readonly property color surface: Theme.dashboardContainer
    readonly property color layer: Theme.dashboardContainerLow
    readonly property color heroBackground: appearance.hero
    readonly property color heroInk: appearance.heroInk
    readonly property color danger: dark ? "#ffb4aa" : "#a33427"
    readonly property color dangerSurface: dark ? "#492723" : "#fff0ed"
    readonly property color successSurface: dark ? "#223d30" : "#e9f7ee"
    readonly property color successLine: dark ? "#8ed5a7" : "#387751"
    property double duration: 15 * 60
    property int mode: 4
    property var dashboardSnapshot: null
    property bool studyLoaded: false
    readonly property bool libraryLooksLikeSample: bank.length === Exam.questions.length
        && bank[0]?.prompt === Exam.questions[0].prompt && !savedSets.length && !history.length
    onModeChanged: {
        if (mode !== 4 && dashboardSnapshot)
            loadStudyData()
        if (mode !== 2 && finished)
            clearCompletedReview()
    }
    readonly property bool dashboardOpen: mode === 4
    readonly property bool simulatorLanding: mode === 2 && !active && !finished
    readonly property var excludedQuestions: excludedForTest(preferences.skipPreviouslyWrong)
    readonly property var simulatorPlan: aiBackend.simulatorPlan(bankMetadata, savedSets, excludedQuestions,
        preferences.simulatorSource, plannedTest?.setId || "", preferences.simulatorCount,
        preferences.simulatorMinutes, false)
    readonly property double setsPracticeDuration: preferences.setPracticeMinutes * 60
    readonly property double setsExamDeadline: active && !untimed ? deadline : 0
    onSetsExamDeadlineChanged: aiBackend.setSetsExamDeadline(setsExamDeadline)
    readonly property bool previewDashboard: preferences.dashboardDataMode === 1
        || (preferences.dashboardDataMode < 0 && !active && !pendingAttempt && !savedSets.length && !history.length
            && (dashboardSnapshot ? dashboardSnapshot.sample : libraryLooksLikeSample))
    readonly property bool simulatorUntimed: preferences.simulatorTiming === "untimed"
        || (preferences.simulatorTiming === "" && preferences.simulatorUntimed)
        || (preferences.simulatorTiming !== "timed" && simulatorPlan.untimed)
    Binding { target: Motion; property: "preference"; value: preferences.motionIntensity >= 0 ? preferences.motionIntensity : preferences.reduceMotion ? 1 : 2 }
    Binding { target: Motion; property: "systemReduced"; value: aiBackend.systemReducedMotion }
    readonly property bool reduceUiMotion: !Motion.spatial
    readonly property string backgroundAiStatus: importDialog.backgroundProgress
    property var bank: []
    readonly property var bankMetadata: bank.map(question => ({
        uid: question.uid, exam: question.exam, topic: question.topic,
        section: question.section, difficulty: question.difficulty, type: question.type,
        keyCount: question.correct?.length ?? 0, hasChoices: (question.choices?.length ?? 0) > 0
    }))
    property var savedSets: []
    property var plannedTest: null
    property double plannerTime: Date.now()
    readonly property bool plannedTestDue: !!plannedTest && plannedTest.time <= plannerTime
    property var mastered: ({})
    property var masteryRevisions: ({})
    property var answerHistory: AnswerHistory.empty()
    property bool answerHistoryPending: false
    property bool answerHistoryUnreadable: false
    property bool restoreCheckpointPending: false
    property var restoredCheckpoint: null
    property bool completionSavePending: false
    property var backupToRestore: null
    property var answerHistoryToImport: null
    readonly property var allWrong: AnswerHistory.wrongQuestions(answerHistory)
    readonly property var bankScore: AnswerHistory.bankScore(bank, answerHistory, history, answerId)
    readonly property int unavailableWrongCount: Object.keys(answerHistory.unresolved || {}).length
    property var history: []
    property var importHistory: []
    property var annotations: ({})
    property var flashcards: []
    property var pendingAttempt: null
    property string discardedAttemptId: ""
    property string sessionId: ""
    property bool untimed: false
    readonly property var defaultMarking: ({ correct: 1, wrong: 0, blank: 0 })
    property var sectionLimits: null
    property var timedSections: []
    property var sectionState: null
    property int sectionSeconds: 0
    readonly property var currentTimedSection: active && sectionState ? timedSections[sectionState.index] : null
    readonly property real currentPenalty: Practice.incorrectPenalty(question, marking)
    property var marking: defaultMarking
    property var questions: []
    property string examTitle: ""
    readonly property int sections: new Set(questions.map(item => item.section)).size
    property var imported: null
    property bool readingWithAi: false
    property bool testingModel: false
    property bool studioBusy: false
    property bool enrichmentBusy: false
    property var bankMetadataRequest: null
    readonly property bool aiBusy: enrichmentBusy || importDialog.busy || studioBusy || testingModel
    readonly property bool hasMissingBankMetadata: bank.some(question => importDialog.selectedMissingFields(question, importDialog.selectedFields).length)
    readonly property bool aiConfigured: !!apiUrl.text.trim() && !!modelId.text.trim()
    readonly property Item apiUrl: primaryConnection.endpointField
    readonly property Item apiKey: primaryConnection.keyField
    readonly property Item modelId: primaryConnection.modelField
    property var discoveryForm: null
    property int discoverySequence: 0
    readonly property var providerPresets: [
        {label: "OpenAI", url: "https://api.openai.com/v1"},
        {label: "Anthropic Claude", url: "https://api.anthropic.com/v1"},
        {label: "DeepSeek", url: "https://api.deepseek.com"},
        {label: "Fireworks AI", url: "https://api.fireworks.ai/inference/v1"},
        {label: "Google Gemini", url: "https://generativelanguage.googleapis.com/v1beta/openai"},
        {label: "Groq", url: "https://api.groq.com/openai/v1"},
        {label: "Mistral AI", url: "https://api.mistral.ai/openai/v1"},
        {label: "OpenRouter", url: "https://openrouter.ai/api/v1"},
        {label: "Together AI", url: "https://api.together.ai/v1"},
        {label: "xAI Grok", url: "https://api.x.ai/v1"},
        {label: "Ollama · local", url: "http://localhost:11434/v1"},
        {label: "LM Studio · local", url: "http://localhost:1234/v1"},
        {label: "Custom · OpenAI-compatible", url: ""}
    ]

    function providerLabel(url) {
        return providerPresets.find(item => item.url === url)?.label || "Custom"
    }

    property var fallbackProviders: []
    property var resumeAiAfterSetup: null

    function configureAi(resume) {
        resumeAiAfterSetup = resume
        notice = "Choose an AI provider and model to continue."
        providerDialog.open()
    }
    property bool showScoreSummary: false
    property bool showQuestionMap: true
    property bool showHint: false
    readonly property int motionMs: Motion.standard
    property string notice: ""
    property string analyticsStatus: ""
    property bool analyticsWriting: false
    readonly property var bankExams: Array.from(new Set(bank.map(item => item.exam).filter(Boolean))).sort()
    readonly property var bankSections: Array.from(new Set(bank.map(item => item.section))).sort()
    readonly property int keyedCount: bank.filter(Practice.keyed).length
    readonly property var masteredQuestions: Object.keys(answerHistory.correct).length ? bank.filter(isMastered) : []
    readonly property var masteredUids: masteredQuestions.map(question => question.uid)
    readonly property int masteredCount: new Set(masteredQuestions.map(answerId)).size
    property var lastResult: null
    property var lastMissed: []
    property var lastWrong: []
    property var lastReview: null
    property var attemptReviews: ({})
    property string reviewSessionId: ""
    readonly property var displayedReview: reviewSessionId ? storedReview(reviewSessionId) : null
    readonly property var displayedResult: reviewSessionId
        ? history.find(result => result.sessionId === reviewSessionId) || lastResult : lastResult
    readonly property var displayedWrong: displayedReview && reviewSessionId !== (lastResult?.sessionId || "")
        ? wrongQuestionsForReview(displayedReview) : lastWrong
    property var selectedForSet: ({})
    property int current: 0
    property var answers: []
    property var flags: []
    property var answerChecks: []
    property var timeByQuestion: []
    property double questionOpenedAt: 0
    property int timingIndex: 0
    property bool finished: false
    property bool active: false
    property double deadline: 0
    property double startedAt: 0
    property double remaining: duration
    property double testElapsed: 0
    readonly property var question: questions[current] || { section: "", prompt: "", scenario: "", choices: [], correct: [] }
    readonly property var selection: answers[current] || []
    readonly property bool answerChecked: !!answerChecks[current]
    readonly property bool canCheckAnswer: active && !answerChecked
        && (Practice.keyed(question) || (question.type === "descriptive" && !!question.rubric))
    readonly property bool revealCurrentAnswer: finished || answerChecked
    onCurrentChanged: {
        showHint = false
        page?.resetQuestionScroll()
        if (active) {
            recordQuestionTime()
            timingIndex = current
            checkpointSoon.restart()
        }
    }
    readonly property int answered: answers.filter((answer, index) => answer.length > 0 || answerChecks[index]).length
    readonly property int score: displayedResult?.correct || 0
    readonly property string timeText: clocks.format(remaining, false)
    readonly property string elapsedText: clocks.format(testElapsed, false)

    ClockTools {
        id: clocks
        clockSource: aiBackend
        onTimerEnded: app.notice = "Your timer is finished."
    }

    palette.window: surface
    palette.base: layer
    palette.button: layer
    palette.buttonText: ink
    palette.text: ink
    palette.windowText: ink
    palette.placeholderText: muted
    palette.highlight: accent
    palette.highlightedText: accentText

    Settings {
        id: preferences
        property bool dark: true
        property double setPracticeMinutes: 15
        property int dashboardDataMode: -1
        property double nextTestTime: 0
        property string nextTestName: ""
        property string nextTestSetId: ""
        property bool reduceMotion: false
        property int motionIntensity: -1
        property string simulatorSource: ""
        property int simulatorCount: 0
        property double simulatorMinutes: 0
        property bool simulatorUntimed: false
        property string simulatorTiming: ""
        property bool simulatorShuffle: true
        property bool skipPreviouslyWrong: false
        property string aiEndpoint: "http://localhost:11434/v1"
        property string aiModel: ""
        property string aiFallbackEndpoints: "[]"
    }

    property int dueStudyCount: 0

    function refreshDueStudy() {
        const tomorrow = new Date()
        tomorrow.setHours(24, 0, 0, 0)
        dueStudyCount = aiBackend.dueStudyReview(tomorrow.getTime()).count || 0
    }

    function librarySnapshot() {
        return { bank, savedSets, mastered, masteryRevisions, history, lastWrong, lastMissed, lastResult, lastReview,
                 annotations, flashcards, importHistory, discardedAttemptId, attemptReviews, plannedTest }
    }

    function persist() {
        if (!saveDatabase(librarySnapshot())) {
            notice = "Could not save the question bank to disk."
            return false
        }
        return true
    }

    function persistEdit(previous, nextHistory) {
        if (saveDatabase(librarySnapshot(), nextHistory))
            return true
        for (const field of Object.keys(previous))
            app[field] = previous[field]
        notice = "Could not save the change. Your saved data is intact."
        return false
    }

    function saveDatabase(library, nextHistory, bulkAudit) {
        // Journal the archive alongside the attempt so a crash between writes can be recovered.
        const pending = nextHistory || (answerHistoryPending ? answerHistory : null)
        if (pending)
            library.pendingAnswerHistory = pending
        if (restoreCheckpointPending)
            library.pendingRestoredCheckpoint = restoredCheckpoint
        const contents = JSON.stringify(library)
        if (!(bulkAudit ? aiBackend.saveBulkLibrary(contents, bulkAudit) : aiBackend.saveLibrary(contents)))
            return false
        attemptReviews = aiBackend.savedReviewReferences()
        if (pending) {
            answerHistory = pending
            flushAnswerHistory()
        }
        Qt.callLater(rememberDashboard)
        refreshDueStudy()
        if (completionSavePending) {
            completionSavePending = false
            if (!aiBackend.saveAttempt(""))
                notice = "Result saved. The old checkpoint could not be removed."
        }
        return true
    }

    function flushAnswerHistory() {
        answerHistoryPending = answerHistoryUnreadable || !aiBackend.saveAnswerHistory(JSON.stringify(answerHistory))
        if (answerHistoryPending)
            notice = "Answer history is saved with the library. Its separate file could not be updated."
    }

    function loadAnswerHistory(library, replacing = false) {
        const pending = library.pendingAnswerHistory
        const source = aiBackend.loadAnswerHistory()
        let stored = null
        try {
            const parsed = source ? JSON.parse(source) : null
            if (AnswerHistory.valid(parsed))
                stored = parsed
        } catch (error) {
            console.warn("The answer history file contains invalid JSON.")
        }
        answerHistoryUnreadable = !!source && !stored && !replacing
        const archive = AnswerHistory.valid(pending) ? pending : stored
        if (archive) {
            answerHistory = AnswerHistory.recover(AnswerHistory.rekey(archive, answerId), bank, answerId, questionId)
            migrateMasteryRevisions(answerHistory.correct)
            if (archive === pending)
                flushAnswerHistory()
            return
        }
        if (Object.keys(mastered).length || history.length || lastWrong.length) {
            const expanded = aiBackend.expandReviews(JSON.stringify({
                attemptReviews, lastReview, lastResult
            }))
            if (!expanded) {
                notice = "Could not recover answer history from saved reviews."
                return
            }
            const recovery = JSON.parse(expanded)
            const recovered = AnswerHistory.migrate(bank, recovery.lastReview, lastResult?.sessionId,
                lastWrong, history, mastered, masteryId, answerId, masteryRevision, recovery.attemptReviews)
            if (!saveDatabase(librarySnapshot(), recovered)) {
                answerHistory = recovered
                answerHistoryPending = true
                notice = "Could not save recovered answer history."
            } else if (answerHistoryUnreadable) {
                notice = "Recovered answer history from saved attempts. The damaged file was kept."
            }
        } else if (answerHistoryUnreadable) {
            notice = "The answer history file could not be read."
        }
    }

    function recordQuestionTime(now = aiBackend.monotonicNow()) {
        if (questionOpenedAt && timingIndex < timeByQuestion.length) {
            const timings = timeByQuestion.slice()
            const end = untimed ? now : Math.min(now, deadline)
            timings[timingIndex] += Math.max(0, end - questionOpenedAt)
            timeByQuestion = timings
        }
        questionOpenedAt = now
    }

    function attemptSnapshot(now = aiBackend.monotonicNow(), wall = Date.now()) {
        recordQuestionTime(now)
        const offset = wall - now
        return { sessionId, questions, answers, flags, answerChecks, current, examTitle, duration,
                 startedAt: startedAt + offset, deadline: deadline + offset, untimed, marking, timeByQuestion,
                 sectionLimits, sectionState,
                 clock: { bootId: aiBackend.clockBootId, startedAt, deadline } }
    }

    function checkpoint() {
        if (active && !aiBackend.saveAttempt(JSON.stringify(attemptSnapshot()))) {
            notice = "Could not save the current attempt."
            return false
        }
        return true
    }

    function pauseAttempt() {
        if (!active)
            return
        const now = aiBackend.monotonicNow()
        const wall = Date.now()
        if (!untimed && now >= deadline) {
            finish()
            return
        }
        if (!checkSectionClock(now) && !active)
            return
        const attempt = Object.assign(attemptSnapshot(now, wall), { pausedAt: wall })
        if (!aiBackend.saveAttempt(JSON.stringify(attempt))) {
            notice = "Could not save the pause. The test is still running."
            return
        }
        checkpointSoon.stop()
        active = false
        questionOpenedAt = 0
        pendingAttempt = attempt
        returnToSimulatorStart()
        notice = "Test paused and saved."
    }

    function writeAnalyticsFile(url, data, operation) {
        if (analyticsWriting)
            return
        analyticsWriting = true
        analyticsStatus = operation === "backup" ? "Writing backup…"
            : operation === "answer-history" ? "Exporting answer history…" : "Exporting wrong answers…"
        aiBackend.writeAnalyticsExport(url, JSON.stringify(data, null, 2), operation)
    }

    function resumeAttempt() {
        if (!finishRestoringCheckpoint())
            return
        let attempt = pendingAttempt
        if (!attempt || active)
            return
        const now = aiBackend.monotonicNow()
        const wall = Date.now()
        const paused = attempt.pausedAt > 0
        const sameBoot = !!aiBackend.clockBootId && attempt.clock?.bootId === aiBackend.clockBootId
        const clock = paused || !sameBoot ? attempt : attempt.clock
        const reference = paused ? attempt.pausedAt : sameBoot ? now : wall
        const elapsed = Math.max(0, reference - clock.startedAt)
        const timeLeft = clock.deadline - reference
        const resumeStart = now - elapsed
        const resumeDeadline = now + timeLeft
        if (paused) {
            attempt = Object.assign({}, attempt, {
                startedAt: wall - elapsed, deadline: wall + timeLeft,
                clock: { bootId: aiBackend.clockBootId, startedAt: resumeStart, deadline: resumeDeadline }
            })
            delete attempt.pausedAt
            if (!aiBackend.saveAttempt(JSON.stringify(attempt))) {
                notice = "Could not update the saved test. It is still paused."
                return
            }
            notice = ""
        }
        pendingAttempt = null
        questions = attempt.questions
        answers = attempt.answers
        flags = attempt.flags
        answerChecks = attempt.answerChecks || []
        current = attempt.current
        examTitle = attempt.examTitle
        duration = attempt.duration
        startedAt = resumeStart
        deadline = resumeDeadline
        sessionId = attempt.sessionId
        timeByQuestion = attempt.timeByQuestion || questions.map(() => 0)
        timingIndex = current
        questionOpenedAt = now
        untimed = attempt.untimed
        marking = attempt.marking || defaultMarking
        sectionLimits = attempt.sectionLimits || null
        timedSections = SectionTiming.plan(questions, sectionLimits).sections
        sectionState = attempt.sectionState || SectionTiming.start(timedSections)
        updateExamClocks(now)
        finished = false
        active = true
        mode = 2
        if (!untimed && !remaining)
            finish()
        else
            checkSectionClock(now)
    }

    function openWorkspace() {
        refreshDueStudy()
        studyLoaded = false
        dashboardSnapshot = null
        const cached = aiBackend.loadDashboardSnapshot()
        if (cached.stats && mode === 4) {
            dashboardSnapshot = cached
            plannedTest = validPlan(cached.plan) ? cached.plan || null : null
            refreshPlan()
        } else {
            loadStudyData()
        }
    }

    function loadStudyData() {
        if (studyLoaded)
            return
        studyLoaded = true
        initialize()
        refreshDueStudy()
        dashboardSnapshot = null
        rememberDashboard()
    }

    function rememberDashboard() {
        if (!studyLoaded || pendingAttempt || restoreCheckpointPending || answerHistoryPending)
            return
        aiBackend.saveDashboardSnapshot({
            stats: aiBackend.dashboardStats(history, bankMetadata, masteredUids),
            plan: plannedTest,
            sample: libraryLooksLikeSample
        })
    }

    function initialize() {
        const source = aiBackend.loadLibrary()
        if (source) {
            try {
                const data = JSON.parse(source)
                if (!Array.isArray(data.bank))
                    throw new Error("Missing question bank")
                const tagIndex = QuestionImport.existingTagIndex(data.bank)
                const legacyPlan = loadPlannedTest(data)
                for (const question of data.bank) {
                    question.difficulty = QuestionImport.difficultyName(question.difficulty) || question.difficulty
                    question.tags = QuestionImport.reuseTags(question.tags, tagIndex)
                }
                bank = data.bank
                savedSets = (data.savedSets || []).map(set => set.setId ? set : Object.assign({}, set, { setId: newSetId() }))
                mastered = migrateMastery(data.mastered || {})
                masteryRevisions = data.masteryRevisions || {}
                migrateMasteryRevisions()
                history = data.history || []
                importHistory = data.importHistory || []
                lastWrong = data.lastWrong || []
                lastMissed = data.lastMissed || []
                lastResult = data.lastResult || null
                lastReview = data.lastReview || null
                attemptReviews = data.attemptReviews || {}
                if (lastReview && lastResult?.sessionId && !attemptReviews[lastResult.sessionId])
                    attemptReviews = Object.assign({}, attemptReviews, { [lastResult.sessionId]: lastReview })
                annotations = data.annotations || {}
                flashcards = data.flashcards || []
                discardedAttemptId = data.discardedAttemptId || ""
                restoreCheckpointPending = "pendingRestoredCheckpoint" in data
                restoredCheckpoint = restoreCheckpointPending ? data.pendingRestoredCheckpoint : null
                loadAnswerHistory(data, restoreCheckpointPending)
                if (lastReview?.questions && lastReview.answers?.length === lastReview.questions.length) {
                    const wrong = new Map(lastWrong.map(item => [item.uid, item]))
                    lastWrong = wrongQuestionsForReview(lastReview).map(item =>
                        !lastReview.timeByQuestion && wrong.has(item.uid)
                            ? Object.assign({}, item, {seconds: wrong.get(item.uid).seconds || 0}) : item)
                    lastMissed = lastReview.questions.filter((item, index) => {
                        const state = Practice.result(item, lastReview.answers[index] || [], lastReview.grades?.[index], lastReview.answerChecks?.[index])
                        return state === "wrong" || (state === "blank" && item.type !== "descriptive")
                    }).map(item => item.uid)
                }
                if (finishRestoringCheckpoint())
                    restoreCheckpoint()
                if (legacyPlan)
                    finishPlanMigration()
                refreshPlan()
                return
            } catch (error) {
                aiBackend.protectLibrary()
                notice = "The saved question bank could not be read. Saving is disabled for this session."
                return
            }
        }
        mergeQuestions(QuestionImport.normalize(JSON.stringify(Exam.questions)).questions)
        if (loadPlannedTest({}))
            finishPlanMigration()
        loadAnswerHistory({})
        restoreCheckpoint()
        refreshPlan()
    }

    function validPlan(plan) {
        return plan == null || (Number.isFinite(plan.time) && plan.time > 0
            && typeof plan.name === "string" && typeof plan.setId === "string")
    }

    function loadPlannedTest(data) {
        plannedTest = validPlan(data.plannedTest) ? data.plannedTest || null : null
        if ("plannedTest" in data || preferences.nextTestTime <= 0
                || aiBackend.databaseFolder !== aiBackend.legacyPlanFolder)
            return false
        plannedTest = { time: preferences.nextTestTime, name: preferences.nextTestName || "Quick test",
                        setId: preferences.nextTestSetId, notified: false }
        return true
    }

    function finishPlanMigration() {
        if (!persist())
            return
        preferences.nextTestTime = 0
        preferences.nextTestName = ""
        preferences.nextTestSetId = ""
    }

    function savePlan(plan) {
        const previous = plannedTest
        plannedTest = plan
        return persistEdit({ plannedTest: previous })
    }

    function refreshPlan(now = Date.now()) {
        plannerTime = now
        if (!plannedTestDue || plannedTest.notified)
            return
        if (dashboardSnapshot) {
            loadStudyData()
            return
        }
        if (savePlan(Object.assign({}, plannedTest, { notified: true }))) {
            notice = plannedTest.name + " is due."
            aiBackend.notifyTestDue(plannedTest.name)
        }
    }

    function finishRestoringCheckpoint() {
        if (!restoreCheckpointPending)
            return true
        const snapshot = librarySnapshot()
        if (answerHistoryPending)
            snapshot.pendingAnswerHistory = answerHistory
        if (!aiBackend.saveAttempt(restoredCheckpoint ? JSON.stringify(restoredCheckpoint) : "")
                || !aiBackend.saveLibrary(JSON.stringify(snapshot))) {
            pendingAttempt = restoredCheckpoint
            notice = "Backup data was restored. The checkpoint still needs to be written."
            return false
        }
        attemptReviews = aiBackend.savedReviewReferences()
        restoreCheckpointPending = false
        pendingAttempt = restoredCheckpoint
        restoredCheckpoint = null
        return true
    }

    function validMarking(marking) {
        return marking === undefined || marking === null || (typeof marking === "object"
            && ["correct", "wrong", "blank"].every(key => Number.isFinite(marking[key])))
    }

    function validResponse(question, answer) {
        return Array.isArray(answer) && (question.choices.length
            ? answer.every(value => Number.isInteger(value) && value >= 0 && value < question.choices.length)
                && new Set(answer).size === answer.length
            : answer.length <= 1 && answer.every(value => typeof value === "string"))
    }

    function validStoredQuestion(item) {
        return item && typeof item.uid === "string" && typeof item.prompt === "string"
            && Array.isArray(item.choices) && item.choices.every(choice => typeof choice === "string")
            && Array.isArray(item.correct) && item.correct.every(answer =>
                item.choices.length ? Number.isInteger(answer) && answer >= 0 && answer < item.choices.length
                    : typeof answer === "string" || (item.type === "numerical" && Number.isFinite(answer)))
            && (item.tags === undefined || (Array.isArray(item.tags) && item.tags.every(tag => typeof tag === "string")))
            && (item.scenario === undefined || typeof item.scenario === "string")
            && (item.negativeMark === undefined || (Number.isFinite(item.negativeMark) && item.negativeMark >= 0))
            && (item.sourceId === undefined || typeof item.sourceId === "string")
    }

    function validStoredReview(review, checkpoint) {
        if (review == null)
            return true
        const items = review.questions
        const length = Array.isArray(items) ? items.length : Array.isArray(review.ids) && !checkpoint ? review.ids.length : 0
        return length > 0 && (!items || items.every(validStoredQuestion))
            && Array.isArray(review.answers) && review.answers.length === length && review.answers.every((answer, index) =>
                items ? validResponse(items[index], answer)
                      : Array.isArray(answer) && answer.every(value => typeof value === "string" || Number.isInteger(value)))
            && Array.isArray(review.flags) && review.flags.length === length && review.flags.every(flag => typeof flag === "boolean")
            && (review.answerChecks === undefined || (Array.isArray(review.answerChecks)
                && (review.answerChecks.length === 0 || review.answerChecks.length === length)
                && review.answerChecks.every(checked => typeof checked === "boolean")))
            && (review.timeByQuestion === undefined || (Array.isArray(review.timeByQuestion)
                && review.timeByQuestion.length === length && review.timeByQuestion.every(time => Number.isFinite(time) && time >= 0)))
            && (review.grades === undefined || (review.grades && typeof review.grades === "object"
                && !Array.isArray(review.grades) && Object.keys(review.grades).every(index =>
                    /^\d+$/.test(index) && Number(index) < length && ["correct", "wrong"].includes(review.grades[index]))))
            && validMarking(review.marking) && SectionTiming.validLimits(review.sectionLimits)
            && (!checkpoint || SectionTiming.validState(items, review.sectionLimits, review.sectionState, review.current))
            && typeof review.untimed === "boolean"
            && Number.isFinite(review.duration) && review.duration >= 0
            && (!checkpoint || (typeof review.sessionId === "string" && review.sessionId.length > 0
                && Number.isInteger(review.current) && review.current >= 0 && review.current < length
                && Number.isFinite(review.startedAt) && Number.isFinite(review.deadline)
                && (review.pausedAt === undefined || (Number.isFinite(review.pausedAt) && review.pausedAt > 0))
                && (review.clock === undefined || (typeof review.clock?.bootId === "string"
                    && Number.isFinite(review.clock.startedAt) && Number.isFinite(review.clock.deadline)))))
    }

    function previewBackup(url) {
        backupToRestore = null
        try {
            const data = JSON.parse(aiBackend.readFile(url))
            if (![1, 2].includes(data?.version) || !Array.isArray(data.bank) || !data.bank.every(validStoredQuestion)
                    || !Array.isArray(data.savedSets) || !data.savedSets.every(set => set && typeof set.name === "string"
                        && Array.isArray(set.ids) && set.ids.every(uid => typeof uid === "string")
                        && Number.isFinite(set.minutes) && set.minutes > 0 && validMarking(set.marking)
                        && SectionTiming.validLimits(set.sectionLimits))
                    || !Array.isArray(data.history) || !data.history.every(item => item && typeof item === "object"
                        && (item.wrongIds === undefined || Array.isArray(item.wrongIds)))
                    || (data.lastWrong !== undefined && (!Array.isArray(data.lastWrong)
                        || !data.lastWrong.every(item => validStoredQuestion(item) && (item.selected == null || validResponse(item, item.selected)))))
                    || (data.lastMissed !== undefined && (!Array.isArray(data.lastMissed)
                        || !data.lastMissed.every(uid => typeof uid === "string")))
                    || (data.importHistory !== undefined && (!Array.isArray(data.importHistory)
                        || !data.importHistory.every(item => item && typeof item.name === "string")))
                    || (data.flashcards !== undefined && (!Array.isArray(data.flashcards)
                        || !data.flashcards.every(card => card && typeof card.uid === "string"
                            && typeof card.front === "string" && typeof card.back === "string"
                            && Number.isFinite(card.due) && Number.isFinite(card.interval))))
                    || !["annotations", "mastered", "masteryRevisions"].every(field => data[field] === undefined
                        || (data[field] && typeof data[field] === "object" && !Array.isArray(data[field])))
                    || !validStoredReview(data.lastReview, false) || !validStoredReview(data.unfinishedAttempt, true)
                    || !validPlan(data.plannedTest)
                    || (data.answerHistory !== undefined && !AnswerHistory.valid(data.answerHistory))
                    || (data.attemptReviews !== undefined && (!data.attemptReviews || Array.isArray(data.attemptReviews)
                        || typeof data.attemptReviews !== "object"
                        || !Object.values(data.attemptReviews).every(review => review && validStoredReview(review, false)))))
                throw new Error("Invalid backup")
            backupToRestore = data
            restoreBackupConfirmation.open()
        } catch (error) {
            notice = "Could not read this fancy.ai backup. The current database was kept."
        }
    }

    function restoreBackup() {
        const backup = backupToRestore
        if (!backup || active || aiBusy)
            return
        const data = {}
        for (const field of Object.keys(librarySnapshot())) {
            if (backup[field] !== undefined)
                data[field] = backup[field]
        }
        data.pendingAnswerHistory = backup.answerHistory || AnswerHistory.migrate(backup.bank, backup.lastReview,
            backup.lastResult?.sessionId, backup.lastWrong || [], backup.history, backup.mastered || {}, masteryId, answerId,
            question => backup.masteryRevisions?.[answerId(question)] ?? backup.masteryRevisions?.[masteryId(question)] ?? 0, backup.attemptReviews)
        data.plannedTest = backup.plannedTest || null
        data.pendingRestoredCheckpoint = backup.unfinishedAttempt || null
        if (!aiBackend.restoreLibrary(JSON.stringify(data))) {
            notice = "Could not restore the backup. The current database was kept."
            return
        }
        checkpointSoon.stop()
        preferences.dashboardDataMode = 0
        clearCompletedReview()
        pendingAttempt = null
        completionSavePending = false
        answerHistory = AnswerHistory.empty()
        answerHistoryPending = false
        selectedForSet = {}
        setWorkspace?.resetDraft()
        initialize()
        mode = 3
        backupToRestore = null
        if (!restoreCheckpointPending && !answerHistoryPending)
            notice = "Backup restored."
    }

    function restoreCheckpoint() {
        const saved = aiBackend.loadAttempt()
        if (!saved)
            return
        try {
            const attempt = JSON.parse(saved)
            if (!attempt || !validStoredReview(attempt, true))
                throw new Error("Invalid checkpoint")
            if (attempt.sessionId !== discardedAttemptId && !history.some(record => record.sessionId === attempt.sessionId))
                pendingAttempt = attempt
        } catch (error) {
            pendingAttempt = null
            console.warn("The unfinished attempt is invalid.")
            notice = "The unfinished attempt could not be read."
        }
    }

    function restartTest() {
        const attempt = pendingAttempt
        const items = attempt?.questions || questions
        if (items.length)
            begin(items, attempt?.examTitle || examTitle, (attempt?.duration ?? duration) / 60,
                attempt?.untimed ?? untimed, attempt?.marking || marking, true, false, attempt?.sectionLimits ?? sectionLimits)
    }

    function masteryId(question) {
        const id = question.sourceId?.trim()
        return id ? "id:" + id : "content:" + questionId(question)
    }

    function answerId(question) {
        return AnswerHistory.identity(question, value => Qt.md5(value))
    }

    function masteryRevision(question) {
        return masteryRevisions[answerId(question)] || 0
    }

    function migrateMasteryRevisions(records) {
        const current = masteryRevisions
        const next = Object.assign({}, current)
        const items = bank.concat(Object.values(records || {}).map(record => record.question))
        for (const question of items) {
            const id = answerId(question)
            const prior = current[AnswerHistory.identity(question, value => Qt.md5(value), true)] ?? current[masteryId(question)]
            if (next[id] === undefined && prior !== undefined)
                next[id] = prior
        }
        masteryRevisions = next
    }

    function migrateMastery(previous) {
        const next = Object.assign({}, previous)
        for (const question of bank) {
            if (previous[question.uid]) {
                next[masteryId(question)] = true
                delete next[question.uid]
            }
        }
        return next
    }

    function isMastered(question) {
        const record = answerHistory.correct[answerId(question)]
        return !!record && (record.masteryRevision || 0) === masteryRevision(question)
    }

    function hasRecordedAnswer(question) {
        const id = answerId(question)
        return !!(answerHistory.correct[id] || answerHistory.wrong[id])
    }

    function keepForPractice(question) {
        return !excludedFromTest(question, preferences.skipPreviouslyWrong)
    }

    function excludedFromTest(question, skipWrong) {
        return (aiBackend.skipMastered && isMastered(question))
            || (skipWrong && !!answerHistory.wrong[answerId(question)])
    }

    function excludedForTest(skipWrong) {
        return aiBackend.skipMastered || skipWrong
            ? bank.filter(question => excludedFromTest(question, skipWrong)).map(question => question.uid) : []
    }

    function invalidateMastery(before, after) {
        const solved = Object.assign({}, mastered)
        const revisions = Object.assign({}, masteryRevisions)
        const revision = Math.max(masteryRevision(before), masteryRevision(after)) + 1
        for (const item of [before, after]) {
            delete solved[masteryId(item)]
            revisions[answerId(item)] = revision
        }
        mastered = solved
        masteryRevisions = revisions
    }

    function mergeQuestions(items, checkedCorrections) {
        const tagIndex = QuestionImport.existingTagIndex(bank)
        const byId = new Map(bank.map(item => [item.uid, item]))
        const knownIds = new Map(bank.map(item => [importIdentity(item), item.uid]))
        let updated = 0
        for (const source of items) {
            const item = Object.assign({}, source, {tags: QuestionImport.reuseTags(source.tags, tagIndex, true)})
            const fingerprint = questionId(item)
            const identity = importIdentity(item)
            const uid = knownIds.get(identity) || availableQuestionId(fingerprint, id => byId.has(id))
            const previous = byId.get(uid)
            if (!previous) {
                byId.set(uid, Object.assign({}, item, { uid, addedAt: Date.now() }))
                knownIds.set(identity, uid)
            } else {
                const patch = {}
                for (const field of ["exam", "topic", "section", "difficulty", "hint", "explanation"]) {
                    if (QuestionImport.isMissingField(previous, field) && !QuestionImport.isMissingField(item, field))
                        patch[field] = item[field]
                }
                if (previous.negativeMark === undefined && item.negativeMark !== undefined)
                    patch.negativeMark = item.negativeMark
                if (!previous.tags?.length && item.tags?.length)
                    patch.tags = item.tags
                const corrected = checkedCorrections?.has(identity) && item.correct.length
                if ((corrected && JSON.stringify(item.correct) !== JSON.stringify(previous.correct))
                        || (item.correct.length > previous.correct.length
                            && previous.correct.every(index => item.correct.includes(index)))) {
                    patch.correct = item.correct
                    if (corrected)
                        patch.explanation = item.explanation
                }
                if (Object.keys(patch).length) {
                    const next = Object.assign({}, previous, patch)
                    if (patch.correct && JSON.stringify(patch.correct) !== JSON.stringify(previous.correct))
                        invalidateMastery(previous, next)
                    byId.set(uid, next)
                    ++updated
                }
            }
        }
        const added = byId.size - bank.length
        bank = Array.from(byId.values())
        return { added, updated }
    }

    function resetData(operation) {
        if (analyticsWriting) {
            notice = "Wait for the export to finish before resetting data."
            return
        }
        if (!finishRestoringCheckpoint())
            return
        if (operation === "bankOnly") {
            if (!saveDatabase(Object.assign(librarySnapshot(), {bank: []}))) {
                notice = "Could not clear the question bank."
                return
            }
            bank = []
            selectedForSet = {}
            preferences.dashboardDataMode = 0
            mode = 0
            notice = "Question bank cleared. Sets and practice progress kept."
            return
        }
        const resetBank = operation !== "progress"
        if (resetBank && importDialog.batchRunning)
            importDialog.stopBatch()
        const nextBank = operation === "empty" ? [] : operation === "bank"
            ? QuestionImport.normalize(JSON.stringify(Exam.questions)).questions.map(item =>
                Object.assign({}, item, { uid: questionId(item) }))
            : bank
        const nextSets = resetBank ? [] : savedSets
        const checkpointId = pendingAttempt?.sessionId || sessionId || discardedAttemptId
        const emptyProgress = {
            bank: nextBank, savedSets: nextSets, mastered: {}, masteryRevisions: {}, history: [],
            lastWrong: [], lastMissed: [], lastResult: null, lastReview: null, attemptReviews: {},
            annotations: resetBank ? {} : annotations, flashcards: resetBank ? [] : flashcards,
            importHistory: resetBank ? [] : importHistory, discardedAttemptId: checkpointId,
            plannedTest: resetBank ? null : plannedTest
        }
        if (!saveDatabase(emptyProgress, AnswerHistory.empty())) {
            notice = "Could not save the reset."
            return
        }

        discardedAttemptId = checkpointId
        preferences.dashboardDataMode = 0
        active = false
        showScoreSummary = false
        showHint = false
        checkpointSoon.stop()
        const clearedAttempt = aiBackend.saveAttempt("")
        const removedRollback = aiBackend.removeReviewRollback()
        pendingAttempt = null
        finished = false
        current = 0
        questions = []
        answers = []
        flags = []
        answerChecks = []
        sessionId = ""
        examTitle = ""
        remaining = 0
        deadline = 0
        testElapsed = 0
        timeByQuestion = []
        bank = nextBank
        savedSets = nextSets
        mastered = {}
        masteryRevisions = {}
        history = []
        lastWrong = []
        lastMissed = []
        lastResult = null
        lastReview = null
        attemptReviews = {}
        reviewSessionId = ""
        if (resetBank) {
            plannedTest = null
            preferences.simulatorSource = ""
            setWorkspace?.resetDraft()
            annotations = {}
            flashcards = []
            importHistory = []
            selectedForSet = {}
            imported = null
            sourceText.clear()
            importDialog.fileSource = ""
            importDialog.fileName = ""
            importStatus.text = ""
        }
        mode = 0
        notice = !clearedAttempt ? "Library reset, but the saved attempt could not be removed."
                 : !removedRollback ? "Library reset, but the old migration backup could not be removed."
                 : operation === "empty" ? "All questions, sets, and progress cleared."
                 : resetBank ? "Sample bank restored. Sets and progress cleared." : "Practice progress cleared."
    }

    function questionId(item) {
        return Qt.md5(JSON.stringify([item.scenario, item.prompt, item.choices]))
    }

    function importIdentity(item) {
        return JSON.stringify([questionId(item), item.type || "choice", item.exam || ""])
    }

    function availableQuestionId(fingerprint, contains) {
        let uid = fingerprint
        while (contains(uid))
            uid = Qt.md5(uid)
        return uid
    }

    function stageImport(source, skipAuto, normalized) {
        if (/fancy\.ai-answer-history|"wrongAttempts"|"unavailableWrongAnswers"|"selectedAnswerText"|"correct"\s*:\s*\{/.test(source)
                && stageAnswerHistory(source, false)) {
            imported = null
            return
        }
        imported = normalized ?? QuestionImport.normalize(source)
        importStatus.text = imported.error || (imported.questions.length + " ready"
                            + " · " + imported.questions.filter(item => item.correct.length > 1).length + " multi-select"
                            + (imported.unkeyed ? " · " + imported.unkeyed + " without answer keys" : "")
                            + (imported.skipped ? " · " + imported.skipped + " skipped" : ""))
        if (!skipAuto && importDialog.visible && autoFillImport.checked && imported.questions.length)
            importDialog.startBatch()
    }

    function commitImport() {
        const previous = librarySnapshot()
        const exam = importDialog.destinationExam
        const items = imported.questions.map(question => exam ? Object.assign({}, question, { exam }) : question)
        const corrections = new Set(items.filter((question, row) => imported.answerAudit?.[row]?.corrected)
                                      .map(question => importIdentity(question)))
        const result = mergeQuestions(items, corrections)
        const byIdentity = new Map(bank.map(question => [importIdentity(question), question]))
        const questions = Array.from(new Set(items.map(question => byIdentity.get(importIdentity(question)))))
        const name = importDialog.fileName || exam || "Pasted questions"
        importHistory = [{name, exam, count: questions.length, date: Date.now()}].concat(importHistory)
        if (importDialog.asSet && questions.length) {
            const setName = exam || name.replace(/\.[^.]+$/, "")
            savedSets = [{setId: newSetId(), name: setName, minutes: 15, ids: questions.map(question => question.uid)}].concat(savedSets)
            notice = setName + " imported as a set."
        } else {
            notice = result.added + " added · " + result.updated + " existing questions updated"
        }
        const recovered = AnswerHistory.recover(answerHistory, bank, answerId, questionId)
        if (!persistEdit(previous, recovered !== answerHistory ? recovered : null)) {
            notice = "Could not save the import. Your import preview is still available."
            return null
        }
        return questions
    }

    function loadImport() {
        if (importDialog.batchRunning || !importDialog.validDestination || !imported?.questions.length)
            return
        const asSet = importDialog.asSet
        if (!commitImport())
            return
        importDialog.asSet = false
        mode = asSet ? 1 : 0
        importDialog.close()
    }

    function applyBackgroundResult(before, result) {
        const index = bank.findIndex(question => question.uid === before.uid)
        const current = bank[index]
        if (!current || importIdentity(current) !== importIdentity(before) || current.type !== before.type)
            return false
        const patch = {}
        const next = result.question
        const sameKey = JSON.stringify(current.correct) === JSON.stringify(before.correct)
        for (const field of ["choices", "exam", "topic", "section", "difficulty", "tags", "explanation"]) {
            if (QuestionImport.isMissingField(current, field) && !QuestionImport.isMissingField(next, field)
                    && (field !== "explanation" || sameKey))
                patch[field] = next[field]
        }
        if (patch.exam && bank.some(question => question.uid !== current.uid && question.exam === patch.exam
                                                  && questionId(question) === questionId(current)))
            delete patch.exam
        if ((result.status === "corrected" || result.status === "filled")
                && sameKey) {
            patch.correct = next.correct
            if (result.status === "corrected" && current.explanation === before.explanation)
                patch.explanation = next.explanation
        }
        if ((patch.choices || patch.correct) && !next.sourceAnswer) {
            patch.sourceAnswer = undefined
            patch.sourceChoiceLabels = undefined
        }
        if (!Object.keys(patch).length)
            return false
        const previous = librarySnapshot()
        const updated = bank.slice()
        updated[index] = Object.assign({}, current, patch)
        bank = updated
        if (patch.choices || (patch.correct && JSON.stringify(patch.correct) !== JSON.stringify(current.correct)))
            invalidateMastery(current, updated[index])
        return persistEdit(previous)
    }

    function toggleBankAnnotation(uid, field) {
        const previous = annotations
        const record = Object.assign({}, annotations[uid])
        record[field] = !record[field]
        annotations = Object.assign({}, annotations, { [uid]: record })
        if (!persist())
            annotations = previous
    }

    function recordBankPractice(item, selection) {
        const previousHistory = history
        const stats = Practice.summarize([item], [selection], 0, item.exam || "Question practice", defaultMarking)
        stats.sessionId = newSetId()
        stats.optionResponses = { [item.uid]: [selection] }
        stats.optionChoices = { [item.uid]: item.choices }
        stats.wrongIds = stats.wrong ? [item.uid] : []
        history = [stats].concat(history)
        const question = Object.assign({}, item, { practiceRevision: masteryRevision(item) })
        const archive = AnswerHistory.record(answerHistory, [question], [selection], [0], stats, answerId, {}, [false])
        if (!saveDatabase(librarySnapshot(), archive)) {
            history = previousHistory
            notice = "Could not save the practice result."
        }
    }

    function requestBankMetadata(item) {
        const missing = QuestionImport.missingFields(item).filter(field => importDialog.selectedFields.includes(field))
        if (!missing.length || aiBusy)
            return
        if (!aiConfigured) {
            configureAi(() => requestBankMetadata(item))
            return
        }
        const tagIndex = QuestionImport.existingTagIndex(bank)
        bankMetadataRequest = { item, missing }
        enrichmentBusy = true
        aiBackend.suggestFields(apiUrl.text.trim(), apiKey.text, modelId.text.trim(),
            JSON.stringify({missing, question: item.prompt, scenario: item.scenario, choices: item.choices,
                type: item.type, exam: item.exam, topic: item.topic, section: QuestionImport.isMissingField(item, "section") ? "" : item.section,
                knownClassification: QuestionImport.classificationHints(item, QuestionImport.classificationGuide(bank)),
                difficulty: item.difficulty, tags: item.tags, explanation: item.explanation,
                knownTags: missing.includes("tags") ? QuestionImport.tagHints(item, tagIndex) : undefined,
                answerFromExplanationOnly: explanationOnly.checked, verifyAnswer: false}))
    }

    function receiveBankMetadata(response, error) {
        const request = bankMetadataRequest
        bankMetadataRequest = null
        if (error) {
            notice = error
            return
        }
        try {
            const result = QuestionImport.checkSuggestion(request.item,
                QuestionImport.parseSuggestion(response), request.missing, false, QuestionImport.existingTagIndex(bank))
            const filled = result.question
            if (JSON.stringify(filled) === JSON.stringify(request.item)) {
                notice = "The model returned no usable fields."
                return
            }
            bankMetadataReview.before = request.item
            bankMetadataReview.suggestion = filled
            bankMetadataReview.suggestionStatus = result.status
            bankMetadataReview.fields = request.missing.filter(field =>
                !QuestionImport.isMissingField(filled, field))
            bankMetadataReview.open()
        } catch (failure) {
            notice = "The model returned invalid metadata."
        }
    }

    function begin(items, title, minutes, practice, rules, exactQuestions, retry, limits) {
        if (!finishRestoringCheckpoint() || (completionSavePending && !persist()))
            return
        if (!exactQuestions && (active || pendingAttempt)) {
            if (active)
                mode = 2
            else
                returnToSimulatorStart()
            notice = "Finish, resume, or discard your current test before starting another one."
            return
        }
        const plan = SectionTiming.plan(exactQuestions || retry ? items : items.filter(keepForPractice),
                                        practice ? null : limits)
        const eligible = plan.questions
        if (!eligible.length) {
            notice = items.length ? "All questions in this set are excluded by your skip settings." : "No eligible questions in this set."
            return
        }
        active = false
        showScoreSummary = false
        showHint = false
        pendingAttempt = null
        untimed = !!practice
        marking = rules || defaultMarking
        sectionLimits = plan.sections.length ? limits : null
        timedSections = plan.sections
        sectionState = SectionTiming.start(timedSections)
        sessionId = String(Date.now()) + "-" + Math.random().toString(36).slice(2)
        current = 0
        answers = eligible.map(() => [])
        flags = eligible.map(() => false)
        answerChecks = eligible.map(() => false)
        questions = eligible.map(question => Object.assign({}, question, {
            practiceRevision: masteryRevision(question)
        }))
        examTitle = title
        duration = minutes * 60
        remaining = untimed ? 0 : duration
        testElapsed = 0
        startedAt = aiBackend.monotonicNow()
        timeByQuestion = eligible.map(() => 0)
        timingIndex = current
        questionOpenedAt = startedAt
        deadline = startedAt + duration * 1000
        updateExamClocks(startedAt)
        finished = false
        active = true
        mode = 2
        page?.resetQuestionScroll()
        checkpoint()
    }

    function canVisitQuestion(index) {
        return index >= 0 && index < questions.length && SectionTiming.permits(currentTimedSection, index)
    }

    function visitQuestion(index) {
        if ((!active || acceptsExamInput()) && canVisitQuestion(index))
            current = index
    }

    function advanceSection() {
        checkSectionClock(aiBackend.monotonicNow(), true)
    }

    function checkSectionClock(now, manual = false) {
        const next = SectionTiming.advance(timedSections, sectionState, now - startedAt, manual)
        if (next === sectionState)
            return true
        recordQuestionTime(sectionState.expires && !manual
            ? Math.max(questionOpenedAt, startedAt + sectionState.expires) : now)
        questionOpenedAt = now
        sectionState = next
        if (next.index >= timedSections.length) {
            finish()
        } else {
            current = timedSections[next.index].start
            updateExamClocks(now)
            checkpoint()
        }
        return false
    }

    function acceptsExamInput() {
        if (!active)
            return false
        const now = aiBackend.monotonicNow()
        if (!untimed && now >= deadline) {
            finish()
            return false
        }
        return checkSectionClock(now)
    }

    function checkCurrentAnswer() {
        if (!canCheckAnswer || !acceptsExamInput())
            return
        const previous = answerChecks
        answerChecks = questions.map((_, index) => index === current || !!previous[index])
        if (!checkpoint()) {
            answerChecks = previous
            return
        }
        showHint = false
    }

    function selectAnswer(index) {
        if (answerChecked || !acceptsExamInput())
            return
        const updated = answers.slice()
        if (index < 0)
            updated[current] = []
        else if (question.correct.length === 1)
            updated[current] = [index]
        else
            updated[current] = selection.includes(index) ? selection.filter(item => item !== index)
                                                         : selection.concat(index)
        answers = updated
        checkpoint()
    }

    function writeResponse(value) {
        if (answerChecked || question.choices.length || !acceptsExamInput())
            return
        const updated = answers.slice()
        updated[current] = value.trim() ? [value] : []
        answers = updated
        checkpointSoon.restart()
    }

    function toggleFlag() {
        if (!acceptsExamInput())
            return
        const updated = flags.slice()
        updated[current] = !updated[current]
        flags = updated
        checkpoint()
    }

    function togglePicked(uid) {
        const updated = Object.assign({}, selectedForSet)
        if (updated[uid])
            delete updated[uid]
        else
            updated[uid] = true
        selectedForSet = updated
    }

    function updateExamClocks(now) {
        const elapsed = Math.max(0, Math.floor((now - startedAt) / 1000))
        sectionSeconds = sectionState?.expires > 0
            ? Math.max(0, Math.ceil((startedAt + sectionState.expires - now) / 1000)) : 0
        testElapsed = untimed ? elapsed : Math.min(duration, elapsed)
        remaining = untimed ? 0 : Math.max(0, Math.ceil((deadline - now) / 1000))
    }

    function reviewQuestions(review) {
        if (!review)
            return []
        if (review.questions)
            return review.questions
        const lookup = new Map(bank.map(item => [item.uid, item]))
        return (review.ids || []).map(uid => lookup.get(uid))
    }

    function wrongQuestionsForReview(review) {
        const wrong = []
        reviewQuestions(review).forEach((item, index) => {
            const selected = review.answers[index] || []
            if (item && Practice.result(item, selected, review.grades?.[index], review.answerChecks?.[index]) === "wrong")
                wrong.push(Object.assign({}, item, { selected, flagged: review.flags?.[index], questionIndex: index,
                    seconds: Math.round((review.timeByQuestion?.[index] || 0) / 1000) }))
        })
        return wrong
    }

    function gradeResponse(verdict) {
        const original = displayedReview
        const result = displayedResult
        if (!original || !result || question.type !== "descriptive" || !selection.length
                || original.grades?.[current] === verdict || !["correct", "wrong"].includes(verdict))
            return
        const previous = librarySnapshot()
        const grades = Object.assign({}, original.grades, { [current]: verdict })
        const review = Object.assign({}, original, { grades })
        const updated = Object.assign({}, result,
            Practice.summarize(questions, answers, result.seconds, result.title, review.marking, grades, review.answerChecks),
            { date: result.date, wrongIds: wrongQuestionsForReview(review).map(item => item.uid) })
        history = history.map(item => item.sessionId === reviewSessionId ? updated : item)
        attemptReviews = Object.assign({}, attemptReviews, { [reviewSessionId]: review })
        if (lastResult?.sessionId === reviewSessionId) {
            lastResult = updated
            lastReview = review
            lastWrong = wrongQuestionsForReview(review)
            lastMissed = questions.filter((item, index) => {
                const state = Practice.result(item, answers[index] || [], grades[index], review.answerChecks?.[index])
                return state === "wrong" || (state === "blank" && item.type !== "descriptive")
            }).map(item => item.uid)
        }
        const archive = AnswerHistory.regrade(answerHistory, question, selection, review.timeByQuestion?.[current],
            updated, answerId, current, original.grades?.[current], verdict, review.flags?.[current])
        if (persistEdit(previous, archive))
            notice = verdict === "correct" ? "Response marked correct." : "Response marked incorrect."
    }

    function historyAttemptsWithFlags(question, attempts, reviewCache = new Map()) {
        return attempts.map(entry => {
            if (typeof entry.flagged === "boolean" || !entry.sessionId)
                return entry
            if (!reviewCache.has(entry.sessionId)) {
                const review = storedReview(entry.sessionId)
                reviewCache.set(entry.sessionId, review?.flags ? {
                    flags: review.flags,
                    items: reviewQuestions(review).map(item => item ? {uid: item.uid, identity: answerId(item)} : null)
                } : null)
            }
            const review = reviewCache.get(entry.sessionId)
            if (!review)
                return entry
            const items = review.items
            const identity = answerId(question)
            const matches = item => item && (item.uid === question.uid || item.identity === identity)
            let index = entry.questionIndex
            if (!Number.isInteger(index) || !matches(items[index])) {
                const indices = items.map((item, position) => matches(item) ? position : -1).filter(position => position >= 0)
                index = indices.length === 1 ? indices[0] : -1
            }
            return typeof review.flags[index] === "boolean"
                ? Object.assign({}, entry, { flagged: review.flags[index] }) : entry
        })
    }

    function answerHistoryExport(scope) {
        const portable = AnswerHistory.empty()
        const reviewCache = new Map()
        const questionsById = new Map()
        for (const verdict of ["correct", "wrong"]) {
            if (scope !== "both" && scope !== verdict)
                continue
            for (const [id, record] of Object.entries(answerHistory[verdict])) {
                const exported = Object.assign({}, record, { attempts: historyAttemptsWithFlags(record.question, record.attempts, reviewCache) })
                if (verdict === "correct")
                    exported.mastered = isMastered(record.question)
                portable[verdict][id] = exported
                questionsById.set(id, record.question)
            }
        }
        if (scope !== "correct")
            portable.unresolved = answerHistory.unresolved || {}
        return { format: "fancy.ai-answer-history", version: 1, answerHistory: portable,
                 questions: Array.from(questionsById.values()) }
    }

    function legacyWrongArchive(data) {
        if (!Array.isArray(data?.questions)
                || (!data.attempt && !data.unavailableWrongAnswers
                    && !data.questions.some(item => Array.isArray(item?.wrongAttempts))))
            return null
        const archive = AnswerHistory.empty()
        archive.unresolved = data.unavailableWrongAnswers || {}
        for (const raw of data.questions) {
            const parsed = QuestionImport.normalize(JSON.stringify(raw)).questions
            if (parsed.length !== 1)
                return null
            const question = Object.assign(parsed[0], {
                uid: typeof raw.uid === "string" ? raw.uid : questionId(parsed[0])
            })
            const selected = Array.isArray(raw.selected) ? raw.selected : null
            const seconds = Number.isFinite(raw.seconds) ? raw.seconds : 0
            const attempts = Array.isArray(raw.wrongAttempts) ? raw.wrongAttempts : [{
                sessionId: data.attempt?.sessionId, title: data.attempt?.title, date: data.attempt?.date, seconds,
                questionIndex: raw.questionIndex, flagged: typeof raw.flagged === "boolean" ? raw.flagged : undefined,
                selectedAnswerText: raw.selectedAnswerText ?? (selected ? Practice.answerText(question, selected) : null),
                correctAnswerText: raw.correctAnswerText ?? Practice.answerText(question, question.correct)
            }]
            const id = answerId(question)
            const previous = archive.wrong[id]
            archive.wrong[id] = { question, selected, seconds: (previous?.seconds || 0) + seconds,
                attempts: AnswerHistory.mergeAttempts(previous?.attempts || [], attempts).entries }
        }
        return archive
    }

    function previewAnswerHistory(url) {
        stageAnswerHistory(aiBackend.readFile(url), true)
    }

    function stageAnswerHistory(source, required) {
        let data
        try {
            data = JSON.parse(source.trim().replace(/^```(?:json)?\s*/i, "").replace(/\s*```$/, ""))
        } catch (error) {
            if (required)
                notice = "Could not read this answer-history JSON."
            return required
        }
        const portable = data?.format === "fancy.ai-answer-history"
        const rawArchive = AnswerHistory.valid(data)
        const legacy = Array.isArray(data?.questions) && (data.unavailableWrongAnswers
            || data.questions.some(item => Array.isArray(item?.wrongAttempts))
            || (data.attempt && data.questions.some(item => item?.selectedAnswerText != null)))
        if (!required && !portable && !rawArchive && !legacy)
            return false
        answerHistoryToImport = null
        try {
            const archive = portable
                ? (data.version === 1 ? data.answerHistory : null)
                : rawArchive ? data : legacyWrongArchive(data)
            if (!AnswerHistory.valid(archive) || !["correct", "wrong"].every(verdict =>
                    Object.values(archive[verdict]).every(record => validStoredQuestion(record.question)
                        && (record.mastered === undefined || typeof record.mastered === "boolean")
                        && record.attempts.every(entry => (entry.flagged === undefined || typeof entry.flagged === "boolean")
                            && (entry.seconds === undefined || (Number.isFinite(entry.seconds) && entry.seconds >= 0))))))
                throw new Error("Invalid answer history")
            if (active) {
                notice = "Pause or finish your test before importing answer history."
                return true
            }
            answerHistoryToImport = archive
            addHistoryQuestions.checked = true
            if (importDialog.visible)
                importDialog.close()
            importAnswerHistoryConfirmation.open()
        } catch (error) {
            notice = "Could not read this answer-history file. Choose an answer-history or wrong-answer export."
            if (importDialog.visible)
                importStatus.text = notice
        }
        return true
    }

    function answerKeySignature(question) {
        if (question.type === "descriptive")
            return question.rubric || ""
        const values = question.choices.length
            ? question.correct.map(index => question.choices[index])
            : question.correct.map(value => question.type === "numerical" ? Number(value) : String(value).trim().toLowerCase())
        return JSON.stringify([values.sort(), question.type === "numerical" ? question.tolerance : null])
    }

    function importAnswerHistory(addQuestions) {
        const incoming = answerHistoryToImport
        if (!incoming || active)
            return
        const previous = librarySnapshot()
        const bankById = new Map(bank.map(question => [answerId(question), question]))
        if (addQuestions) {
            const missing = new Map()
            for (const verdict of ["correct", "wrong"]) {
                for (const record of Object.values(incoming[verdict])) {
                    const id = answerId(record.question)
                    if (!bankById.has(id) && !missing.has(id)) {
                        const parsed = QuestionImport.normalize(JSON.stringify(record.question)).questions[0]
                        if (parsed)
                            missing.set(id, parsed)
                    }
                }
            }
            if (missing.size) {
                mergeQuestions(Array.from(missing.values()))
                for (const question of bank)
                    bankById.set(answerId(question), question)
            }
        }
        const merged = AnswerHistory.merge(answerHistory, incoming, answerId, record => {
            const target = bankById.get(answerId(record.question)) || record.question
            return record.mastered !== false && (record.masteryRevision ?? 0) >= 0
                    && answerKeySignature(target) === answerKeySignature(record.question)
                ? masteryRevision(target) : -1
        })
        const recovered = AnswerHistory.recover(merged, bank, answerId, questionId)
        if (persistEdit(previous, recovered)) {
            answerHistoryToImport = null
            notice = "Answer history saved · " + Object.keys(recovered.correct).length + " correct · "
                + Object.keys(recovered.wrong).length + " wrong question records"
        }
    }

    function wrongAnswerExport(allAttempts) {
        const list = allAttempts ? allWrong : displayedWrong
        const reviewCache = new Map()
        const exported = { questions: list.map(question => Object.assign({}, question, {
            selectedAnswerText: question.selected ? Practice.answerText(question, question.selected) : null,
            correctAnswerText: Practice.answerText(question, question.correct),
            wrongAttempts: allAttempts ? historyAttemptsWithFlags(question, question.wrongAttempts || [], reviewCache) : undefined
        })) }
        if (!allAttempts)
            exported.attempt = displayedResult
        else if (unavailableWrongCount)
            exported.unavailableWrongAnswers = answerHistory.unresolved
        return exported
    }

    function submitExam() {
        if (acceptsExamInput())
            finish()
    }

    function finish() {
        if (!active)
            return
        confirmation.close()
        recordQuestionTime()
        active = false
        updateExamClocks(aiBackend.monotonicNow())
        const stats = Practice.summarize(questions, answers, testElapsed, examTitle, marking, {}, answerChecks)
        stats.sessionId = sessionId
        const optionResponses = {}
        const optionChoices = {}
        questions.forEach((item, index) => {
            if (item.choices.length && answers[index].length) {
                if (!optionResponses[item.uid])
                    optionResponses[item.uid] = []
                optionResponses[item.uid].push(answers[index])
                optionChoices[item.uid] = item.choices
            }
        })
        stats.optionResponses = optionResponses
        stats.optionChoices = optionChoices
        lastResult = stats
        reviewSessionId = sessionId
        finished = true
        resultsFilter = stats.wrong ? "wrong" : stats.blank ? "blank" : stats.pending ? "pending" : "correct"
        showScoreSummary = true
        const missed = []
        const wrong = []
        questions.forEach((item, index) => {
            const state = Practice.result(item, answers[index], undefined, answerChecks[index])
            if (state === "wrong" || (state === "blank" && item.type !== "descriptive"))
                missed.push(item.uid)
            if (state === "wrong")
                wrong.push(Object.assign({}, item, { selected: answers[index], flagged: flags[index], questionIndex: index,
                    seconds: Math.round((timeByQuestion[index] || 0) / 1000) }))
        })
        lastWrong = wrong
        stats.wrongIds = wrong.map(item => item.uid)
        lastMissed = missed
        lastReview = { ids: questions.map(item => item.uid), questions, answers, flags, answerChecks, title: examTitle,
                       duration, remaining, untimed, marking, sectionLimits, timeByQuestion, grades: {} }
        attemptReviews = Object.assign({}, attemptReviews, { [sessionId]: lastReview })
        history = [stats].concat(history)
        const archive = AnswerHistory.record(answerHistory, questions, answers, timeByQuestion, stats, answerId, {}, flags, answerChecks)
        if (saveDatabase(librarySnapshot(), archive)) {
            aiBackend.saveAttempt("")
        } else {
            answerHistory = archive
            answerHistoryPending = true
            completionSavePending = true
            notice = "Could not save the test result. The unfinished checkpoint was kept."
        }
        current = 0
        mode = 2
        page?.resetQuestionScroll()
    }

    function storedReview(id) {
        const reference = attemptReviews[id]
        if (reference && typeof reference === "object")
            return reference
        if (lastResult?.sessionId === id && lastReview)
            return lastReview
        if (typeof reference !== "string")
            return null
        const data = aiBackend.loadReview(reference)
        return data ? JSON.parse(data) : null
    }

    function canReview(id) {
        return !!attemptReviews[id] || (!!lastReview && (lastResult?.sessionId || "") === id)
    }

    function reviewLast() {
        reviewAttempt(lastResult?.sessionId || "")
    }

    function reviewAttempt(id) {
        if (active || !canReview(id))
            return
        const review = storedReview(id)
        const items = review ? reviewQuestions(review) : []
        if (!items.length || items.some(item => !item)) {
            notice = "Some questions from this attempt are unavailable."
            return
        }
        reviewSessionId = id
        current = 0
        questions = items
        answers = review.answers
        flags = review.flags
        answerChecks = review.answerChecks || []
        examTitle = review.title
        duration = review.duration
        remaining = review.remaining
        testElapsed = displayedResult?.seconds || 0
        showScoreSummary = false
        marking = review.marking || defaultMarking
        sectionLimits = review.sectionLimits || null
        untimed = !!review.untimed
        finished = true
        mode = 2
    }

    function updateKey(uid, indices) {
        const before = bank.find(item => item.uid === uid)
        if (!before)
            return
        const previous = librarySnapshot()
        const after = Object.assign({}, before, { correct: indices.slice().sort((a, b) => a - b) })
        bank = bank.map(item => item.uid === uid ? after : item)
        if (JSON.stringify(before.correct) !== JSON.stringify(after.correct))
            invalidateMastery(before, after)
        if (!persistEdit(previous))
            return false
        notice = "Answer key saved."
        return true
    }

    function retake(items, title, minutes, practice, rules, retry) {
        const byUid = new Map(bank.map(question => [question.uid, question]))
        const available = items.map(question => retry ? question : byUid.get(question.uid))
                               .filter(question => question && Practice.eligible(question))
        begin(available, title, minutes, practice, rules, false, retry)
    }

    function startSimulator() {
        if (active)
            return
        if (pendingAttempt) {
            resumeAttempt()
            return
        }
        const plan = aiBackend.simulatorPlan(bankMetadata, savedSets, excludedQuestions,
            preferences.simulatorSource, plannedTest?.setId || "", preferences.simulatorCount,
            preferences.simulatorMinutes, true)
        if (!plan.canStart)
            return
        const byId = new Map(bank.map(question => [question.uid, question]))
        const pool = plan.pool.map(uid => byId.get(uid)).filter(Boolean)
        const items = plan.mixed ? Practice.chooseMixed(pool, plan.count, preferences.simulatorShuffle)
                                 : Practice.choose(pool, plan.count, preferences.simulatorShuffle)
        begin(items, plan.title, plan.minutes, simulatorUntimed, plan.marking || defaultMarking, false, false, plan.sectionLimits)
    }

    function returnToSimulatorStart() {
        if (active)
            return
        clearCompletedReview()
        mode = 2
    }

    function clearCompletedReview() {
        if (typeof attemptReviews[lastResult?.sessionId] === "string")
            lastReview = null
        finished = false
        reviewSessionId = ""
        showScoreSummary = false
        questions = []
        current = 0
    }

    function newSetId() {
        return Date.now() + "-" + Math.random().toString(36).slice(2)
    }

    function questionsForIds(ids) {
        const byUid = new Map(bank.map(question => [question.uid, question]))
        return Array.from(new Set(ids)).map(uid => byUid.get(uid)).filter(Boolean)
    }

    function parseMinutes(text) { return clocks.minutesValue(text) }

    function formatClock(seconds, showHours) { return clocks.format(seconds, showHours) }

    function saveSetDraft(set) {
        const previous = savedSets
        const index = previous.findIndex(item => item.setId === set.setId)
        if (index < 0) {
            savedSets = [set].concat(previous)
        } else {
            const updated = previous.slice()
            updated[index] = set
            savedSets = updated
        }
        if (!persist()) {
            savedSets = previous
            return false
        }
        notice = set.name + " saved."
        return true
    }

    function playSet(set, practice) {
        const items = questionsForIds(set.ids).filter(item => Practice.eligible(item) && keepForPractice(item))
        if (set.mixedChoice && !Practice.chooseMixed(items, 2, false).length) {
            notice = "This mixed set needs an eligible single-answer and multi-select question."
            return
        }
        begin(items, set.name, set.minutes, practice, set.marking, false, false, set.sectionLimits)
    }

    Component.onCompleted: {
        try { fallbackProviders = JSON.parse(preferences.aiFallbackEndpoints) } catch (error) { fallbackProviders = [] }
        aiBackend.resetSetsPracticeTimer(setsPracticeDuration)
        if (!promptForDatabase && aiBackend.configuredDatabaseFolder) {
            const error = aiBackend.openConfiguredDatabase()
            if (!error) {
                openWorkspace()
                return
            }
            databaseSetup.problem = error
        }
        databaseSetup.open()
    }
    onClosing: close => {
        if (setWorkspace?.hasUnsavedDraft) {
            close.accepted = false
            setWorkspace.confirmClose(() => app.close())
            return
        }
        if (!checkpoint() || ((answerHistoryPending || completionSavePending) && !persist())) {
            close.accepted = false
            return
        }
        rememberDashboard()
    }


    Shortcut {
        sequence: "Ctrl+M"
        enabled: app.active && app.mode === 2 && !confirmation.visible
        onActivated: app.toggleFlag()
    }
    Shortcut {
        sequence: "Escape"
        enabled: app.mode === 2 && app.finished
        onActivated: app.returnToSimulatorStart()
    }
    Shortcut {
        sequence: "Alt+Left"
        enabled: app.mode === 2 && app.canVisitQuestion(app.current - 1) && !confirmation.visible
        onActivated: app.visitQuestion(app.current - 1)
    }
    Shortcut {
        sequence: "Alt+Right"
        enabled: app.mode === 2 && app.canVisitQuestion(app.current + 1) && !confirmation.visible
        onActivated: app.visitQuestion(app.current + 1)
    }

    Timer {
        interval: 60000
        running: app.dashboardOpen
        repeat: true
        onTriggered: app.refreshDueStudy()
    }

    Timer {
        interval: 1000
        repeat: true
        running: (!!app.plannedTest && !app.plannedTest.notified) || scheduler.visible
        onTriggered: app.refreshPlan()
    }

    Timer {
        interval: 5000
        repeat: true
        running: app.active
        onTriggered: app.checkpoint()
    }

    Timer {
        id: checkpointSoon
        interval: 350
        onTriggered: app.checkpoint()
    }

    Timer {
        interval: 250
        repeat: true
        running: app.active
        onTriggered: {
            app.updateExamClocks(aiBackend.monotonicNow())
            app.acceptsExamInput()
        }
    }

    component Copy: ExpressiveText {
        secondary: true
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
    }

    component Action: ExpressiveButton {
        property alias primary: action.filled
        property alias glyph: action.symbol
        id: action
        implicitHeight: Theme.fieldHeight
    }

    component Field: ExpressiveField {}

    component Select: SurfaceSelect {}

    component FilterSelect: Select {
        id: filterSelect
        property string chosen: ""

        function clearSelection() {
            chosen = ""
            currentIndex = 0
        }

        function restoreSelection() {
            if (chosen) {
                const index = model.indexOf(chosen)
                if (index >= 0)
                    currentIndex = index
                else
                    clearSelection()
            }
        }

        onActivated: chosen = currentIndex > 0 ? currentText : ""
        onModelChanged: Qt.callLater(restoreSelection)
    }

    component Toggle: ExpressiveSwitch {}



    onNoticeChanged: {
        if (notice)
            dismissNotice.restart()
    }

    Timer {
        id: dismissNotice
        interval: 5500
        onTriggered: app.notice = ""
    }



    component Card: ExpressiveSurface {}

    component SectionTitle: Copy {
        Layout.fillWidth: true
        color: app.ink
        font.pixelSize: 21
        font.bold: true
    }

    readonly property Item workspaceBody: workspace.workspace
    readonly property Item bankWorkspace: bankLoader.item
    readonly property Item setWorkspace: setsLoader.item
    readonly property Item page: sessionLoader.item
    property string resultsFilter: "wrong"
    property bool resultsSectionsExpanded: false

    MainShell {
        id: workspace
        anchors.fill: parent
        enabled: !!aiBackend.databaseFolder
        dark: app.dark
        motion: app.motionMs
        mode: app.mode
        focusTest: app.mode === 2 && app.active
        preview: app.previewDashboard
        timerText: app.active && app.mode !== 2 ? (app.untimed ? app.elapsedText : app.formatClock(aiBackend.setsExamSeconds, true)) : ""
        metadataStatus: app.backgroundAiStatus
        notice: app.notice
        onNavigate: destination => {
            if (destination === 2 && app.finished)
                app.returnToSimulatorStart()
            else
                app.mode = destination
        }
        onAction: (name, trigger) => {
            if (["import", "reset", "studio"].includes(name))
                app.loadStudyData()
            switch (name) {
            case "import": importDialog.open(); break
            case "ai": providerDialog.open(); break
            case "appearance": appearanceDialog.openAt(trigger); break
            case "diagnostics": diagnosticsPanel.open(); break
            case "clocks": clocksPanel.openAt(trigger); break
            case "reset": resetHub.openAt(trigger); break
            case "notifications": simulatorStatus.openAt(trigger); break
            case "search": app.mode = 0; Qt.callLater(() => bankWorkspace?.focusSearch()); break
            case "studio": studioDialog.open(); break
            case "submit": confirmation.open(); break
            }
        }





        ColumnLayout {
            parent: app.workspaceBody
            anchors.fill: parent
            spacing: 10

            StackLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: app.mode

                Loader {
                    id: bankLoader
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    property bool visited: false
                    active: visited || app.mode === 0
                    onLoaded: Qt.callLater(() => bankLoader.visited = true)
                    sourceComponent: QuestionBank {
                        controller: app
                        core: aiBackend
                        dark: app.dark
                        reducedMotion: app.reduceUiMotion
                        preview: preferences.dashboardDataMode === 1
                        aiAvailable: !app.aiBusy
                        selectedFillFields: importDialog.selectedFields
                        onConfigureFill: fillFieldSettings.open()
                        onUseLiveBank: preferences.dashboardDataMode = 0
                        onShowPreview: preferences.dashboardDataMode = 1
                        onBulkEditRequested: selected => bulkEditor.edit(selected)
                        onBulkLogRequested: bulkLog.openFirst()
                        onEdit: question => questionEditor.edit(question)
                        onNotes: question => noteEditor.edit(question)
                        onKey: question => {
                            keyEditor.item = question
                            keyEditor.indices = []
                            keyEditor.open()
                        }
                        onBuildPicked: {
                            app.mode = 1
                            setWorkspace?.usePicked()
                        }
                        onFillEntireBank: importDialog.startMetadataBatch("")
                        onBatchMetadata: tagBatchDialog.open()
                        onRequestMetadata: question => app.requestBankMetadata(question)
                        onDuplicate: question => {
                            const copy = Object.assign({}, question, {uid: newSetId(), addedAt: Date.now()})
                            bank = bank.concat(copy)
                            if (persist())
                                bankWorkspace.reveal(copy)
                            else
                                bank = bank.filter(item => item.uid !== copy.uid)
                        }
                    }
                }

                Loader {
                    id: setsLoader
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    property bool visited: false
                    active: visited || app.mode === 1
                    onLoaded: Qt.callLater(() => setsLoader.visited = true)
                    sourceComponent: Sets {
                        controller: app
                        core: aiBackend
                        dark: app.dark
                        reducedMotion: app.reduceUiMotion
                        preview: app.previewDashboard
                        skipMastered: aiBackend.skipMastered
                        skipPreviouslyWrong: preferences.skipPreviouslyWrong
                        onNavigate: mode => app.mode = mode
                        onEditOptions: set => setEditor.edit(app.savedSets.findIndex(item => item.setId === set.setId))
                        onRequestedPreview: setPreview.open()
                        onSkipChanged: enabled => aiBackend.skipMastered = enabled
                        onSkipWrongChanged: enabled => preferences.skipPreviouslyWrong = enabled
                        onImportSet: {
                            if (!importDialog.busy)
                                importDialog.asSet = true
                            importDialog.open()
                        }
                        onShowImports: importHistoryPanel.open()
                        onGenerate: studioDialog.open()
                        onPracticeSettings: {
                            setsPracticeMinutesField.text = String(preferences.setPracticeMinutes)
                            setsTimerPanel.open()
                        }
                    }
                }

                Loader {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    active: app.simulatorLanding
                    sourceComponent: SimulatorStart {
                        dark: app.dark
                        motion: app.reduceUiMotion ? 0 : Theme.duration
                        plan: app.simulatorPlan
                        pending: !!app.pendingAttempt
                        pausedAttempt: app.pendingAttempt
                        pausedClock: {
                            const attempt = pausedAttempt
                            if (!attempt)
                                return ""
                            const elapsed = Math.max(0, Math.floor(((attempt.pausedAt || Date.now()) - attempt.startedAt) / 1000))
                            return clocks.format(attempt.untimed ? elapsed : Math.min(attempt.duration, elapsed), false) + " elapsed"
                        }
                        skipMastered: aiBackend.skipMastered
                        skipPreviouslyWrong: preferences.skipPreviouslyWrong
                        untimed: app.simulatorUntimed
                        onSettings: testSetup.openSetup()
                        onStart: app.startSimulator()
                        onSkipChanged: enabled => aiBackend.skipMastered = enabled
                        onSkipWrongChanged: enabled => preferences.skipPreviouslyWrong = enabled
                    }
                }

                Loader {
                    id: analyticsLoader
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    property bool visited: false
                    active: visited || app.mode === 3
                    onLoaded: Qt.callLater(() => analyticsLoader.visited = true)
                    sourceComponent: Analytics {
                        controller: app
                        core: aiBackend
                        dark: app.dark
                        motion: app.reduceUiMotion ? 0 : Theme.duration
                        preview: app.previewDashboard
                        onReviewRequested: id => app.reviewAttempt(id)
                        onStudyAction: name => {
                            switch (name) {
                            case "backup": backupMenu.open(); break
                            case "flashcards": flashcardReview.showNext(); break
                            case "mistakes": mistakeReport.open(); break
                            case "review": app.reviewLast(); break
                            case "retry": {
                                const review = app.storedReview(app.lastResult?.sessionId || "")
                                const ids = new Set(app.lastMissed)
                                const items = review ? app.reviewQuestions(review).filter(item => item && ids.has(item.uid))
                                    : app.lastWrong.concat(app.bank.filter(item => ids.has(item.uid)
                                        && !app.lastWrong.some(wrong => wrong.uid === item.uid)))
                                app.retake(items, "Missed questions", 15, false, null, true)
                                break
                            }
                            case "answer-history": answerHistoryMenu.open(); break
                            }
                        }
                    }
                }

                Loader {
                    id: dashboardLoader
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    property bool visited: false
                    active: visited || app.mode === 4
                    onLoaded: Qt.callLater(() => { dashboardLoader.visited = true; app.refreshDueStudy() })
                    sourceComponent: Dashboard {
                        controller: app
                        core: aiBackend
                        dark: app.dark
                        preview: app.previewDashboard
                        reducedMotion: app.reduceUiMotion
                        nextTestTime: app.plannedTest?.time || 0
                        nextTestName: app.plannedTest?.name || ""
                        nextTestDue: app.plannedTestDue

                        onNavigate: destination => app.mode = destination
                        onStartReview: { app.loadStudyData(); flashcardReview.showNext() }
                        onScheduleTest: { app.loadStudyData(); scheduler.openPlanner() }
                        onStartTest: {
                            if (app.active)
                                app.mode = 2
                            else if (app.pendingAttempt)
                                app.resumeAttempt()
                            else
                                app.returnToSimulatorStart()
                        }
                        onPracticeMode: {
                            app.loadStudyData()
                            if (app.active)
                                app.mode = 2
                            else if (app.pendingAttempt)
                                app.resumeAttempt()
                            else
                                app.begin(Practice.choose(app.bank.filter(item => Practice.eligible(item) && app.keepForPractice(item)),
                                                         12, true), "Untimed practice", 15, true)
                        }
                    }
                }
            }
        }
    }

    DeferredPanel {
        id: backupMenu
        sourceComponent: Panel {
            id: panel
            title: "Database backup"
            width: Math.min(app.width - 36, 420)
            body: ColumnLayout {
                Action {
                    text: "Export full backup"
                    enabled: !app.analyticsWriting
                    onClicked: { panel.close(); backupDialog.open() }
                }
                Action {
                    text: "Restore from backup…"
                    enabled: !app.active && !app.aiBusy && !app.analyticsWriting
                    onClicked: { panel.close(); restoreBackupDialog.open() }
                }
            }
        }
    }

    NativeDialogs.FileDialog {
        id: restoreBackupDialog
        title: "Choose a fancy.ai backup"
        fileMode: NativeDialogs.FileDialog.OpenFile
        nameFilters: ["JSON (*.json)"]
        onAccepted: app.previewBackup(selectedFile)
    }

    Panel {
        id: restoreBackupConfirmation
        title: "Replace this database?"
        width: Math.min(app.width - 36, 440)
        body: Copy {
            text: "Restore " + (app.backupToRestore?.bank.length || 0) + " questions, "
                + (app.backupToRestore?.savedSets.length || 0) + " sets, and "
                + (app.backupToRestore?.history.length || 0) + " results. This replaces the current database, including its unfinished test."
        }
        footer: ConfirmationButtons { dialog: restoreBackupConfirmation; label: "Restore backup" }
        onAccepted: app.restoreBackup()
        onRejected: app.backupToRestore = null
    }

    NativeDialogs.FileDialog {
        id: backupDialog
        title: "Export full backup"
        fileMode: NativeDialogs.FileDialog.SaveFile
        nameFilters: ["JSON (*.json)"]
        defaultSuffix: "json"
        onAccepted: {
            const data = Object.assign({ version: 2, answerHistory: app.answerHistory }, app.librarySnapshot())
            const attempt = app.active ? app.attemptSnapshot() : app.pendingAttempt
            if (attempt)
                data.unfinishedAttempt = attempt
            app.writeAnalyticsFile(selectedFile, data, "backup")
        }
    }

    Panel {
        id: answerHistoryMenu
        title: "Answer history"
        width: Math.min(app.width - 36, 450)
        body: ColumnLayout {
            spacing: 10
            Select {
                id: answerHistoryScope
                Layout.fillWidth: true
                model: ["Correct and wrong", "Correct only", "Wrong only"]
                Accessible.name: "Answer history to export"
            }
            Flow {
                Layout.fillWidth: true
                spacing: 6
                Action {
                    text: "Export history"
                    enabled: !app.analyticsWriting && (answerHistoryScope.currentIndex !== 2
                        && Object.keys(app.answerHistory.correct).length > 0
                        || answerHistoryScope.currentIndex !== 1 && (app.allWrong.length > 0 || app.unavailableWrongCount > 0))
                    onClicked: {
                        historyExportDialog.scope = ["both", "correct", "wrong"][answerHistoryScope.currentIndex]
                        answerHistoryMenu.close()
                        historyExportDialog.open()
                    }
                }
                Action {
                    text: "Import history…"
                    enabled: !app.active
                    onClicked: { answerHistoryMenu.close(); historyImportDialog.open() }
                }
                Action { text: "Close"; onClicked: answerHistoryMenu.close() }
            }
        }
    }

    NativeDialogs.FileDialog {
        id: historyExportDialog
        property string scope: "both"
        title: "Export answer history"
        fileMode: NativeDialogs.FileDialog.SaveFile
        nameFilters: ["JSON (*.json)"]
        defaultSuffix: "json"
        onAccepted: app.writeAnalyticsFile(selectedFile, app.answerHistoryExport(scope), "answer-history")
    }

    NativeDialogs.FileDialog {
        id: historyImportDialog
        title: "Import answer history"
        fileMode: NativeDialogs.FileDialog.OpenFile
        nameFilters: ["JSON (*.json)"]
        onAccepted: app.previewAnswerHistory(selectedFile)
    }

    Panel {
        id: importAnswerHistoryConfirmation
        title: "Import answer history?"
        width: Math.min(app.width - 36, 460)
        body: ColumnLayout {
            spacing: 8
            Copy {
                Layout.fillWidth: true
                text: "Merge " + Object.keys(app.answerHistoryToImport?.correct || {}).length + " correct and "
                    + Object.keys(app.answerHistoryToImport?.wrong || {}).length + " wrong question records into this database."
            }
            Toggle { id: addHistoryQuestions; text: "Add missing questions to the bank"; checked: true }
        }
        footer: ConfirmationButtons { destructive: false; dialog: importAnswerHistoryConfirmation; label: "Import history" }
        onAccepted: app.importAnswerHistory(addHistoryQuestions.checked)
        onRejected: app.answerHistoryToImport = null
    }

    NativeDialogs.FileDialog {
        id: exportDialog
        property bool allAttempts: false
        title: allAttempts ? "Export all wrong answers" : "Export wrong answers from this test"
        fileMode: NativeDialogs.FileDialog.SaveFile
        nameFilters: ["JSON (*.json)"]
        defaultSuffix: "json"
        onAccepted: app.writeAnalyticsFile(selectedFile, app.wrongAnswerExport(allAttempts), "wrong")
        function openFor(includeAll) {
            allAttempts = includeAll
            open()
        }
    }

    Loader {
        parent: app.workspaceBody
        z: 1
        active: app.mode === 2 && app.finished && app.showScoreSummary && !!app.displayedResult
        anchors.fill: parent
        sourceComponent: SimulatorResults {
            controller: app
            filter: app.resultsFilter
            sectionsExpanded: app.resultsSectionsExpanded
            onFilterChanged: app.resultsFilter = filter
            onSectionsExpandedChanged: app.resultsSectionsExpanded = sectionsExpanded
            onReviewRequested: index => {
                if (index >= 0)
                    app.current = index
                app.showScoreSummary = false
            }
            onRetakeRequested: resetConfirmation.ask("restart")
            onRetryRequested: items => app.retake(items, "Missed questions", app.duration / 60,
                                                  app.untimed, app.marking, true)
            onNewTestRequested: app.returnToSimulatorStart()
            onAnalyticsRequested: app.mode = 3
            onExportRequested: exportDialog.openFor(false)
        }
    }

    Loader {
        id: sessionLoader
        readonly property var sessionController: app
        parent: app.workspaceBody
        z: 1
        active: app.mode === 2 && app.questions.length > 0 && !app.showScoreSummary
        anchors.fill: parent
        sourceComponent: SimulatorSession {
            controller: sessionLoader.sessionController
            onSubmitRequested: confirmation.open()
            onNotesRequested: question => noteEditor.edit(question)
        }
    }

    NativeDialogs.FileDialog {
        id: filePicker
        title: "Open question bank"
        nameFilters: ["Question files (*.json *.jsonl *.ndjson *.txt *.csv *.md)", "All files (*)"]
        property int revision: 0
        property string pendingName: ""
        onAccepted: {
            pendingName = selectedFile.toString().split("/").pop()
            sourceText.clear()
            importDialog.fileSource = ""
            importDialog.fileName = ""
            app.imported = null
            importStatus.text = "Reading question file…"
            aiBackend.readQuestionFile(selectedFile, ++revision)
        }
        Connections {
            target: aiBackend
            function onQuestionFileRead(request, source, normalized, error) {
                if (request !== filePicker.revision || !importDialog.visible)
                    return
                if (error) {
                    importStatus.text = error
                    return
                }
                sourceText.text = ""
                importDialog.fileSource = source
                importDialog.fileName = filePicker.pendingName
                app.stageImport(source, false, normalized)
            }
        }
    }

    Connections {
        target: aiBackend
        function onAnalyticsExportFinished(operation, successful) {
            app.analyticsWriting = false
            app.analyticsStatus = operation === "backup"
                ? (successful ? "Backup exported." : "Could not write the backup.")
                : operation === "answer-history"
                    ? (successful ? "Answer history exported." : "Could not write the answer-history file.")
                : (successful ? "Wrong answers exported." : "Could not write the export file.")
            if (app.mode !== 3)
                app.notice = app.analyticsStatus
        }
        function onSetsPracticeEnded() { app.notice = "The Sets practice timer has finished." }
        function onFileError(error) {
            if (importDialog.visible)
                importStatus.text = error
            else
                app.notice = error
        }
        function onModelsReady(endpoint, discovered, error, token) {
            if (importDialog.discoveryToken === token && importDialog.discoveryEndpoint === endpoint) {
                importDialog.receiveLocalModels(discovered, error)
                return
            }
            const form = app.discoveryForm
            if (!form || token !== form.discoveryToken || endpoint !== form.endpointField.text.trim() || form.requestedKey !== form.keyField.text)
                return
            form.availableModels = discovered
            form.status = error || (discovered.length + " models found")
            if (!form.modelField.text.trim() && discovered.length === 1)
                form.modelField.text = discovered[0]
        }
        function onStudioChunk(text) {
            if (!app.studioBusy)
                return
            studioOutput.insert(studioOutput.length, text)
            studioStatus.text = "Receiving response…"
        }
        function onNormalized(result, error) {
            const block = result.match(/```(?:json)?\s*([\s\S]*?)```/i)
            const response = block ? block[1] : result
            if (app.enrichmentBusy) {
                app.enrichmentBusy = false
                if (app.bankMetadataRequest)
                    app.receiveBankMetadata(response, error)
                else if (importDialog.batchRunning)
                    importDialog.receiveBatch(response, error)
                else
                    importFields.receive(response, error)
                return
            }
            if (app.studioBusy) {
                app.studioBusy = false
                studioDialog.complete(result, response, error)
                return
            }
            if (app.testingModel) {
                app.testingModel = false
                const test = error ? null : QuestionImport.normalize(response)
                primaryConnection.status = error || (test.questions.length === 1 && Practice.keyed(test.questions[0])
                    ? "Model test passed." : "Model responded but did not return a valid answer key.")
                return
            }
            app.readingWithAi = false
            if (error)
                importStatus.text = error
            else
                app.stageImport(response)
        }
    }

    component ConfirmationButtons: ExpressiveActions {
        id: buttons
        required property var dialog
        required property string label
        property bool destructive: true
        Action { text: "Cancel"; onClicked: buttons.dialog.reject() }
        Action { text: buttons.label; primary: true; destructive: buttons.destructive; onClicked: buttons.dialog.accept() }
    }

    component Panel: ExpressiveDialog {}

    component DeferredPanel: Loader {
        id: deferred
        active: false

        function open() {
            active = true
            item.open()
        }
        function openAt(trigger) {
            active = true
            item.openAt(trigger)
        }

        Connections {
            target: deferred.item
            function onClosed() {
                Qt.callLater(() => {
                    if (deferred.item && !deferred.item.visible)
                        deferred.active = false
                })
            }
        }
    }

    NativeDialogs.FolderDialog {
        id: databasePicker
        title: "Choose the database folder"
        onAccepted: databaseSetup.finishSetup(aiBackend.openDatabase(selectedFolder))
    }

    Panel {
        id: databaseSetup
        title: "Choose a database location"
        width: Math.min(app.width - 36, 540)
        closePolicy: Popup.NoAutoClose
        property string problem: ""

        function finishSetup(error) {
            problem = error
            if (error)
                return
            app.openWorkspace()
            close()
        }

        body: ColumnLayout {
            spacing: 12
            Copy {
                Layout.fillWidth: true
                text: "Choose where fancy.ai will store your question bank, saved sets, and practice progress. Selecting a folder with an existing fancy.ai database opens that data."
            }
            Copy {
                Layout.fillWidth: true
                text: "Use the default folder to keep any existing local study data."
            }
            Copy {
                Layout.fillWidth: true
                text: aiBackend.defaultDatabaseFolder
                font.family: "monospace"
            }
            Copy {
                Layout.fillWidth: true
                visible: !!databaseSetup.problem
                text: databaseSetup.problem
                color: app.danger
            }
            RowLayout {
                Layout.fillWidth: true
                Action { text: "Quit"; onClicked: Qt.quit() }
                Item { Layout.fillWidth: true }
                Action {
                    text: "Use default"
                    enabled: !!aiBackend.defaultDatabaseFolder
                    onClicked: databaseSetup.finishSetup(aiBackend.openDefaultDatabase())
                }
                Action { text: "Browse…"; primary: true; onClicked: databasePicker.open() }
            }
        }
    }

    DeferredPanel {
        id: diagnosticsPanel
        sourceComponent: Panel {
            id: panel
            title: "Support & reference"
            width: Math.min(app.width - 36, 540)
            body: ColumnLayout {
                spacing: 10
                Copy { Layout.fillWidth: true; text: "Database folder" }
                Field { Layout.fillWidth: true; readOnly: true; text: aiBackend.databaseFolder; Accessible.name: "Database folder" }
                Copy { Layout.fillWidth: true; text: "Log file" }
                Field {
                    Layout.fillWidth: true
                    readOnly: true
                    text: diagnosticLogPath || "Logging to the terminal"
                    Accessible.name: "Log file"
                }
                Copy { Layout.fillWidth: true; text: "Reference data" }
                Action {
                    text: app.previewDashboard ? "Use my study data" : "Show reference preview"
                    onClicked: {
                        preferences.dashboardDataMode = app.previewDashboard ? 0 : 1
                        panel.close()
                    }
                }
            }

            footer: ExpressiveActions {
                Action {
                    text: "Copy log path"
                    visible: !!diagnosticLogPath
                    onClicked: aiBackend.copyText(diagnosticLogPath)
                }
                Action { text: "Done"; primary: true; onClicked: panel.close() }
            }
        }
    }

    Panel {
        id: studioDialog
        property int requestTask: 0
        property var generated: []
        title: "AI Studio"
        width: Math.min(app.width - 36, 670)
        closePolicy: app.studioBusy ? Popup.NoAutoClose : (Popup.CloseOnEscape | Popup.CloseOnPressOutside)

        function complete(raw, response, error) {
            if (studioOutput.text !== (error || raw))
                studioOutput.text = error || raw
            else if (!error)
                responseMotion.play()
            if (!error && requestTask === 0) {
                const parsed = QuestionImport.normalize(response)
                generated = parsed.questions.filter(Practice.keyed)
                studioStatus.text = generated.length ? generated.length + " validated questions. Review before adding."
                                                       : parsed.error || "No generated questions had usable answer keys."
            } else {
                studioStatus.text = ""
            }
        }

        body: ColumnLayout {
            spacing: 8
            Select {
                id: studioTask
                Layout.fillWidth: true
                enabled: !app.studioBusy
                model: ["Generate questions", "Explain a question", "Ask the tutor", "Review a written answer", "Create a study plan"]
            }
            RowLayout {
                Layout.fillWidth: true
                visible: studioTask.currentIndex === 0
                enabled: !app.studioBusy
                Copy { text: "Questions" }
                SpinBox { id: generatedCount; from: 1; to: 10; value: 5 }
                Select { id: quizDifficulty; Layout.fillWidth: true; model: ["Mixed difficulty"].concat(QuestionImport.difficultyLevels) }
                Select { id: quizFormat; Layout.fillWidth: true; model: ["Mixed types", "Single choice", "Multiple select", "Fill-in", "Numerical"] }
            }
            ScrollView {
                Layout.fillWidth: true
                Layout.preferredHeight: 112
                contentWidth: availableWidth
                clip: true
                ExpressiveEditor {
                    id: studioPrompt
                    placeholderText: "Enter a topic, question, notes, or grading rubric"
                    readOnly: app.studioBusy
                    textFormat: TextEdit.PlainText
                    wrapMode: TextEdit.Wrap
                }
            }
            Copy {
                Layout.fillWidth: true
                text: modelId.text ? "Model: " + modelId.text + " · Send shares this prompt with the configured endpoint."
                                   : "Choose a chat model in AI settings."
            }
            ScrollView {
                Layout.fillWidth: true
                Layout.preferredHeight: 140
                contentWidth: availableWidth
                clip: true
                ExpressiveEditor {
                    id: studioOutput
                    opacity: responseMotion.opacity
                    transform: Translate { y: responseMotion.offset }
                    readOnly: true
                    placeholderText: app.studioBusy ? "" : "The model’s response will appear here."
                    Column {
                        width: Math.max(0, parent.width - Mui.spacing(4))
                        x: Mui.spacing(2)
                        y: Mui.spacing(2)
                        spacing: Mui.spacing(1)
                        visible: app.studioBusy && !studioOutput.length
                        ExpressiveSkeleton { width: parent.width * 0.95 }
                        ExpressiveSkeleton { width: parent.width * 0.82 }
                        ExpressiveSkeleton { width: parent.width * 0.55 }
                    }
                    textFormat: TextEdit.PlainText
                    wrapMode: TextEdit.Wrap
                }
            }
            ExpressiveProgress {
                Layout.fillWidth: true
                visible: app.studioBusy
                indeterminate: true
                Accessible.name: "Waiting for AI response"
            }
            Copy { id: studioStatus; Layout.fillWidth: true }
            MotionCue { id: responseMotion; permitted: studioDialog.visible }
            Connections {
                target: studioOutput
                function onTextChanged() { if (studioDialog.visible && !app.studioBusy && studioOutput.text) responseMotion.play() }
            }
        }

        footer: ExpressiveActions {
            Action {
                text: app.studioBusy ? "Cancel" : "Send"
                primary: true
                enabled: app.studioBusy || (!app.readingWithAi && !app.testingModel && !app.enrichmentBusy && !!modelId.text.trim()
                                            && !!apiUrl.text.trim() && !!studioPrompt.text.trim())
                onClicked: {
                    if (app.studioBusy) {
                        aiBackend.cancelNormalization()
                        return
                    }
                    studioDialog.requestTask = studioTask.currentIndex
                    studioDialog.generated = []
                    studioOutput.clear()
                    studioStatus.text = "Waiting for the model…"
                    app.studioBusy = true
                    const source = studioDialog.requestTask === 0
                        ? "Questions: " + generatedCount.value + "\nDifficulty: " + quizDifficulty.currentText
                          + "\nFormat: " + quizFormat.currentText + "\nStudy topic or source: " + studioPrompt.text
                        : studioPrompt.text
                    aiBackend.studio(apiUrl.text, apiKey.text, modelId.text, studioDialog.requestTask, source)
                }
            }
            Action {
                glyph: 11; text: "Add validated questions"
                visible: studioDialog.generated.length > 0
                onClicked: {
                    const previous = app.librarySnapshot()
                    const result = app.mergeQuestions(studioDialog.generated)
                    if (!app.persistEdit(previous))
                        return
                    studioDialog.generated = []
                    app.notice = result.added + " generated questions added."
                    app.mode = 0
                    studioDialog.close()
                }
            }
            Action { glyph: 23; text: "Close"; enabled: !app.studioBusy; onClicked: studioDialog.close() }
        }
    }

    Panel {
        id: bulkEditor
        width: Math.min(app.width - 36, 560)
        title: "Bulk edit questions"
        property var selected: []
        readonly property var operations: ["topic", "addTags", "removeTags", "difficulty", "section"]
        readonly property var operationLabels: ["Change module", "Add tags", "Remove tags", "Change difficulty", "Change domain"]
        readonly property string operation: operations[bulkOperation.currentIndex] || ""
        readonly property var preview: visible
            ? BulkEdit.preview(app.bank, selected, operation,
                operation === "difficulty" ? bulkDifficulty.currentText : bulkValue.text)
            : null

        function edit(ids) {
            selected = ids
            bulkOperation.currentIndex = 0
            bulkValue.text = ""
            bulkStatus.text = ""
            open()
        }

        function apply() {
            if (!preview?.changes.length)
                return false
            const nextBank = app.bank.map(question => preview.updates.get(question.uid) || question)
            const library = Object.assign(app.librarySnapshot(), { bank: nextBank })
            if (!app.saveDatabase(library, null, { operation, changes: preview.changes })) {
                bulkStatus.text = "Could not save the bulk edit. No changes were applied."
                return false
            }
            const count = preview.changes.length
            app.bank = nextBank
            app.notice = count === 1 ? qsTr("Updated 1 question.") : qsTr("Updated %1 questions.").arg(count)
            close()
            return true
        }

        body: ColumnLayout {
            Copy { Layout.fillWidth: true; text: qsTr("%n selected", "", bulkEditor.selected.length) }
            Select {
                id: bulkOperation
                Layout.fillWidth: true
                Accessible.name: "Bulk edit operation"
                model: bulkEditor.operationLabels
                onActivated: bulkValue.text = ""
            }
            Field {
                id: bulkValue
                Layout.fillWidth: true
                visible: bulkEditor.operation !== "difficulty"
                placeholderText: bulkEditor.operation.endsWith("Tags") ? "Comma-separated tags" : "New value"
                Accessible.name: placeholderText
            }
            Select {
                id: bulkDifficulty
                Layout.fillWidth: true
                visible: bulkEditor.operation === "difficulty"
                model: QuestionImport.difficultyLevels
                Accessible.name: "New difficulty"
            }
            Copy {
                Layout.fillWidth: true
                readonly property int changeCount: bulkEditor.preview?.changes.length || 0
                text: changeCount === 1 ? qsTr("1 question will change") : qsTr("%1 questions will change").arg(changeCount)
            }
            Copy { id: bulkStatus; Layout.fillWidth: true; visible: text.length > 0 }
        }

        footer: ExpressiveActions {
            Action { text: "Cancel"; onClicked: bulkEditor.close() }
            Action {
                text: "Apply changes"
                primary: true
                enabled: (bulkEditor.preview?.changes.length || 0) > 0
                onClicked: bulkEditor.apply()
            }
        }
    }

    Panel {
        id: bulkLog
        title: "Bulk edit log"
        width: Math.min(app.width - 36, 620)
        property var rows: []
        property var cursors: []
        property bool hasOlder: false
        property var changes: []

        function page(cursor) {
            const result = aiBackend.bulkEditLog(cursor)
            hasOlder = result.length > 50
            rows = result.slice(0, 50)
        }

        function openFirst() {
            cursors = [0]
            page(0)
            open()
        }

        body: ColumnLayout {
            Copy { Layout.fillWidth: true; visible: !bulkLog.rows.length; text: "No bulk changes recorded." }
            ListView {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(360, count * 54)
                clip: true
                reuseItems: true
                model: bulkLog.rows
                ScrollBar.vertical: ScrollBar {}
                delegate: ExpressiveButton {
                    required property var modelData
                    width: ListView.view.width
                    text: new Date(modelData.timestamp).toLocaleString(Qt.locale(), Locale.ShortFormat)
                        + " · " + (bulkEditor.operationLabels[bulkEditor.operations.indexOf(modelData.operation)] || modelData.operation)
                        + " · " + (modelData.count === 1 ? qsTr("1 question") : qsTr("%1 questions").arg(modelData.count))
                    onClicked: {
                        bulkLog.changes = aiBackend.bulkEditChanges(modelData.id)
                        bulkLogDetails.open()
                    }
                }
            }
        }

        footer: ExpressiveActions {
            Action {
                text: "Newer"
                enabled: bulkLog.cursors.length > 1
                onClicked: {
                    bulkLog.cursors = bulkLog.cursors.slice(0, -1)
                    bulkLog.page(bulkLog.cursors[bulkLog.cursors.length - 1])
                }
            }
            Action {
                text: "Older"
                enabled: bulkLog.hasOlder
                onClicked: {
                    const cursor = bulkLog.rows[bulkLog.rows.length - 1].id
                    bulkLog.cursors = bulkLog.cursors.concat(cursor)
                    bulkLog.page(cursor)
                }
            }
            Action { text: "Close"; onClicked: bulkLog.close() }
        }
    }

    Panel {
        id: bulkLogDetails
        title: "Changes in this bulk edit"
        width: Math.min(app.width - 36, 650)
        onClosed: bulkLog.changes = []
        body: ListView {
            height: implicitHeight
            implicitHeight: Math.min(380, count * 76)
            clip: true
            reuseItems: true
            model: bulkLog.changes
            ScrollBar.vertical: ScrollBar {}
            delegate: ColumnLayout {
                required property var modelData
                width: ListView.view.width - 12
                Copy { Layout.fillWidth: true; text: modelData.uid + " · " + modelData.field }
                Copy {
                    Layout.fillWidth: true
                    text: JSON.stringify(modelData.before) + " → " + JSON.stringify(modelData.after)
                }
                Item { Layout.preferredHeight: 8 }
            }
        }
        footer: ExpressiveActions { Action { text: "Close"; onClicked: bulkLogDetails.close() } }
    }

    Panel {
        id: questionEditor
        property var original: null
        width: Math.min(app.width - 36, 670)
        title: original ? "Edit question" : "Add question"

        function edit(item) {
            original = item
            questionJson.text = JSON.stringify(item || {
                prompt: "", section: "", type: "choice", choices: ["", ""], correct: [0], explanation: ""
            }, null, 2)
            questionEditorStatus.text = ""
            open()
        }

        body: ColumnLayout {
            spacing: 8
            Copy { Layout.fillWidth: true; text: "Edit one question as JSON. Choice indices start at zero. Optional negativeMark overrides the set deduction." }
            ScrollView {
                Layout.fillWidth: true
                Layout.preferredHeight: 225
                clip: true
                contentWidth: availableWidth
                ExpressiveEditor { id: questionJson; wrapMode: TextEdit.Wrap; textFormat: TextEdit.PlainText; font.family: "monospace" }
            }
            Copy { id: questionEditorStatus; Layout.fillWidth: true }
            RowLayout {
                Layout.fillWidth: true
                Action {
                    visible: !!questionEditor.original
                    glyph: 7; text: "Delete question"
                    onClicked: deleteQuestionDialog.open()
                }
                Item { Layout.fillWidth: true }
                Action { glyph: 23; text: "Cancel"; onClicked: questionEditor.close() }
                Action {
                    glyph: 12; text: "Save question"
                    primary: true
                    onClicked: {
                        const result = QuestionImport.normalize(questionJson.text)
                        if (result.questions.length !== 1) {
                            questionEditorStatus.text = result.error || "Enter exactly one question."
                            return
                        }
                        const item = result.questions[0]
                        item.tags = QuestionImport.reuseTags(item.tags, QuestionImport.existingTagIndex(app.bank))
                        const uid = app.questionId(item)
                        if (app.bank.some(record => record.uid !== questionEditor.original?.uid && app.importIdentity(record) === app.importIdentity(item))) {
                            questionEditorStatus.text = "This question already exists."
                            return
                        }
                        const previous = app.librarySnapshot()
                        if (questionEditor.original) {
                            const originalUid = questionEditor.original.uid
                            const before = questionEditor.original
                            const normalizedBefore = QuestionImport.normalize(JSON.stringify(before)).questions[0]
                            if (JSON.stringify(normalizedBefore) !== JSON.stringify(item)) {
                                const after = Object.assign(item, { uid: originalUid, addedAt: before.addedAt })
                                app.bank = app.bank.map(record => record.uid === originalUid ? after : record)
                                app.invalidateMastery(before, after)
                            }
                        } else {
                            app.bank = app.bank.concat(Object.assign(item, {
                                uid: app.availableQuestionId(uid, id => app.bank.some(record => record.uid === id)), addedAt: Date.now()
                            }))
                        }
                        if (app.persistEdit(previous))
                            questionEditor.close()
                        else
                            questionEditorStatus.text = app.notice
                    }
                }
            }
        }
    }

    Panel {
        id: deleteQuestionDialog
        title: "Delete this question?"
        width: 380
        footer: ConfirmationButtons { dialog: deleteQuestionDialog; label: "Delete question" }
        body: Copy { text: "Remove the question from the bank and saved sets. Its answer history stays available." }
        onAccepted: {
            const previous = app.librarySnapshot()
            const uid = questionEditor.original.uid
            app.bank = app.bank.filter(item => item.uid !== uid)
            app.savedSets = app.savedSets.map(set => Object.assign({}, set, { ids: set.ids.filter(id => id !== uid) }))
            if (app.persistEdit(previous))
                questionEditor.close()
            else
                questionEditorStatus.text = app.notice
        }
    }

    Panel {
        id: importHistoryPanel
        title: "Import history"
        width: Math.min(app.width - 36, 550)

        body: ColumnLayout {
            spacing: 8

            Copy {
                Layout.fillWidth: true
                visible: !app.importHistory.length
                text: "Imported question files will appear here."
            }
            ListView {
                id: importHistoryList
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(310, count * 59)
                clip: true
                spacing: 4
                model: app.importHistory
                ScrollBar.vertical: ScrollBar {}
                delegate: Surface {
                    id: importRecord
                    required property var modelData
                    width: importHistoryList.width - 8
                    height: 55
                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 8
                        Icon { destination: 5; ink: app.accent }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Copy { Layout.fillWidth: true; text: importRecord.modelData.name; color: app.ink; elide: Text.ElideRight; maximumLineCount: 1 }
                            Copy {
                                text: importRecord.modelData.count + " questions · "
                                    + Qt.formatDate(new Date(importRecord.modelData.date), "MMM d, yyyy")
                            }
                        }
                    }
                }
            }
            Action { Layout.alignment: Qt.AlignRight; glyph: 16; text: "Done"; onClicked: importHistoryPanel.close() }
        }
    }

    Panel {
        id: setsTimerPanel
        title: "Practice timer"
        width: Math.min(app.width - 36, 405)
        body: ColumnLayout {
            spacing: 9
            RowLayout {
                Layout.fillWidth: true
                Copy { Layout.fillWidth: true; text: "Countdown minutes" }
                Field {
                    id: setsPracticeMinutesField
                    Layout.preferredWidth: 98
                    inputMethodHints: Qt.ImhDigitsOnly
                    Accessible.name: "Practice countdown in minutes"
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                Action { glyph: 23; text: "Cancel"; onClicked: setsTimerPanel.close() }
                Action {
                    glyph: 6
                    text: "Reset countdown"
                    primary: true
                    enabled: app.parseMinutes(setsPracticeMinutesField.text) > 0
                    onClicked: {
                        preferences.setPracticeMinutes = app.parseMinutes(setsPracticeMinutesField.text)
                        aiBackend.resetSetsPracticeTimer(app.setsPracticeDuration)
                        setsTimerPanel.close()
                    }
                }
            }
        }
    }

    Panel {
        id: setPreview
        property bool adjusting: false
        onOpened: adjusting = false
        title: "Preview set"
        width: Math.min(app.width - 36, 690)

        body: ColumnLayout {
            spacing: 8

            Copy {
                Layout.fillWidth: true
                text: (setWorkspace?.picks.length ?? 0) + " questions · "
                      + (setWorkspace?.untimed ? "Untimed" : (setWorkspace?.minutes ?? 0) + " min")
            }
            ListView {
                id: draftQuestions
                Layout.fillWidth: true
                Layout.preferredHeight: 300
                clip: true
                spacing: 5
                model: setPreview.visible ? setWorkspace?.picks ?? [] : []
                reuseItems: true
                ScrollBar.vertical: ScrollBar {}
                delegate: Surface {
                    id: draftQuestion
                    required property var modelData
                    required property int index
                    width: draftQuestions.width - 8
                    height: draftRow.implicitHeight + 16

                    RowLayout {
                        id: draftRow
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 8

                        Copy { text: String(draftQuestion.index + 1); color: app.accent; font.bold: true }
                        ColumnLayout {
                            Layout.fillWidth: true
                            Copy { Layout.fillWidth: true; text: draftQuestion.modelData.prompt; color: app.ink }
                            Copy {
                                Layout.fillWidth: true
                                text: [draftQuestion.modelData.exam, draftQuestion.modelData.section, draftQuestion.modelData.difficulty]
                                      .filter(Boolean).join(" · ")
                            }
                        }
                        Action { visible: setPreview.adjusting; glyph: 7; text: "Exclude"; onClicked: setWorkspace.exclude(draftQuestion.modelData.uid) }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Action { glyph: 13; text: setPreview.adjusting ? "Stop adjusting" : "Adjust selection"; onClicked: setPreview.adjusting = !setPreview.adjusting }
                Action { visible: setPreview.adjusting; glyph: 6; text: "Clear exclusions"; enabled: Object.keys(setWorkspace?.excluded ?? {}).length > 0; onClicked: setWorkspace.clearExclusions() }
                Item { Layout.fillWidth: true }
                Action { glyph: 16; text: "Done"; primary: true; onClicked: setPreview.close() }
            }
        }
    }

    Panel {
        id: bankMetadataReview
        title: "Review AI suggestions"
        width: Math.min(app.width - 36, 540)
        property var before: null
        property var suggestion: null
        property string suggestionStatus: ""
        property var fields: []

        body: ColumnLayout {
            spacing: 8
            Repeater {
                model: bankMetadataReview.fields
                Copy {
                    required property string modelData
                    Layout.fillWidth: true
                    text: modelData.charAt(0).toUpperCase() + modelData.slice(1) + " · "
                          + (modelData === "answer" ? Practice.answerText(bankMetadataReview.suggestion, bankMetadataReview.suggestion.correct)
                            : bankMetadataReview.suggestion[modelData])
                }
            }
            RowLayout {
                Layout.alignment: Qt.AlignRight
                Action { text: "Discard"; glyph: 23; onClicked: bankMetadataReview.close() }
                Action {
                    text: "Apply suggestions"
                    glyph: 16
                    primary: true
                    onClicked: {
                        const applied = app.applyBackgroundResult(bankMetadataReview.before, {question: bankMetadataReview.suggestion, status: bankMetadataReview.suggestionStatus})
                        if (applied) {
                            app.notice = "Suggestions applied."
                            bankMetadataReview.close()
                        }
                    }
                }
            }
        }
    }

    Panel {
        id: tagBatchDialog
        title: "Fill missing fields by exam"
        width: Math.min(app.width - 36, 480)

        body: ColumnLayout {
            spacing: 10
            Copy {
                Layout.fillWidth: true
                text: (tagBatchDialog.visible ? importDialog.bankFillCandidates(tagExam.currentIndex > 0 ? tagExam.currentText : "").length : 0)
                    + " questions have missing fields. Missing or malformed answer keys go first."
            }
            Select {
                id: tagExam
                Layout.fillWidth: true
                model: ["All exams"].concat(app.bankExams)
                Accessible.name: "Choose exam for metadata updates"
            }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                Action { glyph: 23; text: "Cancel"; onClicked: tagBatchDialog.close() }
                Action {
                    glyph: 8
                    text: "Fill missing fields in background"
                    primary: true
                    onClicked: {
                        const exam = tagExam.currentIndex > 0 ? tagExam.currentText : ""
                        tagBatchDialog.close()
                        importDialog.startMetadataBatch(exam)
                    }
                }
            }
        }
    }

    component SetOptionGroup: ExpressiveSurface {
        id: group
        required property string label
        property alias expanded: heading.checked
        default property alias fields: contents.data
        Layout.fillWidth: true
        implicitHeight: rows.implicitHeight + 16
        role: "nested"
        followOpacity: false
        radius: Theme.dashboardInnerRadius

        ColumnLayout {
            id: rows
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 8
            spacing: 8
            ExpressiveButton {
                id: heading
                Layout.fillWidth: true
                leftAligned: true
                checkable: true
                text: group.label
                Accessible.description: checked ? "Expanded" : "Collapsed"
                symbol: checked ? 16 : 57
            }
            ColumnLayout {
                id: contents
                visible: heading.checked
                Layout.fillWidth: true
                Layout.margins: 6
                spacing: 8
            }
        }
    }

    Panel {
        id: setEditor
        property string setId: ""
        property var sectionNames: []
        property var originalLimits: {}
        width: Math.min(app.width - 36, 780)
        height: Math.min(implicitHeight, app.height * 0.88)
        title: "Edit set and marking"

        function edit(index) {
            const set = app.savedSets[index]
            if (!set)
                return
            const rules = set.marking || app.defaultMarking
            setId = set.setId
            editSetName.text = set.name
            editSetMinutes.text = String(set.minutes)
            pointsCorrect.text = String(rules.correct)
            pointsWrong.text = String(rules.wrong)
            pointsBlank.text = String(rules.blank)
            originalLimits = set.sectionLimits || {}
            sectionNames = Array.from(new Set(app.questionsForIds(set.ids).map(question => question.section || "")
                .concat(Object.keys(originalLimits)))).sort(Practice.compareClassification)
            generalSetOptions.expanded = true
            markingSetOptions.expanded = false
            timingSetOptions.expanded = false
            sectionLimitsError.text = ""
            open()
        }

        function saveOptions() {
            const set = app.savedSets.find(item => item.setId === setId)
            if (!set)
                return
            const limits = Object.create(null)
            for (let index = 0; index < sectionLimitFields.count; ++index) {
                const row = sectionLimitFields.itemAt(index)
                if (!row.input.text.trim())
                    continue
                const minutes = Number(row.input.text)
                if (!row.input.acceptableInput || minutes <= 0) {
                    sectionLimitsError.text = "Enter domain limits greater than zero, up to 1440 minutes."
                    timingSetOptions.expanded = true
                    row.input.forceActiveFocus()
                    Qt.callLater(() => {
                        const scroll = setEditor.contentItem.contentItem
                        const top = row.input.mapToItem(scroll.contentItem, 0, 0).y
                        scroll.contentY = Math.max(0, Math.min(top - 10, scroll.contentHeight - scroll.height))
                    })
                    return
                }
                limits[row.modelData] = minutes
            }
            const updated = Object.assign({}, set, {
                name: editSetName.text.trim(), minutes: editSetMinutes.minutes,
                sectionLimits: Object.keys(limits).length ? limits : undefined,
                marking: { correct: Number(pointsCorrect.text), wrong: Number(pointsWrong.text), blank: Number(pointsBlank.text) }
            })
            if (app.saveSetDraft(updated))
                close()
        }

        onOpened: {
            contentItem.contentItem.contentY = 0
            editSetName.forceActiveFocus(Qt.PopupFocusReason)
        }

        body: ColumnLayout {
            spacing: 10
            SetOptionGroup {
                id: generalSetOptions
                label: "General settings"
                Field { id: editSetName; Layout.fillWidth: true; placeholderText: "Set name"; Accessible.name: "Set name" }
            }
            SetOptionGroup {
                id: markingSetOptions
                label: "Marking rules"
                GridLayout {
                    Layout.fillWidth: true
                    columns: width > 410 ? 3 : 1
                    columnSpacing: 12
                    rowSpacing: 8
                    ColumnLayout {
                        Layout.fillWidth: true
                        Copy { Layout.fillWidth: true; text: "Correct answer" }
                        Field { id: pointsCorrect; Layout.fillWidth: true; Accessible.name: "Points for a correct answer"; validator: DoubleValidator { bottom: 0; top: 1000; locale: "C" } }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        Copy { Layout.fillWidth: true; text: "Incorrect deduction" }
                        Field { id: pointsWrong; Layout.fillWidth: true; Accessible.name: "Points deducted for an incorrect answer"; validator: DoubleValidator { bottom: 0; top: 1000; locale: "C" } }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        Copy { Layout.fillWidth: true; text: "Unanswered" }
                        Field { id: pointsBlank; Layout.fillWidth: true; Accessible.name: "Points for an unanswered question"; validator: DoubleValidator { bottom: -1000; top: 1000; locale: "C" } }
                    }
                }
            }
            SetOptionGroup {
                id: timingSetOptions
                label: "Time limits"
                RowLayout {
                    Layout.fillWidth: true
                    Copy { Layout.fillWidth: true; text: "Total time limit (minutes)" }
                    Field {
                        id: editSetMinutes
                        Layout.preferredWidth: 112
                        inputMethodHints: Qt.ImhDigitsOnly
                        readonly property double minutes: clocks.minutesValue(text)
                        Accessible.name: "Total time limit in minutes"
                    }
                }
                Copy { Layout.fillWidth: true; visible: setEditor.sectionNames.length > 0; text: "Optional domain limits (minutes)" }
                Repeater {
                    id: sectionLimitFields
                    model: setEditor.sectionNames
                    RowLayout {
                        required property string modelData
                        property alias input: sectionLimitInput
                        Layout.fillWidth: true
                        Copy { Layout.fillWidth: true; text: modelData || "Unassigned domain"; wrapMode: Text.Wrap }
                        Field {
                            id: sectionLimitInput
                            text: Object.prototype.hasOwnProperty.call(setEditor.originalLimits, modelData)
                                ? String(setEditor.originalLimits[modelData]) : ""
                            Layout.preferredWidth: 112
                            placeholderText: "No limit"
                            Accessible.name: (modelData || "Unassigned domain") + " time limit in minutes"
                            validator: DoubleValidator { bottom: 0; top: 1440; decimals: 3; locale: "C"; notation: DoubleValidator.StandardNotation }
                        }
                    }
                }
                Copy { id: sectionLimitsError; Layout.fillWidth: true; visible: !!text; color: app.danger; wrapMode: Text.Wrap }
            }
        }

        footer: ExpressiveActions {
            Action { id: removeSetButton; glyph: 7; text: "Remove set"; onClicked: deleteSetDialog.open() }
            Action { text: "Cancel"; onClicked: setEditor.close() }
            Action {
                text: "Save"
                primary: true
                enabled: !!editSetName.text.trim() && editSetMinutes.minutes > 0 && pointsCorrect.acceptableInput
                         && pointsWrong.acceptableInput && pointsBlank.acceptableInput
                onClicked: setEditor.saveOptions()
            }
        }
    }

    Panel {
        id: deleteSetDialog
        title: "Remove this saved set?"
        width: Math.min(app.width - 36, 410)
        z: setEditor.z + 1
        footer: ConfirmationButtons { dialog: deleteSetDialog; label: "Remove set" }
        body: Copy { text: "Its questions stay in your question bank." }
        onClosed: Qt.callLater(() => {
            if (setEditor.visible && !deleteSetDialog.visible)
                removeSetButton.forceActiveFocus(Qt.PopupFocusReason)
        })
        onAccepted: {
            const previous = app.savedSets
            app.savedSets = previous.filter(item => item.setId !== setEditor.setId)
            if (app.persistEdit({savedSets: previous}))
                setEditor.close()
        }
    }

    Panel {
        id: mistakeReport
        title: "Wrong answers across all tests"
        width: Math.min(app.width - 36, 640)

        body: ColumnLayout {
            spacing: 8
            RowLayout {
                Layout.fillWidth: true
                Select {
                    id: mistakeSection
                    Layout.fillWidth: true
                    model: ["All domains"].concat(Array.from(new Set(app.allWrong.map(item => item.section))))
                }
                Select { id: mistakeSort; model: ["Most missed", "Most time spent"] }
            }
            Copy {
                Layout.fillWidth: true
                visible: app.unavailableWrongCount > 0
                text: app.unavailableWrongCount + " older question records are missing their question text."
            }
            ListView {
                id: mistakeList
                Layout.fillWidth: true
                Layout.preferredHeight: 290
                clip: true
                spacing: 8
                model: app.allWrong.filter(item => mistakeSection.currentIndex < 1 || item.section === mistakeSection.currentText)
                    .sort((a, b) => mistakeSort.currentIndex === 0 ? b.misses - a.misses : (b.seconds || 0) - (a.seconds || 0))
                ScrollBar.vertical: ScrollBar {}
                delegate: Surface {
                    id: mistake
                    required property var modelData
                    readonly property var liveQuestion: app.bank.find(item => app.answerId(item) === app.answerId(modelData))
                    width: mistakeList.width - 8
                    height: mistakeBody.implicitHeight + 20

                    ColumnLayout {
                        id: mistakeBody
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 10
                        Copy {
                            Layout.fillWidth: true
                            text: mistake.modelData.section + " · Missed " + mistake.modelData.misses
                                  + " · " + mistake.modelData.seconds + "s total"
                        }
                        Copy { Layout.fillWidth: true; text: mistake.modelData.prompt; color: app.ink; font.bold: true }
                        Copy {
                            Layout.fillWidth: true
                            text: "Last wrong answer: " + (mistake.modelData.selected
                                ? Practice.answerText(mistake.modelData, mistake.modelData.selected) : "Unavailable")
                        }
                        Copy { Layout.fillWidth: true; text: "Correct: " + Practice.answerText(mistake.modelData, mistake.modelData.correct) }
                        Action { text: "View wrong attempts"; onClicked: mistakeAttempts.showFor(mistake.modelData) }
                        Action {
                            glyph: 13; text: "Notes and flashcard"; visible: !!mistake.liveQuestion
                            onClicked: noteEditor.edit(mistake.liveQuestion)
                        }
                    }
                }
            }
        }

        footer: ExpressiveActions {
            Action {
                glyph: 9; text: "Export all as JSON"; enabled: !app.analyticsWriting
                onClicked: exportDialog.openFor(true)
            }
            Action { glyph: 23; text: "Close"; onClicked: mistakeReport.close() }
        }
    }

    Panel {
        id: mistakeAttempts
        property var item: null
        title: "Wrong attempts"
        width: Math.min(app.width - 36, 620)

        function showFor(question) {
            item = question
            open()
        }

        body: ColumnLayout {
            Copy { Layout.fillWidth: true; text: mistakeAttempts.item?.prompt || ""; font.bold: true }
            ListView {
                id: mistakeAttemptsList
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(350, app.height * 0.45)
                clip: true
                spacing: 10
                model: mistakeAttempts.item ? app.historyAttemptsWithFlags(mistakeAttempts.item, mistakeAttempts.item.wrongAttempts || []).reverse() : []
                ScrollBar.vertical: ScrollBar {}
                delegate: ColumnLayout {
                    required property var modelData
                    width: mistakeAttemptsList.width - 8
                    Copy {
                        Layout.fillWidth: true
                        font.bold: true
                        text: (modelData.title || "Earlier test")
                            + (modelData.date ? " · " + Qt.formatDateTime(new Date(modelData.date), "MMM d, yyyy HH:mm") : "")
                            + (modelData.flagged === true ? " · Flagged" : "")
                    }
                    Copy {
                        Layout.fillWidth: true
                        text: "Your answer: " + (modelData.selection?.length === 0
                            ? "No answer given" : modelData.selectedAnswerText ?? "Unavailable")
                    }
                    Copy {
                        Layout.fillWidth: true
                        visible: !!modelData.correctAnswerText
                        text: "Correct answer: " + (modelData.correctAnswerText || "")
                    }
                    Copy {
                        Layout.fillWidth: true
                        visible: modelData.seconds > 0
                        text: modelData.seconds + "s on this question"
                    }
                }
            }
            Action { Layout.alignment: Qt.AlignRight; text: "Close"; onClicked: mistakeAttempts.close() }
        }
    }

    function flashcardBack(question) {
        return [question.type === "descriptive" ? question.rubric : Practice.answerText(question, question.correct),
                question.explanation].filter(Boolean).join("\n\n")
    }

    function displayedFlashcard(card) {
        const question = !card.custom && bank.find(item => item.uid === card.uid)
        return question ? Object.assign({}, card, {front: question.prompt, back: flashcardBack(question)}) : card
    }

    Panel {
        id: noteEditor
        property var item: null
        width: Math.min(app.width - 36, 540)
        title: "Notes and flashcard"

        function edit(question) {
            item = question
            const record = app.annotations[question.uid] || {}
            noteText.text = record.note || ""
            bookmarkQuestion.checked = !!record.bookmarked
            open()
        }

        body: ColumnLayout {
            spacing: 8
            Toggle { id: bookmarkQuestion; text: "Bookmark question" }
            ScrollView {
                Layout.fillWidth: true
                Layout.preferredHeight: 125
                clip: true
                contentWidth: availableWidth
                ExpressiveEditor { id: noteText; placeholderText: "Personal note"; wrapMode: TextEdit.Wrap; textFormat: TextEdit.PlainText }
            }
        }

        footer: ExpressiveActions {
            Action {
                glyph: 11; text: "Create flashcard"
                enabled: !!noteEditor.item && !app.flashcards.some(card => card.uid === noteEditor.item.uid)
                         && (!!noteEditor.item.explanation || Practice.keyed(noteEditor.item))
                onClicked: {
                    const item = noteEditor.item
                    const back = app.flashcardBack(item)
                    const previous = app.flashcards
                    app.flashcards = previous.concat({ uid: item.uid, front: item.prompt, back, due: Date.now(), interval: 0 })
                    app.persistEdit({flashcards: previous})
                }
            }
            Action {
                text: "Edit flashcard"
                visible: !!noteEditor.item && app.flashcards.some(card => card.uid === noteEditor.item.uid)
                onClicked: flashcardEditor.openFor(noteEditor.item.uid)
            }
            Action {
                glyph: 12; text: "Save note"
                primary: true
                onClicked: {
                    const previous = app.annotations
                    const notes = Object.assign({}, previous)
                    notes[noteEditor.item.uid] = Object.assign({}, notes[noteEditor.item.uid], { note: noteText.text, bookmarked: bookmarkQuestion.checked })
                    app.annotations = notes
                    if (app.persistEdit({annotations: previous}))
                        noteEditor.close()
                }
            }
        }
    }

    Panel {
        id: flashcardReview
        property var scheduled: null
        property var card: null
        property bool revealed: false
        readonly property var displayedCard: card?.front !== undefined ? app.displayedFlashcard(card)
            : card ? { front: card.prompt, back: app.flashcardBack(card) } : null
        width: Math.min(app.width - 36, 620)
        title: "Spaced review"

        function showNext() {
            const item = aiBackend.dueStudyReview(Date.now() + 1)
            const key = item.key || ""
            scheduled = key ? item : null
            card = key.startsWith("card:") ? app.flashcards.find(entry => entry.uid === key.slice(5))
                 : key.startsWith("question:") ? app.bank.find(entry => entry.uid === key.slice(9)) : null
            revealed = false
            app.refreshDueStudy()
            if (!visible)
                open()
        }

        function rate(rating) {
            if (!card || !revealed || !scheduled)
                return
            const next = SpacedReview.schedule(scheduled, rating, Date.now())
            if (aiBackend.rateStudyReview(scheduled, next))
                showNext()
            else
                app.notice = "Could not save the review rating."
        }

        body: ColumnLayout {
            spacing: 8
            ScrollView {
                id: cardScroll
                Layout.fillWidth: true
                Layout.preferredHeight: 165
                contentWidth: availableWidth
                clip: true
                MotionCue { id: cardMotion; permitted: flashcardReview.visible }
                Connections {
                    target: flashcardReview
                    function onRevealedChanged() { if (flashcardReview.revealed) cardMotion.play(1, Motion.travel * 3) }
                    function onCardChanged() { cardMotion.reset() }
                }
                Copy {
                    opacity: cardMotion.opacity
                    transform: Rotation { origin.x: cardScroll.width / 2; axis.y: 1; angle: cardMotion.offset }
                    width: cardScroll.availableWidth
                    text: !flashcardReview.card ? "No reviews are due right now."
                          : flashcardReview.displayedCard.front + (flashcardReview.revealed ? "\n\n" + flashcardReview.displayedCard.back : "")
                }
            }
        }

        footer: ExpressiveActions {
            Action { glyph: 0; text: "Show answer"; visible: !!flashcardReview.card && !flashcardReview.revealed; onClicked: flashcardReview.revealed = true }
            Repeater {
                model: flashcardReview.card && flashcardReview.revealed ? ["Again", "Hard", "Good", "Easy"] : []
                Action {
                    required property string modelData
                    text: modelData
                    primary: modelData === "Good"
                    onClicked: flashcardReview.rate(modelData)
                }
            }
            Action {
                text: "Manage cards"
                enabled: app.flashcards.length > 0
                onClicked: {
                    flashcardReview.close()
                    flashcardEditor.openFor(flashcardReview.card?.uid)
                }
            }
            Action { glyph: 23; text: "Close"; onClicked: flashcardReview.close() }
        }
    }

    Panel {
        id: flashcardEditor
        title: "Manage flashcards"
        width: Math.min(app.width - 36, 560)
        property string selectedUid: ""
        readonly property var selected: app.flashcards.find(card => card.uid === selectedUid)

        function openFor(uid) {
            const index = app.flashcards.findIndex(card => card.uid === uid)
            cardPick.currentIndex = Math.max(0, index)
            loadCard(app.flashcards[cardPick.currentIndex]?.uid || "")
            open()
        }

        function loadCard(uid) {
            selectedUid = uid
            const card = selected ? app.displayedFlashcard(selected) : null
            cardFront.text = card?.front || ""
            cardBack.text = card?.back || ""
        }

        function saveCard(custom) {
            if (!selected)
                return
            const question = custom ? null : app.bank.find(item => item.uid === selectedUid)
            if (!custom && !question)
                return
            const previous = app.flashcards
            const front = custom ? cardFront.text.trim() : question.prompt
            const back = custom ? cardBack.text.trim() : app.flashcardBack(question)
            app.flashcards = previous.map(card => card.uid === selectedUid
                ? Object.assign({}, card, {front, back, custom}) : card)
            if (app.persistEdit({flashcards: previous}))
                loadCard(selectedUid)
        }

        function removeCard() {
            const previous = app.flashcards
            app.flashcards = previous.filter(card => card.uid !== selectedUid)
            if (app.persistEdit({flashcards: previous})) {
                if (app.flashcards.length)
                    openFor("")
                else
                    close()
            }
        }

        body: ColumnLayout {
            spacing: 8
            Select {
                id: cardPick
                Layout.fillWidth: true
                model: app.flashcards.map(card => app.displayedFlashcard(card))
                textRole: "front"
                valueRole: "uid"
                Accessible.name: "Flashcard"
                onActivated: flashcardEditor.loadCard(currentValue)
            }
            Field {
                id: cardFront
                Layout.fillWidth: true
                placeholderText: "Prompt"
                Accessible.name: "Flashcard prompt"
            }
            ScrollView {
                Layout.fillWidth: true
                Layout.preferredHeight: 125
                contentWidth: availableWidth
                clip: true
                ExpressiveEditor {
                    id: cardBack
                    placeholderText: "Answer"
                    Accessible.name: "Flashcard answer"
                    wrapMode: TextEdit.Wrap
                }
            }
            Flow {
                Layout.fillWidth: true
                spacing: 5
                Action {
                    text: "Remove"
                    destructive: true
                    enabled: !!flashcardEditor.selected
                    onClicked: removeFlashcard.open()
                }
                Action {
                    text: "Use question text"
                    enabled: app.bank.some(item => item.uid === flashcardEditor.selectedUid)
                    onClicked: flashcardEditor.saveCard(false)
                }
                Action {
                    text: "Save edits"
                    enabled: !!cardFront.text.trim() && !!cardBack.text.trim()
                    onClicked: flashcardEditor.saveCard(true)
                }
                Action { text: "Done"; onClicked: flashcardEditor.close() }
            }
        }
    }

    Panel {
        id: removeFlashcard
        title: "Remove this flashcard?"
        width: Math.min(app.width - 36, 420)
        body: Copy { text: "This removes the card and its review schedule." }
        footer: ConfirmationButtons { dialog: removeFlashcard; label: "Remove card" }
        onAccepted: flashcardEditor.removeCard()
    }

    NativeDialogs.FileDialog {
        id: backgroundPicker
        title: "Choose background image"
        nameFilters: ["Images (*.png *.jpg *.jpeg *.webp)"]
        onAccepted: {
            appearanceDialog.imageStatus = themeSettings.chooseImage(selectedFile)
            appearanceDialog.pickingImage = false
        }
        onRejected: appearanceDialog.pickingImage = false
    }

    Panel {
        id: appearanceDialog
        title: "Appearance"
        width: Math.min(app.width - 24, 510)
        height: Math.min(app.height - 2 * Theme.overlayGap, 675)
        property string imageStatus: ""
        property bool pickingImage: false
        closePolicy: pickingImage ? Popup.NoAutoClose : Popup.CloseOnEscape
        property int settingsSection: 0
        onSettingsSectionChanged: settingsScroll.contentY = 0
        readonly property bool hasImage: !!themeSettings.image.toString()
        readonly property bool lowOpacity: hasImage && (Theme.settings.cards < 0.6 || Theme.settings.popups < 0.6)
        readonly property bool lowContrast: {
            const fill = Theme.luminance(Theme.materialFill)
            const text = Theme.luminance(Theme.materialText)
            const backdrop = hasImage ? themeSettings.imageLuminance * Math.pow(1 - Theme.settings.dim, 2.2)
                                      : app.dark ? 0.03 : 0.85
            return [Theme.settings.cards, Theme.settings.nav, Theme.settings.buttons, Theme.settings.popups, Theme.settings.dialogs]
                .some(opacity => {
                    const surface = opacity * fill + (1 - opacity) * backdrop
                    return (Math.max(surface, text) + 0.05) / (Math.min(surface, text) + 0.05) < 4.5
                })
        }

        contentItem: ColumnLayout {
            spacing: 8
            ExpressiveSegments {
                Layout.fillWidth: true
                options: [{label: "Background"}, {label: "Opacity"}, {label: "General"}]
                currentIndex: appearanceDialog.settingsSection
                onActivated: index => appearanceDialog.settingsSection = index
            }
            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                id: settingsScroll
                contentWidth: width
                contentHeight: settingsFields.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                ColumnLayout {
                    id: settingsFields
                    width: Math.max(0, settingsScroll.width - 12)
                    spacing: 9
                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: appearanceDialog.settingsSection === 0
                        SectionTitle { text: "Background" }
                        Copy {
                            Layout.fillWidth: true
                            visible: !appearanceDialog.hasImage
                            text: "The built-in pixel scene is active. Choose an image to adjust its fit, blur, and dim."
                        }
                        Action {
                            glyph: 5
                            text: "Choose background image"
                            onClicked: {
                                appearanceDialog.pickingImage = true
                                backgroundPicker.open()
                            }
                        }
                        Flow {
                            Layout.fillWidth: true
                            spacing: 6
                            Action { text: "Use default pixel scene"; enabled: appearanceDialog.hasImage; onClicked: themeSettings.removeImage() }
                            Action { glyph: 7; text: "Remove image"; enabled: appearanceDialog.hasImage; onClicked: themeSettings.removeImage() }
                        }
                        Copy { visible: !!appearanceDialog.imageStatus; Layout.fillWidth: true; text: appearanceDialog.imageStatus }
                        Select {
                            Layout.fillWidth: true
                            model: ["Cover", "Contain", "Tile", "Center"]
                            currentIndex: Math.max(0, model.indexOf(Theme.settings.fit[0].toUpperCase() + Theme.settings.fit.slice(1)))
                            Accessible.name: "Background image fit"
                            enabled: appearanceDialog.hasImage
                            onActivated: themeSettings.setValue("fit", currentText.toLowerCase())
                        }
                        AppearanceSlider { label: "Background blur"; setting: "blur"; maximum: 40; factor: 1; suffix: " px"; enabled: appearanceDialog.hasImage }
                        AppearanceSlider { label: "Background dim"; setting: "dim"; maximum: 80; enabled: appearanceDialog.hasImage }
                        Toggle {
                            text: "Keep bottom foliage"
                            checked: Theme.settings.foliage
                            enabled: appearanceDialog.hasImage
                            onToggled: themeSettings.setValue("foliage", checked)
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: appearanceDialog.settingsSection === 1
                        SectionTitle { text: "Surface opacity" }
                        AppearanceSlider { label: "Cards and panels"; setting: "cards"; minimum: 40 }
                        AppearanceSlider { label: "Navigation island"; setting: "nav" }
                        AppearanceSlider { label: "Header pills and buttons"; setting: "buttons" }
                        AppearanceSlider { label: "Popups and menus"; setting: "popups"; minimum: 40 }
                        AppearanceSlider { label: "Dialogs and tooltips"; setting: "dialogs" }
                        AppearanceSlider { label: "Borders"; setting: "borders" }
                        Copy {
                            Layout.fillWidth: true
                            visible: appearanceDialog.lowOpacity
                            text: "Low card or popup opacity over a custom image. Raise the background dim if text is hard to read."
                        }
                        Copy {
                            Layout.fillWidth: true
                            visible: appearanceDialog.lowContrast
                            text: "Estimated body text contrast can fall below 4.5:1. Increase surface opacity or adjust the background dim."
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: appearanceDialog.settingsSection === 2
                        RowLayout {
                            Layout.fillWidth: true
                            Copy { Layout.fillWidth: true; text: "Mode" }
                            Action { glyph: 18; text: "Light"; primary: !app.dark; onClicked: app.dark = false }
                            Action { glyph: 19; text: "Dark"; primary: app.dark; onClicked: app.dark = true }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            Copy { text: "Animation intensity" }
                            ExpressiveSegments {
                                Layout.fillWidth: true
                                options: [{label: "Off"}, {label: "Reduced"}, {label: "Balanced"}, {label: "Expressive"}]
                                currentIndex: Motion.preference
                                onActivated: index => preferences.motionIntensity = index
                            }
                            Copy {
                                Layout.fillWidth: true
                                visible: Motion.systemReduced && Motion.preference > 1
                                text: "Your system preference limits animations to Reduced."
                            }
                        }
                        Toggle { text: "Skip mastered questions everywhere"; checked: aiBackend.skipMastered; onToggled: aiBackend.skipMastered = checked }
                        Toggle { text: "Skip previously wrong questions"; checked: preferences.skipPreviouslyWrong; onToggled: preferences.skipPreviouslyWrong = checked }
                        RowLayout {
                            Layout.fillWidth: true
                            Copy { Layout.fillWidth: true; text: "Accent color" }
                            Field {
                                id: accentField
                                Layout.preferredWidth: 110
                                text: Theme.settings.accent
                                Accessible.name: "Accent color hex code"
                                validator: RegularExpressionValidator { regularExpression: /#[0-9a-fA-F]{6}/ }
                                onEditingFinished: {
                                    if (acceptableInput)
                                        themeSettings.setValue("accent", text)
                                    else
                                        text = Theme.settings.accent
                                }
                            }
                        }
                    }
                }
            }
        }

        footer: ExpressiveActions {
            Action {
                glyph: 6; text: "Reset appearance"
                onClicked: {
                    themeSettings.reset()
                    app.dark = true
                    preferences.reduceMotion = false
                    preferences.motionIntensity = -1
                    accentField.text = Theme.settings.accent
                    appearanceDialog.imageStatus = ""
                }
            }
            Action { glyph: 16; text: "Done"; primary: true; onClicked: appearanceDialog.close() }
        }
    }

    component AppearanceSlider: ColumnLayout {
        id: settingRow
        required property string label
        required property string setting
        property int minimum: 0
        property int maximum: 100
        property int factor: 100
        property string suffix: "%"
        Layout.fillWidth: true
        spacing: 1
        RowLayout {
            Layout.fillWidth: true
            Copy { Layout.fillWidth: true; text: settingRow.label }
            Copy { text: Math.round(slider.value) + settingRow.suffix }
        }
        ExpressiveSlider {
            id: slider
            Layout.fillWidth: true
            from: settingRow.minimum
            to: settingRow.maximum
            stepSize: 1
            value: Theme.settings[settingRow.setting] * settingRow.factor
            Accessible.name: settingRow.label
            onMoved: themeSettings.setValue(settingRow.setting, value / settingRow.factor)
        }
    }

    Panel {
        id: importFields
        title: "Fill missing fields"
        width: Math.min(app.width - 36, 650)
        closePolicy: app.enrichmentBusy ? Popup.NoAutoClose : (Popup.CloseOnEscape | Popup.CloseOnPressOutside)
        property int index: 0
        readonly property var item: app.imported?.questions[index] || null
        readonly property var missing: item ? QuestionImport.missingFields(item) : []

        function start() {
            const corrected = app.imported.questions.findIndex((question, row) => app.imported.answerAudit?.[row]?.corrected)
            const first = app.imported.questions.findIndex(question => QuestionImport.missingFields(question).length)
            move(corrected >= 0 ? corrected : Math.max(0, first))
            open()
        }

        function move(row) {
            index = row
            draftChoices.text = JSON.stringify(item?.choices || [])
            draftAnswer.text = item?.correct.length ? Practice.answerText(item, item.correct) : ""
            draftExam.text = item?.exam || ""
            draftTopic.text = item?.topic || ""
            draftTags.text = (item?.tags || []).join(", ")
            draftExplanation.text = item?.explanation || ""
            draftSection.text = item && !missing.includes("section") ? item.section : ""
            draftDifficulty.text = item && !missing.includes("difficulty") ? item.difficulty : ""
            const check = app.imported?.answerAudit?.[row]
            fieldsStatus.text = check?.corrected ? "AI changed the original answer: " + check.original
                              : check?.status === "confirmed" ? "AI agreed with the existing key."
                              : check?.status === "unverified" ? "AI could not verify this key."
                              : check?.status === "filled" ? "AI supplied the missing key."
                              : "Suggest with AI sends this question to the configured model."
        }

        function restoreOriginalKey() {
            const audit = Object.assign({}, app.imported.answerAudit)
            const original = audit[index]
            const questions = app.imported.questions.slice()
            questions[index] = Object.assign({}, item, { correct: original.originalKey, explanation: original.originalExplanation })
            audit[index] = { status: "restored" }
            app.imported = Object.assign({}, app.imported, { questions, answerAudit: audit })
            move(index)
            fieldsStatus.text = "Original answer restored in the preview."
            importStatus.text = "Preview updated. Review questions before adding them."
        }

        function save() {
            let choices
            if (missing.includes("choices")) {
                try { choices = JSON.parse(draftChoices.text) } catch (error) {
                    fieldsStatus.text = "Enter choices as a JSON array."
                    return
                }
                if (!Array.isArray(choices)) {
                    fieldsStatus.text = "Enter choices as a JSON array."
                    return
                }
            }
            const result = QuestionImport.fillMissing(item, { choices, answer: draftAnswer.text,
                exam: draftExam.text, topic: draftTopic.text, tags: draftTags.text, explanation: draftExplanation.text,
                section: draftSection.text, difficulty: draftDifficulty.text })
            if (result.error) {
                fieldsStatus.text = result.error
                return
            }
            const questions = app.imported.questions.slice()
            questions[index] = result.question
            app.imported = Object.assign({}, app.imported, { questions,
                unkeyed: questions.filter(question => QuestionImport.missingFields(question).includes("answer")).length })
            importStatus.text = questions.length + " ready · " + app.imported.unkeyed + " without answer keys"
            fieldsStatus.text = "Changes saved to the import preview."
        }

        function applyMetadataToAll() {
            const draft = { exam: draftExam.text, topic: draftTopic.text, tags: draftTags.text,
                            section: draftSection.text, difficulty: draftDifficulty.text }
            const questions = app.imported.questions.map(question => QuestionImport.fillMissing(question, draft).question)
            app.imported = Object.assign({}, app.imported, { questions })
            fieldsStatus.text = "Filled blank metadata across this import preview."
        }

        function receive(response, error) {
            if (error) {
                fieldsStatus.text = error
                return
            }
            try {
                const draft = QuestionImport.suggestionDraft(QuestionImport.parseSuggestion(response), item, QuestionImport.existingTagIndex(app.bank))
                if (missing.includes("choices") && Array.isArray(draft.choices))
                    draftChoices.text = JSON.stringify(draft.choices)
                if (missing.includes("answer") && !draftAnswer.text.trim())
                    draftAnswer.text = draft.answer
                if (missing.includes("exam") && !draftExam.text.trim())
                    draftExam.text = draft.exam
                if (missing.includes("topic") && !draftTopic.text.trim())
                    draftTopic.text = draft.topic
                if (missing.includes("tags") && !draftTags.text.trim())
                    draftTags.text = draft.tags.join(", ")
                if (missing.includes("explanation") && !draftExplanation.text.trim())
                    draftExplanation.text = draft.explanation
                if (missing.includes("section") && !draftSection.text.trim())
                    draftSection.text = draft.section
                if (missing.includes("difficulty") && !draftDifficulty.text.trim())
                    draftDifficulty.text = draft.difficulty
                fieldsStatus.text = "Review the suggested fields, then apply your changes."
            } catch (parseError) {
                fieldsStatus.text = "The model did not return a valid field suggestion."
            }
        }

        body: ColumnLayout {
            spacing: 8
            RowLayout {
                Layout.fillWidth: true
                Copy { Layout.fillWidth: true; text: "Question " + (importFields.index + 1) + " of " + (app.imported?.questions.length || 0) }
                Action { glyph: 21; text: "Previous"; enabled: !app.enrichmentBusy && importFields.index > 0; onClicked: importFields.move(importFields.index - 1) }
                Action { glyph: 22; text: "Next"; enabled: !app.enrichmentBusy && importFields.index + 1 < (app.imported?.questions.length || 0); onClicked: importFields.move(importFields.index + 1) }
                Action {
                    text: "Next missing"
                    enabled: !app.enrichmentBusy
                    onClicked: {
                        const list = app.imported.questions
                        const next = list.findIndex((question, row) => row > importFields.index && QuestionImport.missingFields(question).length)
                        const first = next >= 0 ? next : list.findIndex(question => QuestionImport.missingFields(question).length)
                        if (first >= 0)
                            importFields.move(first)
                        else
                            fieldsStatus.text = "All questions have their requested fields."
                    }
                }
            }
            ScrollView {
                id: questionPreview
                Layout.fillWidth: true
                Layout.preferredHeight: 85
                clip: true
                contentWidth: availableWidth
                Copy {
                    width: questionPreview.availableWidth
                    text: importFields.item ? [importFields.item.scenario, importFields.item.prompt,
                        importFields.item.choices.map((choice, row) => String.fromCharCode(65 + row) + ". " + choice).join("\n")]
                        .filter(Boolean).join("\n\n") : ""
                    color: app.ink
                }
            }
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                Copy { visible: importFields.missing.includes("choices"); text: "Choices (JSON)" }
                Field {
                    id: draftChoices
                    Layout.fillWidth: true
                    visible: importFields.missing.includes("choices")
                    readOnly: app.enrichmentBusy
                    Accessible.name: "Missing choices as a JSON array"
                }
                Copy { text: "Answer" }
                Field {
                    id: draftAnswer
                    Layout.fillWidth: true
                    readOnly: app.enrichmentBusy || !importFields.missing.includes("answer")
                    placeholderText: importFields.item?.choices.length ? "Choice letters such as A, C" : "Accepted answers, separated by |"
                }
                Copy { text: "Exam" }
                Field { id: draftExam; Layout.fillWidth: true; readOnly: app.enrichmentBusy || !importFields.missing.includes("exam"); placeholderText: "Exam name" }
                Copy { text: "Module" }
                Field { id: draftTopic; Layout.fillWidth: true; readOnly: app.enrichmentBusy || !importFields.missing.includes("topic"); placeholderText: "Module" }
                Copy { text: "Classification" }
                RowLayout {
                    Layout.fillWidth: true
                    Field {
                        id: draftSection
                        Layout.fillWidth: true
                        readOnly: app.enrichmentBusy || !importFields.missing.includes("section")
                        placeholderText: "Domain"
                        Accessible.name: "Domain"
                    }
                    Field {
                        id: draftDifficulty
                        Layout.fillWidth: true
                        readOnly: app.enrichmentBusy || !importFields.missing.includes("difficulty")
                        placeholderText: "Very Easy to Very Hard"
                        Accessible.name: "Difficulty"
                    }
                }
                Copy { text: "Explanation" }
                Field { id: draftExplanation; Layout.fillWidth: true; readOnly: app.enrichmentBusy || !importFields.missing.includes("explanation"); placeholderText: "Explain the correct answer" }
                Copy { text: "Tags" }
                Field { id: draftTags; Layout.fillWidth: true; readOnly: app.enrichmentBusy || !importFields.missing.includes("tags"); placeholderText: "Comma-separated tags" }
            }
            RowLayout {
                Layout.fillWidth: true
                Copy {
                    id: fieldsStatus
                    Layout.fillWidth: true
                    text: "Suggest with AI sends this question to the configured model."
                }
                Action {
                    text: "Apply metadata to all"
                    enabled: !app.enrichmentBusy && !!(draftExam.text.trim() || draftTopic.text.trim() || draftTags.text.trim()
                             || draftSection.text.trim() || draftDifficulty.text.trim())
                    onClicked: importFields.applyMetadataToAll()
                }
            }
            Action {
                visible: !!app.imported?.answerAudit?.[importFields.index]?.corrected
                enabled: !app.enrichmentBusy
                text: "Restore original answer"
                onClicked: importFields.restoreOriginalKey()
            }
            RowLayout {
                Layout.fillWidth: true
                Action {
                    text: app.enrichmentBusy ? "Cancel AI" : "Suggest with AI"
                    enabled: app.enrichmentBusy || (!!importFields.missing.length && !app.studioBusy && !app.testingModel && !app.readingWithAi)
                    onClicked: {
                        if (app.enrichmentBusy) {
                            aiBackend.cancelNormalization()
                            return
                        }
                        if (!apiUrl.text.trim() || !modelId.text.trim()) {
                            providerDialog.open()
                            return
                        }
                        app.enrichmentBusy = true
                        fieldsStatus.text = "Waiting for " + modelId.text + "…"
                        const item = importFields.item
                        aiBackend.suggestFields(apiUrl.text, apiKey.text, modelId.text, JSON.stringify({
                            missing: importFields.missing, question: item.prompt, scenario: item.scenario, explanation: item.explanation,
                            choices: item.choices, type: item.type, exam: item.exam, topic: item.topic,
                            knownClassification: QuestionImport.classificationHints(item, QuestionImport.classificationGuide(app.bank)),
                            section: QuestionImport.isMissingField(item, "section") ? "" : item.section,
                            difficulty: item.difficulty, tags: item.tags,
                            knownTags: importFields.missing.includes("tags") ? QuestionImport.tagHints(item, QuestionImport.existingTagIndex(app.bank)) : undefined,
                            existingAnswer: item.correct.length ? Practice.answerText(item, item.correct) : ""
                        }))
                    }
                }
                Item { Layout.fillWidth: true }
                Action { glyph: 16; text: "Done"; enabled: !app.enrichmentBusy; onClicked: importFields.close() }
                Action { glyph: 16; text: "Apply fields"; primary: true; enabled: !app.enrichmentBusy && !!importFields.missing.length; onClicked: importFields.save() }
            }
        }
    }

    Panel {
        id: fillFieldSettings
        title: "Fields to fill"
        width: Math.min(app.width - 32, 490)
        body: ColumnLayout {
            spacing: 9
            Copy {
                Layout.fillWidth: true
                text: "AI fills only missing fields you select. Existing choices stay in their original positions."
            }
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                Repeater {
                    model: importDialog.fillFields
                    Toggle {
                        required property var modelData
                        text: modelData.title
                        checked: importDialog.selectedFields.includes(modelData.key)
                        onToggled: importDialog.selectedFields = checked
                            ? importDialog.selectedFields.concat(modelData.key)
                            : importDialog.selectedFields.filter(key => key !== modelData.key)
                    }
                }
            }
            Toggle {
                id: explanationOnly
                text: "Use explanation as the only answer evidence"
                enabled: importDialog.selectedFields.includes("answer")
            }
            Toggle {
                id: verifyKeys
                text: "Also check existing answer keys"
                checked: true
                enabled: importDialog.selectedFields.includes("answer")
            }
            Action { Layout.alignment: Qt.AlignRight; glyph: 16; text: "Done"; onClicked: fillFieldSettings.close() }
        }
    }

    Panel {
        id: importDialog
        property bool asSet: false
        property string fileSource: ""
        property string fileName: ""
        readonly property string source: sourceText.text.trim().length ? sourceText.text : fileSource
        readonly property string destinationExam: importExam.currentIndex === 1 ? newExamName.text.trim()
            : importExam.currentIndex > 1 ? importExam.currentText : ""
        readonly property bool validDestination: importExam.currentIndex !== 1 || destinationExam.length > 0
        readonly property bool busy: batchRunning || app.readingWithAi
        property bool batchRunning: false
        property bool backgroundBatch: false
        property bool metadataOnly: false
        property string batchExam: ""
        readonly property var fillFields: [
            {key:"choices", title:"Answer choices"}, {key:"answer", title:"Correct answer"},
            {key:"explanation", title:"Explanation"}, {key:"exam", title:"Exam"},
            {key:"section", title:"Domain"}, {key:"topic", title:"Module"},
            {key:"difficulty", title:"Difficulty"}, {key:"tags", title:"Tags"}
        ]
        property var selectedFields: fillFields.map(field => field.key)
        property var batchFields: []
        property bool batchVerify: false
        property bool batchExplanationOnly: false
        property var batchClassificationGuide: null
        property var batchTagIndex: null
        readonly property string backgroundProgress: batchRunning && backgroundBatch
            ? (discoveryEndpoint ? "Finding local AI…"
                : (metadataOnly ? "AI metadata " : "AI check ") + batchIndex + " / " + batchQuestions.length) : ""
        property bool batchCanceled: false
        property var batchQuestions: []
        property int batchIndex: 0
        property int batchChanged: 0
        property int invalidReplies: 0
        property int batchConfirmed: 0
        property int batchCorrected: 0
        property int batchUnverified: 0
        property var batchAudit: ({})
        property string batchError: ""
        property var batchConnection: null
        property var providers: []
        property int providerIndex: 0
        property var providerCooldowns: ({})
        property var batchOrder: []
        property int failedQuestions: 0
        property string discoveryEndpoint: ""
        property string discoveryToken: ""
        property var localDiscoveryErrors: []
        property int localProbe: 0
        readonly property var localEndpoints: ["http://127.0.0.1:11434/v1", "http://127.0.0.1:1234/v1", "http://127.0.0.1:8080/v1"]
        property bool localProbed: false

        onClosed: {
            filePicker.revision++
            if (!batchRunning)
                asSet = false
        }

        function checkImport(background) {
            if (!app.imported?.questions.length && source.length)
                app.stageImport(source, true)
            startBatch(background)
        }

        function startBatch(background) {
            if (busy || app.testingModel || app.enrichmentBusy || app.studioBusy || !validDestination
                    || !app.imported?.questions.length)
                return
            const importedAsSet = asSet
            const items = background ? app.commitImport() : app.imported.questions.slice()
            if (!items)
                return
            asSet = background ? false : asSet
            runBatch(items, background === true, destinationExam, false)
            if (background && importedAsSet)
                app.mode = 1
        }

        function selectedMissingFields(question, fields) {
            return QuestionImport.missingFields(question).filter(field => fields.includes(field))
        }

        function bankFillCandidates(exam) {
            return app.bank.filter(question => (!exam || exam === question.exam)
                && selectedMissingFields(question, selectedFields).length > 0)
        }

        function startMetadataBatch(exam) {
            if (busy || app.testingModel || app.enrichmentBusy || app.studioBusy)
                return
            const items = bankFillCandidates(exam)
            if (!items.length) {
                app.notice = "No questions are missing the selected fields."
                return
            }
            runBatch(items, true, exam, true)
        }

        function runBatch(items, background, exam, metadataJob) {
            backgroundBatch = background
            metadataOnly = metadataJob
            batchFields = selectedFields.slice()
            batchVerify = !metadataJob && verifyKeys.checked && batchFields.includes("answer")
            batchExplanationOnly = batchFields.includes("answer") && explanationOnly.checked
            batchExam = exam
            providers = (app.aiConfigured ? [{url: apiUrl.text.trim(), key: apiKey.text, model: modelId.text.trim()}] : [])
                .concat(app.fallbackProviders)
                .filter((provider, index, all) => all.findIndex(other => other.url === provider.url && other.model === provider.model && (other.key || "") === (provider.key || "")) === index)
            providerIndex = 0
            providerCooldowns = {}
            localProbed = false
            localProbe = 0
            localDiscoveryErrors = []
            failedQuestions = 0
            batchClassificationGuide = QuestionImport.classificationGuide(app.bank)
            batchTagIndex = QuestionImport.existingTagIndex(app.bank.concat(items))
            batchQuestions = items
            batchOrder = items.map((item, index) => index).sort((a, b) =>
                Number(QuestionImport.isMissingField(items[b], "answer")) - Number(QuestionImport.isMissingField(items[a], "answer")) || a - b)
            batchAudit = metadataJob ? {} : Object.assign({}, app.imported?.answerAudit)
            batchRunning = true
            batchCanceled = false
            batchError = ""
            batchIndex = 0
            batchChanged = 0
            invalidReplies = 0
            batchConfirmed = 0
            batchCorrected = 0
            batchUnverified = 0
            if (backgroundBatch && !metadataOnly) {
                app.mode = 0
                close()
            }
            sendNext()
        }

        function requestedFields(item) {
            return selectedMissingFields(item, batchFields)
                .filter(field => metadataOnly || field !== "exam" || !batchExam)
        }

        function sendNext() {
            if (!batchRunning)
                return
            if (batchCanceled || batchIndex >= batchQuestions.length) {
                finishBatch()
                return
            }
            const row = batchOrder[batchIndex]
            let item = batchQuestions[row]
            let missing = requestedFields(item)
            let verify = batchVerify && Practice.keyed(item) && item.type !== "descriptive"
            if (missing.includes("answer") && !verify) {
                const answer = (!batchExplanationOnly && QuestionImport.recoverSourceAnswer(item))
                    || QuestionImport.explicitExplanationAnswer(item)
                if (answer) {
                    const next = Object.assign({}, item, {correct: answer, sourceAnswer: undefined})
                    if (!backgroundBatch || app.applyBackgroundResult(item, {question: next, status: "filled"}))
                        ++batchChanged
                    batchQuestions[row] = next
                    item = next
                    missing = requestedFields(item)
                }
            }
            if (!missing.length && !verify) {
                ++batchIndex
                Qt.callLater(sendNext)
                return
            }
            while (providerIndex < providers.length && (providerCooldowns[providerIndex] || 0) > Date.now())
                ++providerIndex
            if (providerIndex >= providers.length) {
                if (!localProbed) {
                    probeLocal()
                    return
                }
                ++failedQuestions
                advanceBatch()
                return
            }
            batchConnection = providers[providerIndex]
            importStatus.text = (metadataOnly ? "Filling metadata " : "Checking question ") + (batchIndex + 1) + " of " + batchQuestions.length
            app.enrichmentBusy = true
            aiBackend.suggestFields(batchConnection.url, batchConnection.key || "", batchConnection.model,
                JSON.stringify({ missing, question: item.prompt, scenario: item.scenario,
                    choices: item.choices, type: item.type, exam: batchExam || item.exam,
                    knownClassification: missing.includes("section") || missing.includes("topic")
                        ? QuestionImport.classificationHints({exam: batchExam || item.exam}, batchClassificationGuide) : undefined,
                    topic: item.topic, section: QuestionImport.isMissingField(item, "section") ? "" : item.section,
                    difficulty: item.difficulty, explanation: item.explanation, tags: item.tags,
                    knownTags: missing.includes("tags") ? QuestionImport.tagHints(item, batchTagIndex) : undefined,
                    verifyAnswer: verify, answerFromExplanationOnly: batchExplanationOnly,
                    existingAnswer: verify ? Practice.answerText(item, item.correct) : "",
                    sourceAnswer: batchExplanationOnly || !missing.includes("answer") ? undefined : item.sourceAnswer || item.correct }))
        }

        function advanceBatch() {
            ++batchIndex
            providerIndex = 0
            Qt.callLater(sendNext)
        }

        function probeLocal() {
            if (localProbe >= localEndpoints.length) {
                localProbed = true
                if (localDiscoveryErrors.length === localEndpoints.length)
                    batchError = "No local chat model found. Start Ollama, LM Studio, or another local server and load a model."
                Qt.callLater(sendNext)
                return
            }
            discoveryEndpoint = localEndpoints[localProbe++]
            importStatus.text = "Looking for local models at " + discoveryEndpoint
            discoveryToken = "batch-" + (++app.discoverySequence)
            aiBackend.discover(discoveryEndpoint, "", discoveryToken)
        }

        function receiveLocalModels(models, error) {
            const url = discoveryEndpoint
            discoveryEndpoint = ""
            if (!batchRunning || batchCanceled)
                return
            const candidates = models.filter(value => !/embed|rerank|whisper/i.test(value)
                 && !providers.some(provider => provider.url === url && provider.model === value))
            if (!candidates.length) {
                localDiscoveryErrors.push(error || "No chat model found at " + url)
                Qt.callLater(probeLocal)
                return
            }
            providers = providers.concat(candidates.map(model => ({url, key: "", model})))
            Qt.callLater(sendNext)
        }

        function tryFallback(error) {
            batchError = error
            if (/HTTP (401|403|404|429|5[0-9][0-9])|timeout|timed out|connection|quota/i.test(error))
                providerCooldowns[providerIndex] = Date.now() + 30000
            ++providerIndex
            Qt.callLater(sendNext)
        }

        function receiveBatch(response, error) {
            if (batchCanceled) {
                finishBatch()
                return
            }
            if (error) {
                tryFallback(error)
                return
            }
            const row = batchOrder[batchIndex]
            const question = batchQuestions[row]
            const prior = batchAudit[row] || {}
            let status = question.type === "descriptive" ? "manual" : "unverified"
            try {
                const data = QuestionImport.parseSuggestion(response)
                const result = QuestionImport.checkSuggestion(question, data, requestedFields(question), batchVerify, batchTagIndex)
                status = result.status
                if (JSON.stringify(result.question) !== JSON.stringify(question)) {
                    batchQuestions[row] = result.question
                    QuestionImport.reuseTags(result.question.tags, batchTagIndex, true)
                    if (!backgroundBatch || app.applyBackgroundResult(question, result))
                        ++batchChanged
                }
            } catch (parseError) {
                ++invalidReplies
                tryFallback("The provider returned an unreadable suggestion.")
                return
            }
            if (status === "confirmed")
                ++batchConfirmed
            else if (status === "corrected")
                ++batchCorrected
            else if (status === "unverified")
                ++batchUnverified
            batchAudit[row] = {
                status, corrected: status === "corrected" || !!prior.corrected,
                original: prior.original || (status === "corrected" ? Practice.answerText(question, question.correct) : ""),
                originalKey: prior.corrected ? prior.originalKey : question.correct,
                originalExplanation: prior.corrected ? prior.originalExplanation : question.explanation
            }
            advanceBatch()
        }

        function stopBatch() {
            batchCanceled = true
            discoveryEndpoint = ""
            if (app.enrichmentBusy)
                aiBackend.cancelNormalization()
            else
                finishBatch()
        }

        function finishBatch() {
            const questions = batchQuestions
            const unkeyed = questions.filter(question => QuestionImport.missingFields(question).includes("answer")).length
            const unresolved = questions.filter(question => requestedFields(question).length > 0).length
            if (!backgroundBatch)
                app.imported = Object.assign({}, app.imported, { questions, unkeyed, answerAudit: batchAudit })
            const prefix = batchCanceled ? "Stopped" : "Finished"
            const failures = failedQuestions ? " · " + failedQuestions + " questions could not reach a usable provider" : ""
            importStatus.text = metadataOnly ? prefix + " · " + batchChanged + " questions updated · " + unresolved + " still missing metadata"
                                + (invalidReplies ? " · " + invalidReplies + " unreadable model replies" : "") + (failedQuestions && batchError ? " · " + batchError : "") + failures
                              : prefix + " · " + batchIndex + " of " + questions.length + " checked · "
                              + batchCorrected + " keys corrected · " + batchConfirmed + " confirmed · "
                              + batchUnverified + " unverified · " + unresolved + " still missing fields"
                              + (failedQuestions && batchError ? " · " + batchError : "") + failures
            if (backgroundBatch) {
                app.notice = prefix + (metadataOnly ? " AI metadata · " : " AI check · ") + batchChanged + " bank questions updated"
                             + (invalidReplies ? " · " + invalidReplies + " unreadable model replies" : "")
                             + (failedQuestions && batchError ? " · " + batchError : "") + failures
                if (!metadataOnly)
                    app.imported = null
            }
            batchRunning = false
            backgroundBatch = false
            metadataOnly = false
            batchConnection = null
            batchAudit = {}
            batchQuestions = []
            providers = []
            batchOrder = []
            batchClassificationGuide = null
            batchTagIndex = null
        }

        title: asSet ? "Import set" : "Import questions"
        width: Math.min(app.width - 40, 640)
        closePolicy: busy ? Popup.NoAutoClose : (Popup.CloseOnEscape | Popup.CloseOnPressOutside)

        contentItem: ScrollView {
            id: importViewport
            implicitHeight: importBody.implicitHeight
            contentWidth: availableWidth
            contentHeight: importBody.implicitHeight
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ColumnLayout {
                id: importBody
                width: importViewport.availableWidth
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Action {
                        glyph: 5
                        text: "Choose file"
                        enabled: !importDialog.busy
                        onClicked: filePicker.open()
                    }
                    Copy {
                        Layout.fillWidth: true
                        text: importDialog.fileName || "JSON, JSON Lines, or CSV"
                        maximumLineCount: 1
                        elide: Text.ElideRight
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Copy { text: "Destination exam" }
                    Select {
                        id: importExam
                        Layout.fillWidth: true
                        enabled: !importDialog.busy
                        model: ["Use exam names from source", "New exam…"].concat(app.bankExams)
                    }
                }

                Field {
                    id: newExamName
                    Layout.fillWidth: true
                    visible: importExam.currentIndex === 1
                    enabled: !importDialog.busy
                    placeholderText: "New exam name"
                }

                ScrollView {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 84
                    contentWidth: availableWidth
                    clip: true
                    background: Surface { fillColor: app.layer; radius: AppShape.small; borderColor: app.line }
                    ExpressiveEditor {
                        id: sourceText
                        placeholderText: "Paste JSON, JSON Lines, CSV, or text"
                        font.family: "monospace"
                        wrapMode: TextEdit.Wrap
                        textFormat: TextEdit.PlainText
                        readOnly: importDialog.busy
                        onTextChanged: {
                            filePicker.revision++
                            importDialog.fileSource = ""
                            importDialog.fileName = ""
                            app.imported = null
                            importStatus.text = ""
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Action {
                        glyph: 0; text: "Read JSON / CSV"
                        enabled: !importDialog.busy && importDialog.source.length > 0
                        onClicked: app.stageImport(importDialog.source)
                    }
                    Action {
                        visible: app.readingWithAi
                        text: "Cancel AI request"
                        onClicked: aiBackend.cancelNormalization()
                    }
                    Action {
                        text: app.readingWithAi ? "Reading…" : "Read with AI"
                        enabled: !importDialog.busy && !app.testingModel && !app.studioBusy && !app.enrichmentBusy && importDialog.source.length > 0
                        onClicked: {
                            if (!apiUrl.text.trim() || !modelId.text.trim()) {
                                importStatus.text = "Choose a chat model in AI settings, then retry."
                                providerDialog.open()
                                return
                            }
                            app.imported = null
                            app.readingWithAi = true
                            importStatus.text = "Reading with " + modelId.text + "…"
                            aiBackend.normalize(apiUrl.text, apiKey.text, modelId.text, importDialog.source)
                        }
                    }
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: 6
                    Action {
                        glyph: 15
                        text: "Fields to fill"
                        enabled: !importDialog.busy
                        onClicked: fillFieldSettings.open()
                    }
                    Action {
                        glyph: 49
                        text: "Copy normalized JSON"
                        enabled: !!app.imported?.questions.length
                        onClicked: {
                            aiBackend.copyText(JSON.stringify({questions: app.imported.questions}, null, 2))
                            app.notice = "Normalized questions copied as JSON."
                        }
                    }
                }
                Toggle {
                    id: autoFillImport
                    enabled: !importDialog.busy
                    text: "Check with AI automatically when reading"
                    onToggled: if (checked && app.imported?.questions.length) importDialog.startBatch()
                }
                Copy {
                    Layout.fillWidth: true
                    text: importDialog.backgroundBatch ? "Accepted AI changes are saved to the question bank as they arrive."
                          : "Check in the preview, or add questions now and apply AI updates in the background."
                }
                RowLayout {
                    Layout.fillWidth: true
                    Action {
                        glyph: 8
                        text: importDialog.batchRunning ? "Stop AI check" : "Check all with AI"
                        enabled: importDialog.batchRunning || (!importDialog.busy && importDialog.validDestination
                                 && !app.enrichmentBusy && !app.testingModel && !app.studioBusy
                                 && (!!app.imported?.questions.length || importDialog.source.length > 0))
                        onClicked: importDialog.batchRunning ? importDialog.stopBatch() : importDialog.checkImport(false)
                    }
                    Action {
                        glyph: 8
                        visible: !importDialog.batchRunning
                        text: "Add & check in background"
                        enabled: !importDialog.busy && importDialog.validDestination && !app.enrichmentBusy
                                 && !app.testingModel && !app.studioBusy
                                 && (!!app.imported?.questions.length || importDialog.source.length > 0)
                        onClicked: importDialog.checkImport(true)
                    }
                    ExpressiveProgress {
                        Layout.fillWidth: true
                        visible: importDialog.batchRunning
                        from: 0
                        to: Math.max(1, importDialog.batchQuestions.length)
                        value: importDialog.batchIndex
                    }
                }
                Copy {
                    id: importStatus
                    Layout.fillWidth: true
                    visible: text.length > 0
                }
                Copy {
                    Layout.fillWidth: true
                    visible: app.imported !== null && app.imported.questions.length > 0
                    text: visible ? "First question: " + app.imported.questions[0].prompt.slice(0, 200) : ""
                }

            }
        }

        footer: ExpressiveActions {
            Action {
                glyph: 0; text: "Review questions"
                enabled: !importDialog.busy && (app.imported?.questions.length || 0) > 0
                onClicked: importFields.start()
            }
            Action {
                text: importDialog.backgroundBatch ? "Hide" : "Close"
                enabled: !importDialog.busy || importDialog.backgroundBatch
                onClicked: importDialog.close()
            }
            Action {
                glyph: 11; text: "Add to bank"
                primary: true
                enabled: !importDialog.busy && importDialog.validDestination && !!app.imported?.questions.length
                onClicked: app.loadImport()
            }
        }
    }

    component AIConnectionFields: ColumnLayout {
        id: form
        Layout.fillWidth: true
        spacing: 7
        property alias endpointField: endpoint
        property alias endpointText: endpoint.text
        property alias modelText: modelName.text
        property alias keyField: secret
        property alias modelField: modelName
        property var availableModels: []
        property string requestedKey: ""
        property string discoveryToken: ""
        property string status: ""

        function detect() {
            if (!endpoint.text.trim() || importDialog.batchRunning)
                return
            requestedKey = secret.text
            app.discoveryForm = form
            status = "Detecting models…"
            discoveryToken = "form-" + (++app.discoverySequence)
            aiBackend.discover(endpoint.text.trim(), secret.text, discoveryToken)
        }

        function load(entry) {
            debounce.stop()
            if (app.discoveryForm === form)
                app.discoveryForm = null
            endpoint.text = entry?.url || ""
            modelName.text = entry?.model || ""
            secret.text = entry?.key || ""
            status = ""
            availableModels = []
        }

        Timer {
            id: debounce
            interval: 450
            onTriggered: if (form.visible) form.detect()
        }

        Copy { text: "Provider" }
        Select {
            Layout.fillWidth: true
            textRole: "label"
            model: app.providerPresets
            currentIndex: {
                const matched = model.findIndex(item => item.url === endpoint.text.trim())
                return matched < 0 ? model.length - 1 : matched
            }
            onActivated: {
                form.load(model[currentIndex])
                if (endpoint.text)
                    debounce.restart()
                else
                    endpoint.forceActiveFocus()
            }
        }

        Copy { text: "API base URL" }
        Field {
            id: endpoint
            Layout.fillWidth: true
            placeholderText: "https://example.com/v1"
            Accessible.name: "API base URL"
            onTextEdited: {
                secret.clear()
                modelName.clear()
                form.availableModels = []
                form.status = ""
                debounce.restart()
            }
        }

        Copy { text: "API key (if required)" }
        Field {
            id: secret
            Layout.fillWidth: true
            echoMode: TextInput.Password
            Accessible.name: "API key"
            onTextEdited: debounce.restart()
        }

        Copy { text: "Model" }
        RowLayout {
            Layout.fillWidth: true
            Field { id: modelName; Layout.fillWidth: true; placeholderText: "Model ID"; Accessible.name: placeholderText }
            Action { glyph: 17; text: "Detect"; enabled: !importDialog.batchRunning; onClicked: form.detect() }
        }
        Select {
            Layout.fillWidth: true
            visible: form.availableModels.length > 0
            model: form.availableModels
            currentIndex: form.availableModels.indexOf(modelName.text)
            displayText: currentIndex >= 0 ? currentText : "Choose a detected model"
            onActivated: modelName.text = currentText
        }
        Copy { Layout.fillWidth: true; visible: !!form.status; text: form.status }
    }

    Panel {
        id: fallbackEditor
        title: "Fallback providers"
        width: Math.min(app.width - 32, 580)

        property int editIndex: -1
        function update(entries) {
            app.fallbackProviders = entries
            preferences.aiFallbackEndpoints = JSON.stringify(entries.map(entry => ({url: entry.url, model: entry.model})))
        }
        function move(from, to) {
            if (from < 0 || from >= app.fallbackProviders.length || to < 0 || to >= app.fallbackProviders.length)
                return
            const entries = app.fallbackProviders.slice()
            entries.splice(to, 0, entries.splice(from, 1)[0])
            if (editIndex === from)
                editIndex = to
            else if (editIndex === to)
                editIndex = from
            update(entries)
        }
        function edit(index) {
            editIndex = index
            fallbackConnection.load(app.fallbackProviders[index])
        }
        function saveEntry() {
            const entries = app.fallbackProviders.slice()
            const entry = {url: fallbackConnection.endpointField.text.trim(),
                model: fallbackConnection.modelField.text.trim(), key: fallbackConnection.keyField.text.trim()}
            if (editIndex < 0)
                entries.push(entry)
            else
                entries[editIndex] = entry
            update(entries)
            edit(-1)
        }

        onClosed: edit(-1)
        height: Math.min(app.height - 2 * Theme.overlayGap, 700)
        contentItem: ColumnLayout {
            spacing: 9
            Copy { Layout.fillWidth: true; text: "API keys are kept for this session." }
            Flickable {
                id: fallbackScroll
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: stack.implicitHeight
                clip: true
                ScrollBar.vertical: ScrollBar {}
                ColumnLayout {
                    id: stack
                    width: Math.max(0, fallbackScroll.width - 10)
                    spacing: 8
                    SectionTitle { text: "Provider stack"; font.pixelSize: 17 }
                    Copy { Layout.fillWidth: true; text: "Primary · " + (app.aiConfigured ? app.providerLabel(apiUrl.text.trim()) + " · " + modelId.text : "Unconfigured") }
                    Repeater {
                        model: app.fallbackProviders
                        delegate: Surface {
                            id: providerRow
                            required property int index
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: rowBody.implicitHeight + 14
                            ColumnLayout {
                                id: rowBody
                                width: parent.width - 16
                                x: 8
                                y: 7
                                spacing: 4
                                Copy {
                                    Layout.fillWidth: true
                                    text: (providerRow.index + 1) + ". " + app.providerLabel(providerRow.modelData.url) + " · " + providerRow.modelData.model
                                    wrapMode: Text.NoWrap
                                    elide: Text.ElideRight
                                }
                                Copy { Layout.fillWidth: true; text: providerRow.modelData.url; wrapMode: Text.NoWrap; elide: Text.ElideRight }
                                RowLayout {
                                    Action { text: "Up"; enabled: providerRow.index > 0; onClicked: fallbackEditor.move(providerRow.index, providerRow.index - 1) }
                                    Action { text: "Down"; enabled: providerRow.index + 1 < app.fallbackProviders.length; onClicked: fallbackEditor.move(providerRow.index, providerRow.index + 1) }
                                    Action { text: "Edit"; onClicked: { fallbackEditor.edit(providerRow.index); fallbackScroll.contentY = Math.max(0, formHeading.y - 8) } }
                                    Action { text: "Remove"; onClicked: {
                                        const index = providerRow.index
                                        if (fallbackEditor.editIndex === index)
                                            fallbackEditor.edit(-1)
                                        else if (fallbackEditor.editIndex > index)
                                            --fallbackEditor.editIndex
                                        fallbackEditor.update(app.fallbackProviders.filter((entry, row) => row !== index))
                                    } }
                                }
                            }
                        }
                    }
                    Copy { Layout.fillWidth: true; text: "Last fallback · Auto-detect local AI" }
                    SectionTitle { id: formHeading; text: fallbackEditor.editIndex < 0 ? "Add fallback API" : "Edit fallback API"; font.pixelSize: 17 }
                    AIConnectionFields { id: fallbackConnection }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                Action { text: fallbackEditor.editIndex >= 0 ? "Cancel edit" : "Done"; onClicked: fallbackEditor.editIndex >= 0 ? fallbackEditor.edit(-1) : fallbackEditor.close() }
                Action {
                    glyph: fallbackEditor.editIndex < 0 ? 11 : 16
                    text: fallbackEditor.editIndex < 0 ? "Add API" : "Save API"
                    primary: true
                    enabled: /^https?:\/\/[^\s]+$/i.test(fallbackConnection.endpointField.text.trim())
                             && !!fallbackConnection.modelField.text.trim()
                    onClicked: fallbackEditor.saveEntry()
                }
            }
        }
    }

    Panel {
        id: providerDialog
        title: "AI provider"
        width: Math.min(app.width - 40, 520)
        onOpened: primaryConnection.detect()
        onClosed: {
            preferences.aiEndpoint = apiUrl.text.trim()
            preferences.aiModel = modelId.text.trim()
            app.resumeAiAfterSetup = null
        }

        body: ColumnLayout {
            spacing: 10
            AIConnectionFields {
                id: primaryConnection
                endpointText: preferences.aiEndpoint
                modelText: preferences.aiModel
            }

            Action {
                glyph: 15
                text: "Fallback providers (" + app.fallbackProviders.length + ")"
                onClicked: fallbackEditor.open()
            }

        }

        footer: ExpressiveActions {
            Action {
                text: app.testingModel ? "Cancel test" : "Test model"
                enabled: !app.readingWithAi && !app.studioBusy && !app.enrichmentBusy && apiUrl.text.trim().length > 0 && modelId.text.trim().length > 0
                onClicked: {
                    if (app.testingModel) {
                        aiBackend.cancelNormalization()
                        return
                    }
                    app.testingModel = true
                    primaryConnection.status = "Testing " + modelId.text + "…"
                    aiBackend.normalize(apiUrl.text, apiKey.text, modelId.text,
                        "Question: What is 2 + 2? A: 3. B: 4. Correct answer: B.")
                }
            }
            Action {
                glyph: 8; text: "AI Studio"
                onClicked: {
                    providerDialog.close()
                    studioDialog.open()
                }
            }
            Action {
                glyph: 16; text: app.resumeAiAfterSetup ? "Save and continue" : "Done"; primary: true
                enabled: !app.resumeAiAfterSetup || app.aiConfigured && !app.aiBusy
                onClicked: {
                    const resume = app.resumeAiAfterSetup
                    app.resumeAiAfterSetup = null
                    providerDialog.close()
                    if (resume)
                        Qt.callLater(resume)
                }
            }
        }
    }

    Panel {
        id: keyEditor
        property var item: null
        property var indices: []
        title: "Add answer key"
        width: Math.min(app.width - 40, 600)

        body: ColumnLayout {
            spacing: 10
            Copy { Layout.fillWidth: true; text: "Select every correct choice from your answer source." }
            ListView {
                id: keyChoices
                Layout.fillWidth: true
                Layout.preferredHeight: 240
                clip: true
                model: keyEditor.item ? keyEditor.item.choices : []
                ScrollBar.vertical: ScrollBar {}
                delegate: ExpressiveCheck {
                    id: pick
                    required property int index
                    required property string modelData
                    width: keyChoices.width - 8
                    checked: keyEditor.indices.includes(index)
                    contentItem: Copy {
                        leftPadding: 8
                        rightPadding: 34
                        text: pick.modelData
                    }
                    onClicked: {
                        keyEditor.indices = keyEditor.indices.includes(index)
                            ? keyEditor.indices.filter(value => value !== index)
                            : keyEditor.indices.concat(index)
                    }
                }
            }
            RowLayout {
                Layout.alignment: Qt.AlignRight
                Action { glyph: 23; text: "Cancel"; onClicked: keyEditor.close() }
                Action {
                    text: "Save key"
                    primary: true
                    enabled: keyEditor.indices.length > 0
                    onClicked: {
                        if (app.updateKey(keyEditor.item.uid, keyEditor.indices))
                            keyEditor.close()
                    }
                }
            }
        }
    }

    Panel {
        id: simulatorStatus
        title: "Simulator notifications"
        width: Math.min(app.width - 36, 430)
        body: ColumnLayout {
            spacing: 9
            Copy {
                Layout.fillWidth: true
                text: app.pendingAttempt ? "You have an unfinished attempt."
                    : app.backgroundAiStatus || "No new notifications."
            }
            RowLayout {
                Layout.alignment: Qt.AlignRight
                Action {
                    visible: !!app.pendingAttempt
                    text: "Discard attempt"; glyph: 7
                    onClicked: { simulatorStatus.close(); resetConfirmation.ask("discard") }
                }
                Action { text: "Done"; glyph: 16; onClicked: simulatorStatus.close() }
            }
        }
    }

    Panel {
        id: testSetup
        title: "Test Settings"
        width: Math.min(app.width - 40, 490)
        readonly property string source: setupSet.currentValue || ""
        readonly property bool untimed: setupTiming.currentIndex === 2 || (setupTiming.currentIndex === 0 && poolPlan.untimed)
        readonly property var poolPlan: visible && app.simulatorPlan.sources.length
            ? aiBackend.simulatorPlan(app.bankMetadata, app.savedSets, app.excludedForTest(setupSkipWrong.checked),
                source, app.plannedTest?.setId || "", 0, 0, false) : app.simulatorPlan

        function openSetup() {
            setupSet.currentIndex = Math.max(0, setupSet.indexOfValue(preferences.simulatorSource))
            setupCount.text = preferences.simulatorCount ? String(preferences.simulatorCount) : ""
            setupMinutes.text = preferences.simulatorMinutes ? String(preferences.simulatorMinutes) : ""
            setupTiming.currentIndex = preferences.simulatorTiming === "untimed"
                || (!preferences.simulatorTiming && preferences.simulatorUntimed) ? 2 : preferences.simulatorTiming === "timed" ? 1 : 0
            setupSkipWrong.checked = preferences.skipPreviouslyWrong
            setupShuffle.checked = preferences.simulatorShuffle
            open()
        }

        function apply() {
            preferences.simulatorSource = source
            preferences.simulatorCount = Number(setupCount.text)
            if (!testSetup.untimed)
                preferences.simulatorMinutes = setupMinutes.minutes
            preferences.simulatorTiming = ["source", "timed", "untimed"][setupTiming.currentIndex]
            preferences.skipPreviouslyWrong = setupSkipWrong.checked
            preferences.simulatorShuffle = setupShuffle.checked
            close()
        }

        body: ColumnLayout {
            spacing: 10
            Copy { text: "Question source" }
            Select {
                id: setupSet
                Layout.fillWidth: true
                model: app.simulatorPlan.sources
                textRole: "label"
                valueRole: "id"
                Accessible.name: "Question source"
                onActivated: {
                    setupCount.clear()
                    setupMinutes.clear()
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Copy { text: "Questions"; Layout.fillWidth: true }
                Copy { text: testSetup.poolPlan.pool.length + " eligible" }
                Field {
                    id: setupCount
                    Layout.preferredWidth: 95
                    inputMethodHints: Qt.ImhDigitsOnly
                    validator: IntValidator { bottom: 0; top: 2147483647 }
                    Accessible.name: "Question count, zero uses source default"
                    placeholderText: String(testSetup.poolPlan.count)
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Copy { text: "Time limit in minutes"; Layout.fillWidth: true }
                Field {
                    id: setupMinutes
                    enabled: !testSetup.untimed
                    Layout.preferredWidth: 95
                    placeholderText: String(testSetup.poolPlan.minutes)
                    inputMethodHints: Qt.ImhDigitsOnly
                    readonly property double minutes: clocks.minutesValue(text)
                    Accessible.name: "Time limit in minutes"
                }
            }
            Select {
                id: setupTiming
                Layout.fillWidth: true
                model: ["Use source timing", "Timed", "No time limit"]
                Accessible.name: "Test timing"
            }
            Toggle { id: setupSkipWrong; text: "Skip previously wrong questions"; Accessible.name: text }
            Toggle { id: setupShuffle; text: "Shuffle questions"; Accessible.name: text }
        }

        footer: ExpressiveActions {
            Action { glyph: 23; text: "Cancel"; onClicked: testSetup.close() }
            Action {
                glyph: 16; text: "Apply settings"; primary: true
                enabled: (testSetup.untimed || !setupMinutes.text || setupMinutes.minutes > 0)
                    && (!setupCount.text || setupCount.acceptableInput)
                onClicked: testSetup.apply()
            }
        }
    }

    Panel {
        id: scheduler
        title: "Plan your next test"
        width: Math.min(app.width - 40, 490)
        readonly property double scheduledTime: parseDate(planDate.text.trim(), planTime.text.trim())

        function parseDate(date, time) {
            const parts = /^(\d{4})-(\d{2})-(\d{2})$/.exec(date)
            const clock = /^(\d\d):(\d\d)$/.exec(time)
            if (!parts || !clock)
                return 0
            const timestamp = new Date(Number(parts[1]), Number(parts[2]) - 1, Number(parts[3]),
                                       Number(clock[1]), Number(clock[2]))
            return Qt.formatDateTime(timestamp, "yyyy-MM-dd HH:mm") === date + " " + time ? timestamp.getTime() : 0
        }

        function openPlanner() {
            const planned = app.savedSets.findIndex(set => set.setId === app.plannedTest?.setId)
            planSet.currentIndex = planned >= 0 ? planned + 1 : 0
            app.refreshPlan()
            const date = app.plannedTest ? new Date(app.plannedTest.time) : new Date(Date.now() + 3600000)
            planDate.text = Qt.formatDate(date, "yyyy-MM-dd")
            planTime.text = Qt.formatTime(date, "HH:mm")
            open()
        }

        body: ColumnLayout {
            spacing: 10
            Copy { text: "Test to schedule" }
            Select {
                id: planSet
                Layout.fillWidth: true
                model: ["Quick test"].concat(app.savedSets.map(set => set.name))
                Accessible.name: "Test to schedule"
            }
            RowLayout {
                Layout.fillWidth: true
                Field { id: planDate; Layout.fillWidth: true; placeholderText: "YYYY-MM-DD"; Accessible.name: "Test date" }
                Field { id: planTime; Layout.preferredWidth: 92; placeholderText: "HH:MM"; Accessible.name: "Test time in 24-hour format" }
            }
            Copy { Layout.fillWidth: true; text: "Use your local date and 24-hour time." }
            RowLayout {
                Layout.fillWidth: true
                Action {
                    visible: !!app.plannedTest
                    glyph: 7
                    text: "Clear plan"
                    onClicked: {
                        if (app.savePlan(null))
                            scheduler.close()
                    }
                }
                Item { Layout.fillWidth: true }
                Action { glyph: 23; text: "Cancel"; onClicked: scheduler.close() }
                Action {
                    glyph: 34
                    text: "Save plan"
                    primary: true
                    enabled: scheduler.scheduledTime > app.plannerTime
                    onClicked: {
                        if (scheduler.scheduledTime <= Date.now())
                            return
                        if (app.savePlan({time: scheduler.scheduledTime, name: planSet.currentText,
                                setId: app.savedSets[planSet.currentIndex - 1]?.setId || "", notified: false}))
                            scheduler.close()
                    }
                }
            }
        }
    }

    Panel {
        id: clocksPanel
        title: "Timer and stopwatch"
        width: Math.min(app.width - 36, 620)

        body: ColumnLayout {
            spacing: 14

            Card {
                Layout.fillWidth: true
                implicitHeight: timerContent.implicitHeight + 26

                ColumnLayout {
                    id: timerContent
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 13
                    spacing: 8

                    SectionTitle { text: "Countdown"; font.pixelSize: 20 }
                    Copy {
                        Layout.fillWidth: true
                        text: clocks.format(Math.ceil(clocks.timerRemaining / 1000), true)
                        wrapMode: Text.NoWrap
                        elide: Text.ElideLeft
                        font.family: "monospace"
                        font.pixelSize: 31
                        color: app.accent
                    }
                    Field {
                        id: timerInput
                        Layout.fillWidth: true
                        text: "10"
                        placeholderText: "Minutes or H:MM:SS"
                        readOnly: clocks.timerRunning
                        Accessible.name: "Countdown duration"
                        readonly property double seconds: clocks.parseDuration(text)
                        onAccepted: if (!clocks.timerRunning && seconds) clocks.startTimer(seconds)
                    }
                    Copy { Layout.fillWidth: true; text: "Enter minutes or hours:minutes:seconds, such as 1:30:00." }
                    RowLayout {
                        Action {
                            text: clocks.timerRunning ? "Pause" : clocks.timerRemaining > 0 ? "Resume" : "Start"
                            primary: true
                            enabled: clocks.timerRunning || clocks.timerRemaining > 0 || timerInput.seconds > 0
                            onClicked: {
                                if (clocks.timerRunning)
                                    clocks.pauseTimer()
                                else if (clocks.timerRemaining > 0)
                                    clocks.resumeTimer()
                                else
                                    clocks.startTimer(timerInput.seconds)
                            }
                        }
                        Action {
                            text: "Start new"
                            enabled: !clocks.timerRunning && timerInput.seconds > 0 && clocks.timerRemaining > 0
                            onClicked: clocks.startTimer(timerInput.seconds)
                        }
                        Action { glyph: 6; text: "Reset"; enabled: clocks.timerDuration > 0; onClicked: clocks.resetTimer() }
                    }
                }
            }

            Card {
                Layout.fillWidth: true
                implicitHeight: stopwatchContent.implicitHeight + 26

                ColumnLayout {
                    id: stopwatchContent
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 13
                    spacing: 8

                    SectionTitle { text: "Stopwatch"; font.pixelSize: 20 }
                    Copy {
                        Layout.fillWidth: true
                        text: clocks.format(Math.floor(clocks.stopwatchElapsed / 1000), true)
                              + "." + String(Math.floor(clocks.stopwatchElapsed / 100) % 10)
                        wrapMode: Text.NoWrap
                        elide: Text.ElideLeft
                        font.family: "monospace"
                        font.pixelSize: 31
                        color: app.accent
                    }
                    RowLayout {
                        Action {
                            text: clocks.stopwatchRunning ? "Pause" : clocks.stopwatchElapsed > 0 ? "Resume" : "Start"
                            primary: true
                            onClicked: clocks.toggleStopwatch()
                        }
                        Action {
                            glyph: 6
                            text: "Reset"
                            enabled: clocks.stopwatchRunning || clocks.stopwatchElapsed > 0
                            onClicked: clocks.resetStopwatch()
                        }
                    }
                }
            }

            Action { glyph: 16; text: "Done"; Layout.alignment: Qt.AlignRight; onClicked: clocksPanel.close() }
        }
    }

    DeferredPanel {
        id: resetHub
        sourceComponent: Panel {
            id: panel
            title: "Reset & restore"
            width: Math.min(app.width - 40, 506)

            body: ColumnLayout {
                spacing: 10
                Repeater {
                    model: [
                        { operation: "restart", glyph: 6, label: "Restart test", detail: "Same questions, empty answers, full time limit." },
                        { operation: "progress", glyph: 2, label: "Clear practice progress", detail: "Clear attempts and mastery. Keep questions and sets." },
                        { operation: "bank", glyph: 0, label: "Restore sample bank", detail: "Replace your bank with the included aptitude questions." },
                        { operation: "bankOnly", glyph: 7, label: "Clear only question bank", detail: "Remove questions from the bank. Keep saved sets and practice progress. Sets need matching questions in the bank to run." },
                        { operation: "empty", glyph: 7, label: "Clear all questions and progress", detail: "Empty the bank, sets, attempts, notes, and flashcards." }
                    ]
                    ColumnLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 4
                        Action {
                            Layout.fillWidth: true
                            glyph: modelData.glyph
                            leftAligned: true
                            destructive: modelData.operation === "empty" || modelData.operation === "bankOnly"
                            text: modelData.label
                            enabled: modelData.operation === "bankOnly" ? app.bank.length > 0 : modelData.operation !== "restart" || app.questions.length > 0 || !!app.pendingAttempt
                            onClicked: {
                                panel.close()
                                resetConfirmation.ask(modelData.operation)
                            }
                        }
                        Copy { Layout.fillWidth: true; text: modelData.detail; font.pixelSize: 12; leftPadding: 10 }
                    }
                }
                Action { glyph: 16; text: "Done"; Layout.alignment: Qt.AlignRight; onClicked: panel.close() }
            }
        }
    }

    Panel {
        id: resetConfirmation
        property string operation: ""
        width: Math.min(app.width - 40, 420)
        title: operation === "discard" ? "Discard the unfinished attempt?"
             : operation === "restart" ? "Restart this test?"
             : operation === "progress" ? "Clear practice progress?"
             : operation === "bankOnly" ? "Clear only the question bank?"
             : operation === "empty" ? "Clear all questions and progress?" : "Restore the sample bank?"
        modal: true
        closePolicy: Popup.CloseOnEscape
        footer: ConfirmationButtons { dialog: resetConfirmation; label: resetConfirmation.operation === "restart" ? "Restart" : "Reset" }

        function ask(kind) {
            operation = kind
            open()
        }

        body: Copy {
            text: resetConfirmation.operation === "discard" ? "Remove the checkpoint for this unfinished test."
                  : resetConfirmation.operation === "restart"
                  ? "Start the same questions again with an empty answer sheet and the full time limit."
                  : resetConfirmation.operation === "progress"
                    ? "Clear the current attempt, attempt history, and saved correct and wrong answers. Keep the question bank and saved sets."
                    : resetConfirmation.operation === "bankOnly"
                      ? "Remove all questions from the bank. Saved sets, attempts, and mastery will be kept."
                    : resetConfirmation.operation === "empty"
                      ? "Permanently remove all questions, including the sample questions, along with sets, notes, flashcards, and attempts."
                      : "Remove imported questions, saved sets, notes, flashcards, and all practice progress. Restore the included aptitude questions."
        }

        onAccepted: {
            if (operation === "restart")
                app.restartTest()
            else if (operation === "discard") {
                if (aiBackend.saveAttempt(""))
                    app.pendingAttempt = null
                else
                    app.notice = "Could not discard the checkpoint."
            } else
                app.resetData(operation)
        }
    }

    Panel {
        id: confirmation
        title: "Submit your test?"
        modal: true
        closePolicy: Popup.CloseOnEscape
        width: 360
        footer: ConfirmationButtons { destructive: false; dialog: confirmation; label: "Submit test" }
        onAccepted: app.submitExam()
        body: Copy {
            text: app.answered === app.questions.length
                  ? "All questions are answered. Submit to see your score."
                  : (app.questions.length - app.answered) + " questions are unanswered. Submit to see your score."
        }
    }
}
