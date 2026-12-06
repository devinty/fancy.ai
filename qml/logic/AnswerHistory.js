.pragma library
.import "Practice.js" as Practice

function empty() {
    return { correct: {}, wrong: {}, unresolved: {} }
}

function valid(archive) {
    const isRecordMap = records => records && typeof records === "object" && !Array.isArray(records)
    const validAttempts = entries => Array.isArray(entries) && entries.every(entry => entry && typeof entry === "object")
    return [archive?.correct, archive?.wrong].every(records =>
        isRecordMap(records)
        && Object.values(records).every(record => record?.question
            && typeof record.question.uid === "string" && typeof record.question.prompt === "string"
            && Array.isArray(record.question.choices) && Array.isArray(record.question.correct)
            && (record.selected == null || Array.isArray(record.selected)) && validAttempts(record.attempts)))
        && (archive.unresolved === undefined || (isRecordMap(archive.unresolved)
            && Object.values(archive.unresolved).every(validAttempts)))
}

function identity(question, hash, ignoreCase = false) {
    const clean = value => {
        const text = String(value ?? "").trim().replace(/\s+/g, " ")
        return ignoreCase ? text.toLowerCase() : text
    }
    return "answer:" + hash(JSON.stringify([
        clean(question.scenario), clean(question.prompt), question.type || "choice",
        (question.choices || []).map(clean).sort()
    ]))
}

function rekey(archive, key) {
    const next = empty()
    next.unresolved = archive.unresolved || {}
    for (const verdict of ["correct", "wrong"]) {
        for (const record of Object.values(archive[verdict])) {
            const id = key(record.question)
            const previous = next[verdict][id]
            next[verdict][id] = previous ? Object.assign({}, record, {
                seconds: previous.seconds + record.seconds,
                masteryRevision: Math.max(previous.masteryRevision || 0, record.masteryRevision || 0),
                attempts: previous.attempts.concat(record.attempts).sort((a, b) => (a.date || 0) - (b.date || 0))
            }) : record
        }
    }
    return next
}

function attemptKey(entry) {
    return entry.sessionId && Number.isInteger(entry.questionIndex)
        ? JSON.stringify([entry.sessionId, entry.questionIndex]) : ""
}

function legacyAttemptKey(entry) {
    return JSON.stringify([entry.sessionId, entry.date, entry.title, entry.selectedAnswerText, entry.correctAnswerText])
}

function mergeAttempts(previous, incoming, excluded = []) {
    const keys = new Set()
    const legacy = new Set()
    const responses = new Set()
    function remember(entry) {
        const key = attemptKey(entry)
        const response = legacyAttemptKey(entry)
        if (key)
            keys.add(key)
        else
            legacy.add(response)
        responses.add(response)
    }
    const retained = previous.slice()
    const added = []
    previous.concat(excluded).forEach(remember)
    for (const entry of incoming) {
        const key = attemptKey(entry)
        const response = legacyAttemptKey(entry)
        if (key ? keys.has(key) || legacy.has(response) : responses.has(response)) {
            if (typeof entry.flagged === "boolean") {
                const matches = retained.map((item, index) => ({item, index})).filter(({item}) => {
                    const existingKey = attemptKey(item)
                    return key && existingKey ? key === existingKey : response === legacyAttemptKey(item)
                })
                if (matches.length === 1 && typeof matches[0].item.flagged !== "boolean") {
                    const {item, index} = matches[0]
                    retained[index] = Object.assign({}, item, { flagged: entry.flagged })
                }
            }
            continue
        }
        remember(entry)
        added.push(entry)
    }
    const entries = retained.concat(added).sort((a, b) => (a.date || 0) - (b.date || 0))
    return { entries, added }
}

function merge(archive, incoming, key, mastery) {
    const next = { correct: Object.assign({}, archive.correct), wrong: Object.assign({}, archive.wrong),
                   unresolved: Object.assign({}, archive.unresolved) }
    for (const verdict of ["correct", "wrong"]) {
        const opposite = verdict === "correct" ? "wrong" : "correct"
        for (const record of Object.values(incoming[verdict])) {
            const id = key(record.question)
            const previous = next[verdict][id]
            const conflicts = archive[opposite][id]?.attempts || []
            const { entries, added } = mergeAttempts(previous?.attempts || [], record.attempts, conflicts)
            if (!previous && record.attempts.length && !added.length)
                continue
            const previousAttempts = previous?.attempts || []
            const previousDate = previousAttempts[previousAttempts.length - 1]?.date || 0
            const incomingDate = record.attempts[record.attempts.length - 1]?.date || 0
            const snapshot = !previous || (added.length && incomingDate >= previousDate) ? record : previous
            const revision = verdict === "correct" && (added.length || !record.attempts.length)
                ? mastery(record) : -1
            next[verdict][id] = {
                question: snapshot.question, selected: snapshot.selected ?? null, attempts: entries,
                seconds: (previous?.seconds || 0) + added.reduce((sum, entry) => sum + (entry.seconds || 0), 0),
                masteryRevision: Math.max(previous?.masteryRevision ?? -1, revision)
            }
        }
    }
    for (const id of Object.keys(incoming.unresolved || {})) {
        if (id === "__proto__")
            continue
        next.unresolved[id] = mergeAttempts(
            Object.prototype.hasOwnProperty.call(next.unresolved, id) ? next.unresolved[id] : [],
            incoming.unresolved[id]).entries
    }
    return next
}

function recover(archive, bank, key, oldUid) {
    if (!Object.keys(archive.unresolved || {}).length)
        return archive
    const next = {correct: archive.correct, wrong: Object.assign({}, archive.wrong),
                  unresolved: Object.assign({}, archive.unresolved)}
    let changed = false
    for (const question of bank) {
        for (const uid of new Set([question.uid, oldUid(question)])) {
            const attempts = next.unresolved[uid]
            if (!attempts)
                continue
            changed = true
            const id = key(question)
            const existing = next.wrong[id]
            next.wrong[id] = Object.assign({question, selected: null, seconds: 0}, existing, {
                attempts: mergeAttempts(existing?.attempts || [], attempts).entries
            })
            delete next.unresolved[uid]
        }
    }
    return changed ? next : archive
}

function add(records, id, question, selection, seconds, attempt, questionIndex, flagged) {
    const previous = records[id]
    const snapshot = Object.assign({}, question)
    delete snapshot.practiceRevision
    delete snapshot.selected
    delete snapshot.seconds
    delete snapshot.flagged
    delete snapshot.questionIndex
    const entry = {
        sessionId: attempt.sessionId, title: attempt.title, date: attempt.date, seconds, questionIndex, flagged,
        masteryRevision: question.practiceRevision || 0, selection,
        selectedAnswerText: selection ? Practice.answerText(question, selection) : null,
        correctAnswerText: !selection ? null : question.type === "descriptive"
            ? question.rubric || null : Practice.answerText(question, question.correct)
    }
    const attempts = previous?.attempts || []
    const newer = attempts.length && (attempts[attempts.length - 1].date || 0) > (entry.date || 0)
    records[id] = {
        question: newer ? previous.question : snapshot,
        selected: newer ? previous.selected : selection ?? null,
        seconds: (previous?.seconds || 0) + seconds,
        masteryRevision: Math.max(previous?.masteryRevision || 0, question.practiceRevision || 0),
        attempts: newer ? attempts.concat(entry).sort((a, b) => (a.date || 0) - (b.date || 0)) : attempts.concat(entry)
    }
}

function record(archive, questions, answers, timings, attempt, key, grades = {}, flags = [], answerChecks = []) {
    const next = { correct: Object.assign({}, archive.correct), wrong: Object.assign({}, archive.wrong),
                   unresolved: archive.unresolved || {} }
    questions.forEach((question, index) => {
        const selection = answers[index] || []
        const checkedBlank = !selection.length && answerChecks[index]
        if (!checkedBlank && (!selection.length || (!Practice.keyed(question) && !grades[index])))
            return
        const verdict = Practice.result(question, selection, grades[index], answerChecks[index])
        if (verdict !== "correct" && verdict !== "wrong")
            return
        const records = next[verdict]
        add(records, key(question), question, selection, Math.round((timings[index] || 0) / 1000),
            attempt, index, flags[index])
    })
    return next
}

function regrade(archive, question, selection, timing, attempt, key, index, previous, verdict, flagged) {
    const next = {correct: Object.assign({}, archive.correct), wrong: Object.assign({}, archive.wrong),
                  unresolved: archive.unresolved || {}}
    const id = key(question)
    const record = previous ? next[previous][id] : null
    if (record) {
        const selectedText = Practice.answerText(question, selection)
        const target = record.attempts.findIndex(entry => entry.sessionId === attempt.sessionId
            && (entry.questionIndex == null ? entry.selectedAnswerText === selectedText : entry.questionIndex === index))
        if (target >= 0) {
            const attempts = record.attempts.filter((_, row) => row !== target)
            if (!attempts.length) {
                delete next[previous][id]
            } else {
                const latest = attempts[attempts.length - 1]
                next[previous][id] = Object.assign({}, record, {
                    attempts, selected: latest.selection ?? (latest.selectedAnswerText == null ? null : [latest.selectedAnswerText]),
                    seconds: attempts.reduce((sum, entry) => sum + (entry.seconds || 0), 0),
                    masteryRevision: attempts.reduce((revision, entry) =>
                        Math.max(revision, entry.masteryRevision ?? record.masteryRevision ?? 0), 0)
                })
            }
        }
    }
    add(next[verdict], id, question, selection, Math.round((timing || 0) / 1000), attempt, index, flagged)
    return next
}

function migrate(bank, review, reviewedSessionId, latestWrong, history, legacyMastered, legacyKey, key, revision, savedReviews = {}) {
    const archive = empty()
    const known = new Map(bank.map(question => [question.uid, question]))
    const reviewedQuestions = review?.questions || []
    const reviewed = new Map(reviewedQuestions.map((question, index) => [question.uid, {
        question, selected: review.answers?.[index], index, flagged: review.flags?.[index]
    }]))
    for (const question of reviewedQuestions)
        known.set(question.uid, question)
    const latest = new Map(latestWrong.map(question => [question.uid, question]))
    for (const question of latestWrong)
        known.set(question.uid, question)
    const candidates = new Map()
    for (const question of known.values()) {
        const id = legacyKey(question)
        if (!candidates.has(id))
            candidates.set(id, new Map())
        candidates.get(id).set(key(question), question)
    }
    for (const [id, matches] of candidates) {
        if (matches.size !== 1)
            continue
        const [identity, question] = matches.entries().next().value
        if (!legacyMastered[id] && !legacyMastered[question.uid])
            continue
        archive.correct[identity] = { question, selected: null, seconds: 0, masteryRevision: revision(question), attempts: [] }
    }
    const attempts = history.length ? history.slice().reverse() : latestWrong.length
        ? [{ wrongIds: latestWrong.map(question => question.uid) }] : []
    const newest = attempts[attempts.length - 1]
    const snapshotOwner = newest && (!newest.wrongIds || latestWrong.every(item => newest.wrongIds.includes(item.uid)))
        ? newest : attempts.find(attempt => attempt.sessionId === reviewedSessionId)
    for (const attempt of attempts) {
        const fullReview = savedReviews[attempt.sessionId]
        if (Array.isArray(fullReview?.questions) && Array.isArray(fullReview.answers)) {
            const recovered = record(archive, fullReview.questions, fullReview.answers, fullReview.timeByQuestion || [],
                attempt, key, fullReview.grades || {}, fullReview.flags || [], fullReview.answerChecks || [])
            archive.correct = recovered.correct
            archive.wrong = recovered.wrong
            continue
        }
        const ids = new Set(attempt.wrongIds || [])
        if (attempt === snapshotOwner)
            latest.forEach((_, uid) => ids.add(uid))
        for (const uid of ids) {
            const snapshot = attempt === snapshotOwner ? latest.get(uid) : undefined
            const original = reviewedSessionId && attempt.sessionId === reviewedSessionId ? reviewed.get(uid) : undefined
            const item = snapshot || original?.question || known.get(uid)
            if (item) {
                add(archive.wrong, key(item), item, snapshot?.selected ?? original?.selected ?? null,
                    snapshot?.seconds || 0, attempt, snapshot?.questionIndex ?? original?.index,
                    snapshot?.flagged ?? original?.flagged)
            } else {
                archive.unresolved[uid] = (archive.unresolved[uid] || []).concat({
                    sessionId: attempt.sessionId, title: attempt.title, date: attempt.date, seconds: 0,
                    selectedAnswerText: null, correctAnswerText: null
                })
            }
        }
    }
    return archive
}

function wrongQuestions(archive) {
    return Object.values(archive.wrong).map(record => Object.assign({}, record.question, {
        selected: record.selected, seconds: record.seconds, misses: record.attempts.length,
        wrongAttempts: record.attempts
    }))
}

function bankScore(bank, archive, history, key) {
    if (!Object.keys(archive.correct).length && !Object.keys(archive.wrong).length)
        return { correct: 0, answered: 0, percent: null }
    const sessionOrder = new Map(history.map((attempt, index) => [attempt.sessionId, history.length - index]))
    function latest(record) {
        return (record?.attempts || []).reduce((best, entry) =>
            !best || compare(entry, best) > 0 ? entry : best, null)
    }
    function compare(first, second) {
        const dateDifference = (first?.date || 0) - (second?.date || 0)
        const orderDifference = (sessionOrder.get(first?.sessionId) || 0) - (sessionOrder.get(second?.sessionId) || 0)
        const questionDifference = first?.sessionId && first.sessionId === second?.sessionId
            ? (first.questionIndex ?? -1) - (second.questionIndex ?? -1) : 0
        return dateDifference || orderDifference || questionDifference
    }
    let correct = 0
    let answered = 0
    for (const id of new Set(bank.map(key))) {
        const passed = archive.correct[id]
        const failed = archive.wrong[id]
        if (!passed && !failed)
            continue
        ++answered
        if (passed && (!failed || compare(latest(passed), latest(failed)) > 0))
            ++correct
    }
    return { correct, answered, percent: answered ? Math.round(100 * correct / answered) : null }
}
