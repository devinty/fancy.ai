.pragma library

function field(object, ...names) {
    const keys = Object.keys(object)
    for (const name of names) {
        const key = keys.find(candidate => candidate.toLowerCase().replace(/[^a-z0-9]/g, "") === name)
        if (key !== undefined)
            return object[key]
    }
    return undefined
}

function display(value) {
    // Metadata can be wrapped in objects, but deeply nested wrappers are malformed.
    for (let depth = 0; depth < 32; ++depth) {
        if (typeof value === "string" || typeof value === "number" || typeof value === "boolean")
            return String(value).trim()
        if (!value || typeof value !== "object" || Array.isArray(value))
            break
        value = field(value, "text", "value", "label", "title", "answer", "content", "html")
    }
    return ""
}

function answerIndex(answer, entries, choices, indexed, dictionary, textOnly) {
    const text = display(answer)
    if (!text)
        return -1
    if (indexed && /^\d+$/.test(text))
        return Number(text)

    const value = text.toLowerCase()
    const named = entries.map(entry => entry[1] && typeof entry[1] === "object"
        ? display(field(entry[1], "id", "key")) : "")
    const labels = textOnly ? [choices] : dictionary ? [entries.map(entry => entry[0]), named, choices] : [named, choices]
    for (const group of labels) {
        const match = group.indexOf(text)
        if (match >= 0)
            return group.lastIndexOf(text) === match ? match : -2
    }
    for (const group of labels) {
        const folded = group.map(label => label.toLowerCase())
        const match = folded.indexOf(value)
        if (match >= 0)
            return folded.lastIndexOf(value) === match ? match : -2
    }
    if (!textOnly && !dictionary && /^[a-z]$/.test(value))
        return value.charCodeAt(0) - 97
    return !textOnly && typeof answer === "number" && !dictionary ? answer : -1
}

function correctChoices(node, raw, entries, choices) {
    const indices = field(node, "correctindices", "correctindexes", "answerindices",
                          "correctindex", "answerindex", "correctoptionindex")
    const canonical = field(node, "correct")
    const keyed = field(node, "correctanswers", "correctanswer", "answer", "key", "correctoption", "solution")
    const text = field(node, "correctanswertext", "correctanswertexts")
    const candidates = [[indices, true], [canonical, true], [keyed, false], [text, false, true]]
    for (const [source, indexed, textOnly] of candidates) {
        const values = Array.isArray(source) ? source : [source]
        if (!values.length || source === undefined || source === null)
            continue
        const mapped = []
        const dictionary = !Array.isArray(raw)
        for (const value of values) {
            const direct = answerIndex(value, entries, choices, indexed, dictionary, textOnly)
            if (direct >= 0) {
                mapped.push(direct)
                continue
            }
            if (direct === -2) {
                mapped.push(-1)
                break
            }
            // Try a literal answer first so delimiters inside option text stay intact.
            const parts = display(value).split(/\s*(?:[,;|&+]|\band\b)\s*/i)
            for (const part of parts)
                mapped.push(answerIndex(part, entries, choices, indexed, dictionary, textOnly))
        }
        if (mapped.every(index => Number.isInteger(index) && index >= 0 && index < choices.length))
            return Array.from(new Set(mapped)).sort((a, b) => a - b)
    }
    return entries.map((entry, index) => entry[1] && typeof entry[1] === "object"
                      && field(entry[1], "correct", "iscorrect") === true ? index : -1)
                  .filter(index => index >= 0)
}

function csvRecords(source) {
    const rows = []
    let row = [], value = "", quoted = false, closed = false
    for (let i = 0; i < source.length; ++i) {
        const char = source[i]
        if (quoted) {
            if (char === '"' && source[i + 1] === '"') {
                value += '"'
                ++i
            } else if (char === '"') {
                quoted = false
                closed = true
            } else {
                value += char
            }
        } else if (char === "," || char === "\n" || char === "\r") {
            row.push(value)
            value = ""
            closed = false
            if (char !== ",") {
                if (char === "\r" && source[i + 1] === "\n")
                    ++i
                if (row.some(cell => cell.trim()))
                    rows.push(row)
                row = []
            }
        } else if (char === '"' && !value && !closed) {
            quoted = true
        } else if (closed || char === '"') {
            return null
        } else {
            value += char
        }
    }
    if (quoted)
        return null
    row.push(value)
    if (row.some(cell => cell.trim()))
        rows.push(row)
    const headers = rows.shift() || []
    const names = headers.map(name => name.trim().toLowerCase().replace(/[^a-z0-9]/g, ""))
    const promptFields = ["text", "question", "prompt", "stem", "statement", "questiontext", "questionbody"]
    const structuredFields = ["options", "choices", "alternatives", "answers", "responses", "answerchoices",
        "answeroptions", "answer", "correct", "correctanswer", "correctanswers", "correctindices",
        "correctindexes", "answerindices", "correctindex", "answerindex", "correctoptionindex",
        "correctanswertext", "correctanswertexts", "key", "correctoption", "solution"]
    if (new Set(names).size !== names.length || !names.some(name => promptFields.includes(name))
            || !names.some(name => structuredFields.includes(name) || name === "type" || name === "questiontype")
            || rows.some(fields => fields.length !== names.length))
        return null
    return rows.map(fields => {
        const record = Object.create(null)
        names.forEach((name, index) => {
            let cell = fields[index]
            if (structuredFields.includes(name)) {
                try { cell = JSON.parse(cell) } catch (error) { /* Keep plain text fields. */ }
            }
            record[name] = cell
        })
        return record
    })
}

function tagList(value) {
    const items = Array.isArray(value) ? value : display(value).split(/[,;]/)
    return Array.from(new Set(items.map(display).filter(Boolean)))
}

var difficultyLevels = ["Very Easy", "Easy", "Medium", "Hard", "Very Hard"]

function tagKey(value) {
    const tag = display(value).toLowerCase().replace(/[-_]+/g, " ").replace(/\s+/g, " ")
    return tag
}

function reuseTags(value, index, remember = false) {
    const tags = new Map()
    for (const tag of tagList(value)) {
        const key = tagKey(tag)
        if (tags.has(key))
            continue
        const preferred = index.get(key) || tag
        tags.set(key, preferred)
        if (remember && !index.has(key))
            index.set(key, preferred)
    }
    return Array.from(tags.values())
}

function existingTagIndex(questions) {
    const index = new Map()
    for (const question of questions)
        reuseTags(question.tags, index, true)
    return index
}

function tagHints(question, index) {
    const text = [question.prompt, question.topic, question.section, question.explanation].map(display).join(" ")
    const words = new Set(text.toLowerCase().match(/[a-z0-9]+/g)?.map(tagKey) || [])
    const related = []
    for (const [key, tag] of index) {
        if (key.split(" ").every(word => words.has(word))) {
            related.push(tag)
            if (related.length === 32)
                break
        }
    }
    return related
}

var metadataFields = ["section", "topic", "difficulty", "tags"]

function isMissingField(question, field) {
    if (field === "choices")
        return (!question.type || question.type === "choice") && (question.choices.length < 2 || question.choices.some(choice => !choice))
    if (field === "tags")
        return !question.tags?.length
    if (field === "answer")
        return question.type !== "descriptive" && (!question.correct?.length
            || (question.choices?.length && question.correct.some(index =>
                !Number.isInteger(index) || index < 0 || index >= question.choices.length || !question.choices[index])))

    if (field === "difficulty")
        return !difficultyName(question.difficulty)
    const value = display(question[field]).toLowerCase()
    return !value || (field === "section" && value === "imported questions")
            || (field === "topic" && value === display(question.section).toLowerCase())
            || ((field === "section" || field === "topic") && value === display(question.exam).toLowerCase())
            || (metadataFields.includes(field) && ["unknown", "n/a", "unspecified", "unassigned", "uncategorized", "unclassified", "not specified", "none", "-"].includes(value))
}

function missingMetadata(question) {
    return metadataFields.filter(field => isMissingField(question, field))
}

function missingFields(question) {
    return ["choices", "answer", "exam", "explanation"].concat(metadataFields)
        .filter(field => isMissingField(question, field))
}

function difficultyName(value) {
    const candidate = value && typeof value === "object" && !Array.isArray(value)
        ? field(value, "level", "difficulty", "rating", "label", "value") : value
    const text = display(candidate).toLowerCase().replace(/[.!]$/, "").trim()
    if (/^(very easy|very basic|trivial)( difficulty)?$/.test(text))
        return "Very Easy"
    if (/^(very hard|very difficult|expert)( difficulty)?$/.test(text))
        return "Very Hard"
    if (/^(easy|beginner|basic|introductory)( difficulty)?$/.test(text))
        return "Easy"
    if (/^(medium|moderate|intermediate)( difficulty)?$/.test(text))
        return "Medium"
    if (/^(hard|difficult|advanced)( difficulty)?$/.test(text))
        return "Hard"
    return ""
}

function classificationGuide(questions) {
    const byExam = new Map()
    for (const question of questions) {
        const exam = display(question.exam).toLowerCase()
        if (!exam)
            continue
        if (!byExam.has(exam))
            byExam.set(exam, {sections: new Set(), topics: new Set()})
        const guide = byExam.get(exam)
        if (guide.sections.size < 16 && !isMissingField(question, "section"))
            guide.sections.add(display(question.section).slice(0, 100))
        if (guide.topics.size < 24 && !isMissingField(question, "topic"))
            guide.topics.add(display(question.topic).slice(0, 100))
    }
    return byExam
}

function classificationHints(question, guides) {
    const guide = guides.get(display(question.exam).toLowerCase())
    if (!guide)
        return undefined
    return {sections: Array.from(guide.sections), topics: Array.from(guide.topics)}
}

function fillMissing(question, draft) {
    const updated = Object.assign({}, question)
    for (const key of missingFields(question)) {
        if (key === "choices") {
            const proposed = draft.choices
            const current = question.choices
            if (Array.isArray(proposed) && proposed.length >= Math.max(2, current.length)
                    && (current.length < 2 || proposed.length === current.length)) {
                const choices = proposed.map((option, index) => current[index] || display(option))
                if (choices.every(Boolean) && new Set(choices.map(choice => choice.toLowerCase())).size === choices.length) {
                    updated.choices = choices
                    if (question.sourceAnswer) {
                        const labels = question.sourceChoiceLabels
                        const entries = choices.map((choice, index) => [labels?.[index] || "@" + index, choice])
                        updated.correct = correctChoices(question.sourceAnswer, labels?.length ? {} : choices, entries, choices)
                        if (updated.correct.length) {
                            delete updated.sourceAnswer
                            delete updated.sourceChoiceLabels
                        }
                    }
                }
            }
        } else if (key === "tags") {
            const tags = tagList(draft.tags)
            if (tags.length)
                updated.tags = tags
        } else if (key === "answer" && isMissingField(updated, "answer") && draft.answer?.length) {
            if (isMissingField(updated, "choices"))
                continue
            const source = Object.assign({}, updated, { correct: undefined,
                answer: Array.isArray(draft.answer) ? draft.answer
                    : updated.choices.length ? draft.answer : draft.answer.split("|").map(value => value.trim()) })
            const parsed = normalize(JSON.stringify(source))
            if (!parsed.questions[0]?.correct.length)
                return { error: "The answer does not match this question type or its choices." }
            updated.correct = parsed.questions[0].correct
        } else if (key !== "answer") {
            const value = key === "difficulty" ? difficultyName(draft[key]) : display(draft[key])
            const other = key === "topic" ? updated.section : key === "section" ? updated.topic : ""
            if (value && !isMissingField(Object.assign({}, updated, { [key]: value }), key)
                    && (!other || value.toLowerCase() !== display(other).toLowerCase()))
                updated[key] = value
        }
    }
    return { question: updated }
}

function parseSuggestion(response) {
    const text = response.trim()
    try {
        return JSON.parse(text)
    } catch (error) {
        const start = text.indexOf("{")
        const end = text.lastIndexOf("}")
        if (start >= 0 && end > start)
            return JSON.parse(text.slice(start, end + 1))
        throw error
    }
}

function suggestionDraft(data, question, tagIndex) {
    if (!data || typeof data !== "object" || Array.isArray(data))
        throw new Error("Invalid field suggestion")
    const nested = field(data, "metadata", "classification", "fields", "suggestion")
    const values = nested && typeof nested === "object" && !Array.isArray(nested)
        ? Object.assign({}, nested, data) : data
    const answerValue = field(values, "answer", "correctanswers", "correctanswer")
    const answer = Array.isArray(answerValue) ? answerValue.map(display) : [display(answerValue)]
    return { answer: answer.filter(Boolean).join(question.choices.length || !question.type || question.type === "choice" ? ", " : " | "),
             answerValues: Array.isArray(answerValue) ? answer.filter(Boolean) : undefined,
             choices: field(values, "choices", "options"),
             exam: display(field(values, "exam", "examname")), topic: display(field(values, "topic", "subtopic", "specifictopic", "subject")),
             explanation: display(field(values, "explanation", "rationale")),
             tags: reuseTags(field(values, "tags", "keywords"), tagIndex || new Map()), section: display(field(values, "section", "category", "domain", "module")),
             difficulty: difficultyName(field(values, "difficulty", "difficultylevel", "level")) }
}

function recoverSourceAnswer(question) {
    if (!question.choices.length || isMissingField(question, "choices") || !isMissingField(question, "answer"))
        return null
    const raw = question.sourceAnswer?.answer ?? question.sourceAnswer?.correct ?? question.correct
    const values = (Array.isArray(raw) ? raw : [raw]).map(value =>
        display(value).replace(/\s+is (?:the )?(?:correct )?answer(?: here)?\s*[.!…]*$/i, "").trim())
    if (!values.length || values.some(value => !value))
        return null
    const choices = question.choices
    const answer = correctChoices({answer: values}, choices, Object.entries(choices), choices)
    return answer.length ? answer : null
}

function explicitExplanationAnswer(question) {
    if (!isMissingField(question, "answer") || isMissingField(question, "choices") || !question.choices.length)
        return null
    const match = question.explanation?.match(/(?:^|\n)\s*(?:the\s+)?correct answers?\s*(?::|are\b|is\b)\s*(.+)/i)
    if (!match)
        return null
    const raw = match[1].trim()
    const exact = correctChoices({answer: raw}, question.choices, Object.entries(question.choices), question.choices)
    if (exact.length)
        return exact
    const keys = raw.match(/^([A-Z](?:\s*(?:,|&|and)\s*[A-Z])*)[.!]?$/i)
    if (!keys)
        return null
    const parsed = correctChoices({answer: keys[1]}, question.choices, Object.entries(question.choices), question.choices)
    return parsed.length ? parsed : null
}

function checkSuggestion(question, data, missing, verifyExisting = true, tagIndex) {
    if (isMissingField(question, "answer") && question.correct.length)
        question = Object.assign({}, question, {correct: []})
    const draft = suggestionDraft(data, question, tagIndex)
    const fields = {}
    for (const key of missing) {
        if (key !== "answer")
            fields[key] = draft[key]
    }
    const updated = fillMissing(question, fields).question
    if (question.type === "descriptive")
        return { question: updated, status: "manual" }

    if (updated.correct.length && !question.correct.length)
        return {question: updated, status: "filled"}
    if (isMissingField(updated, "choices") || (!missing.includes("answer") && !verifyExisting)
            || (question.correct.length && !verifyExisting))
        return {question: updated, status: "unverified"}

    const status = display(data.answerStatus).toLowerCase()
    if (question.correct.length && status === "correct")
        return { question: updated, status: "confirmed" }
    if (!draft.answer || (question.correct.length && status !== "incorrect")
            || (!question.correct.length && status === "uncertain"))
        return { question: updated, status: "unverified" }

    const parsed = fillMissing(Object.assign({}, updated, { correct: [] }), { answer: draft.answerValues || draft.answer })
    const answer = parsed.question?.correct
    if (!answer?.length)
        return { question: updated, status: "unverified" }
    if (question.correct.length && JSON.stringify(answer) === JSON.stringify(question.correct))
        return { question: updated, status: "unverified" }

    updated.correct = answer
    if (question.correct.length)
        updated.explanation = draft.explanation || question.explanation
    return { question: updated, status: question.correct.length ? "corrected" : "filled" }
}

function normalize(source) {
    const invalid = error => ({ questions: [], skipped: 0, unkeyed: 0, error })
    if (typeof source !== "string" || source.includes("\u0000"))
        return invalid("The input must be text without null characters.")
    const clean = source.trim().replace(/^```(?:json)?\s*/i, "").replace(/\s*```$/, "")
    let root
    try {
        root = JSON.parse(clean)
    } catch (error) {
        try {
            root = clean.split(/\r?\n/).filter(line => line.trim()).map(line => JSON.parse(line))
        } catch (lineError) {
            root = csvRecords(clean)
            if (!root)
                return { questions: [], skipped: 0, unkeyed: 0, error: "No valid JSON, JSON Lines, or question CSV found." }
        }
    }

    const questions = []
    let skipped = 0
    let unkeyed = 0
    const pending = [{ node: root, section: "Imported questions", scenario: "", exam: "", depth: 0 }]
    while (pending.length) {
        const { node, section, scenario, exam, depth } = pending.pop()
        if (depth > 128)
            return invalid("The question file contains more than 128 nested levels.")
        if (!node || typeof node !== "object") {
            ++skipped
            continue
        }
        const prompt = display(field(node, "prompt", "question", "questiontext", "questionbody", "stem", "statement", "text"))
        const raw = field(node, "choices", "options", "alternatives", "answers", "responses", "answerchoices", "answeroptions")
        const group = display(field(node, "section", "category", "subject")) || section
        const context = display(field(node, "scenario", "passage", "context", "casestudy", "stimulus")) || scenario
        const examName = display(field(node, "exam", "examname", "testname")) || exam
        const type = display(field(node, "type", "questiontype")).toLowerCase().replace(/[^a-z0-9]/g, "")
        const responseType = ["numerical", "numeric", "number"].includes(type) ? "numerical"
                           : ["fill", "fillblank", "fillintheblank"].includes(type) ? "fill"
                           : ["descriptive", "essay"].includes(type) ? "descriptive" : "choice"
        const details = {
            prompt, section: group, scenario: context, type: responseType,
            sourceId: display(field(node, "sourceid", "questionid", "id")),
            topic: display(field(node, "topic")),
            exam: examName,
            tags: tagList(field(node, "tags", "tag", "keywords")),
            hint: display(field(node, "hint", "clue")),
            difficulty: difficultyName(field(node, "difficulty", "difficultylevel", "level")),
            takeaways: display(field(node, "takeaways", "keytakeaways", "learningpoints")),
            references: tagList(field(node, "references", "sources", "links")),
            explanation: display(field(node, "explanation", "rationale", "feedback"))
        }
        const negativeMark = field(node, "negativemark")
        if (negativeMark !== undefined && negativeMark !== null && String(negativeMark).trim()
            && Number.isFinite(Number(negativeMark)) && Number(negativeMark) >= 0)
            details.negativeMark = Number(negativeMark)
        if (prompt && responseType !== "choice") {
            const answer = field(node, "correct", "answer", "correctanswer", "solution")
            const accepted = (Array.isArray(answer) ? answer : [answer]).map(display).filter(Boolean)
            const correct = responseType === "numerical" ? accepted.filter(value => isFinite(Number(value)))
                          : responseType === "descriptive" ? [] : accepted
            const tolerance = Number(field(node, "tolerance") ?? 0.000001)
            if (!correct.length && responseType !== "descriptive")
                ++unkeyed
            questions.push(Object.assign(details, { choices: [], correct,
                rubric: responseType === "descriptive" ? display(field(node, "rubric")) || accepted.join("\n") : "",
                tolerance: isFinite(tolerance) && tolerance >= 0 ? tolerance : 0.000001 }))
            continue
        }
        if (prompt && type === "truefalse" && (!raw || !Object.keys(raw).length)) {
            const correct = correctChoices(node, ["True", "False"], [["0", "True"], ["1", "False"]], ["True", "False"])
            if (!correct.length)
                ++unkeyed
            questions.push(Object.assign(details, { choices: ["True", "False"], correct }))
            continue
        }
        if (prompt && (raw != null || field(node, "prompt", "question", "questiontext", "questionbody", "stem", "statement") != null
                || !Object.values(node).some(value => value && typeof value === "object"))) {
            const entries = raw && typeof raw === "object" ? Object.entries(raw) : []
            const choices = entries.map(entry => display(entry[1]))
            const incomplete = choices.length < 2 || choices.some(choice => !choice)
            const correct = incomplete ? [] : correctChoices(node, raw, entries, choices)
            if (!correct.length)
                ++unkeyed
            const sourceAnswer = {
                correctIndices: field(node, "correctindices", "correctindexes", "answerindices", "correctindex", "answerindex", "correctoptionindex"),
                correct: field(node, "correct"),
                answer: field(node, "correctanswers", "correctanswer", "answer", "key", "correctoption", "solution"),
                correctAnswerText: field(node, "correctanswertext", "correctanswertexts")
            }
            const pendingAnswer = Object.values(sourceAnswer).some(value => value != null && (!Array.isArray(value) || value.length))
                ? sourceAnswer : field(node, "sourceanswer")
            if (!correct.length)
                details.sourceAnswer = pendingAnswer
            if (incomplete) {
                details.sourceChoiceLabels = Array.isArray(raw) ? field(node, "sourcechoicelabels") : entries.map(entry => entry[0])
            }
            questions.push(Object.assign(details, { choices, correct }))
            continue
        }
        const explicitQuestions = field(node, "questions")
        const children = Array.isArray(node) ? node : Array.isArray(explicitQuestions) ? explicitQuestions
            : Object.values(node).filter(child => child && typeof child === "object")
        if (!children.length && !Array.isArray(node))
            ++skipped
        for (let i = children.length - 1; i >= 0; --i)
            pending.push({ node: children[i], section: group, scenario: context, exam: examName, depth: depth + 1 })
    }
    return { questions, skipped, unkeyed, error: questions.length ? "" : "No supported questions found." }
}
