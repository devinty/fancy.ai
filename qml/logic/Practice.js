.pragma library
.import "Import.js" as QuestionImport

function keyed(question) {
    return question.correct.length > 0 && (!question.choices.length || question.correct.every(index =>
        Number.isInteger(index) && index >= 0 && index < question.choices.length && !!question.choices[index]))
}

function eligible(question) {
    return keyed(question) || question.type === "descriptive"
}

function answerText(question, selection) {
    return question.choices.length ? selection.map(index => question.choices[index]).join(" · ")
                                   : selection.join(" · ")
}

function matches(selection, question) {
    if (!selection.length || !keyed(question))
        return false
    if (question.type === "fill")
        return question.correct.some(answer => answer.trim().toLowerCase() === selection[0].trim().toLowerCase())
    if (question.type === "numerical")
        return isFinite(Number(selection[0])) && question.correct.some(answer =>
            Math.abs(Number(answer) - Number(selection[0])) <= question.tolerance)

    return selection.length === question.correct.length
            && question.correct.every(index => selection.includes(index))
}

function choose(questions, limit, shuffle) {
    const pool = questions.slice()
    if (shuffle) {
        for (let i = pool.length - 1; i > 0; --i) {
            const j = Math.floor(Math.random() * (i + 1))
            const item = pool[i]
            pool[i] = pool[j]
            pool[j] = item
        }
    }
    return pool.slice(0, limit)
}

function chooseMixed(questions, limit, shuffle) {
    if (limit < 2)
        return []
    const ordered = choose(questions, questions.length, shuffle)
    const single = ordered.find(question => question.choices.length && question.correct.length === 1)
    const multi = ordered.find(question => question.choices.length && question.correct.length > 1)
    if (!single || !multi)
        return []
    const picked = [single, multi].concat(ordered.filter(question => question !== single && question !== multi)
                                                 .slice(0, limit - 2))
    const selected = new Set(picked)
    return ordered.filter(question => selected.has(question))
}

function fieldValues(questions, field) {
    return Array.from(new Set(questions.map(question => question[field]).filter(Boolean))).sort()
}

var questionOrderLabels = ["Default order", "Difficulty (easy first)", "Difficulty (hard first)", "Question text (A–Z)"]
var questionOrderKeys = ["default", "difficulty-asc", "difficulty-desc", "alphabetical"]

function orderQuestions(questions, order) {
    switch (order) {
    case "alphabetical":
        return questions.map(question => ({
            question,
            text: (question.prompt || "").trim().toLocaleLowerCase()
        })).sort((a, b) => {
            if (!a.text || !b.text)
                return Number(!a.text) - Number(!b.text)
            return a.text.localeCompare(b.text)
        }).map(entry => entry.question)
    case "difficulty-asc":
    case "difficulty-desc":
        return sortByDifficulty(questions, order === "difficulty-desc")
    default:
        return questions
    }
}

function sortByDifficulty(questions, hardestFirst) {
    const levels = QuestionImport.difficultyLevels
    return questions.map(question => ({
        question,
        rank: levels.indexOf(QuestionImport.difficultyName(question.difficulty))
    })).sort((a, b) => {
        if (a.rank < 0 || b.rank < 0)
            return Number(a.rank < 0) - Number(b.rank < 0)
        return hardestFirst ? b.rank - a.rank : a.rank - b.rank
    }).map(entry => entry.question)
}

function tagValues(questions) {
    const tags = new Map()
    for (const item of questions) {
        for (const tag of item.tags || []) {
            if (!tags.has(tag.toLowerCase()))
                tags.set(tag.toLowerCase(), tag)
        }
    }
    return Array.from(tags.values()).sort()
}

function choiceCounts(questions) {
    return { single: questions.filter(question => question.choices.length && question.correct.length === 1).length,
             multi: questions.filter(question => question.choices.length && question.correct.length > 1).length }
}

function previewSet(questions, count, mixed, seed) {
    const ordered = questions.slice()
    if (seed !== null) {
        for (let i = ordered.length - 1; i > 0; --i) {
            seed = (seed * 16807) % 2147483647 || 1
            const j = seed % (i + 1)
            const item = ordered[i]
            ordered[i] = ordered[j]
            ordered[j] = item
        }
    }
    if (!mixed)
        return ordered.slice(0, count)

    const single = ordered.find(question => question.choices.length && question.correct.length === 1)
    const multi = ordered.find(question => question.choices.length && question.correct.length > 1)
    if (count < 2 || !single || !multi)
        return []
    const selected = new Set([single, multi])
    for (const question of ordered) {
        if (selected.size >= count)
            break
        selected.add(question)
    }
    return ordered.filter(question => selected.has(question))
}

function result(question, selection, grade, checked = false) {
    if (!selection.length)
        return checked ? "wrong" : "blank"
    if (question.type === "descriptive")
        return grade === "correct" || grade === "wrong" ? grade : "pending"
    return matches(selection, question) ? "correct" : "wrong"
}

function incorrectPenalty(question, marking) {
    return Number.isFinite(question.negativeMark) && question.negativeMark >= 0
        ? question.negativeMark : marking?.wrong ?? 0
}

function summarize(questions, answers, seconds, title, marking, grades = {}, answerChecks = []) {
    marking = marking || { correct: 1, wrong: 0, blank: 0 }
    const groups = new Map()
    let correct = 0
    let wrong = 0
    let blank = 0
    let pending = 0
    let gradable = 0
    let penalty = 0
    questions.forEach((item, index) => {
        const state = result(item, answers[index] || [], grades[index], answerChecks[index])
        if (!groups.has(item.section))
            groups.set(item.section, { name: item.section, correct: 0, total: 0 })
        const section = groups.get(item.section)
        if (item.type === "descriptive" && (state === "pending" || state === "blank")) {
            if (state === "pending")
                ++pending
            else
                ++blank
            return
        }
        ++gradable
        ++section.total
        if (state === "correct") {
            ++section.correct
            ++correct
        } else if (state === "wrong") {
            ++wrong
            penalty += incorrectPenalty(item, marking)
        } else {
            ++blank
        }
    })
    const scoredBlank = gradable - correct - wrong
    const points = correct * marking.correct - penalty + scoredBlank * marking.blank
    return { title, correct, wrong, blank, pending, seconds, total: questions.length, gradable,
             points, penalty, maxPoints: gradable * marking.correct, date: Date.now(),
             sections: Array.from(groups.values()).filter(group => group.total) }
}
