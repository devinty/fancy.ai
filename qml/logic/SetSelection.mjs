export function orderQuestions(questions, order, difficultyRank) {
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
        return sortByDifficulty(questions, order === "difficulty-desc", difficultyRank)
    default:
        return questions
    }
}

function sortByDifficulty(questions, hardestFirst, difficultyRank) {
    return questions.map(question => ({
        question,
        rank: difficultyRank(question)
    })).sort((a, b) => {
        if (a.rank < 0 || b.rank < 0)
            return Number(a.rank < 0) - Number(b.rank < 0)
        return hardestFirst ? b.rank - a.rank : a.rank - b.rank
    }).map(entry => entry.question)
}

function answerKind(question) {
    return question.answerKind ?? (question.choices.length ? Math.min(2, question.correct.length) : 0)
}

export function choiceCounts(questions) {
    let single = 0
    let multi = 0
    for (const question of questions) {
        const kind = answerKind(question)
        single += Number(kind === 1)
        multi += Number(kind === 2)
    }
    return { single, multi }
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

    const single = ordered.find(question => answerKind(question) === 1)
    const multi = ordered.find(question => answerKind(question) === 2)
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

export function selectSet(questions, count, mixed, seed, allowRepeatedAnswers, field, quotas, keyFor) {
    if (!field && allowRepeatedAnswers)
        return previewSet(questions, count, mixed, seed)

    const ordered = previewSet(questions, questions.length, false, seed)
    const groups = new Map()
    const entries = []
    for (const question of ordered) {
        const name = typeof field === "function" ? field(question) : field ? question[field] || "" : ""
        const limit = field ? (Object.prototype.hasOwnProperty.call(quotas, name) ? quotas[name] : 0) : count
        if (!limit)
            continue
        if (!groups.has(name))
            groups.set(name, { limit, entries: [] })
        const group = groups.get(name)
        const key = allowRepeatedAnswers ? question : keyFor(question) ?? question
        const entry = { question, key, group }
        group.entries.push(entry)
        entries.push(entry)
    }

    function allocate(reserved) {
        const assigned = new Map(reserved.map(entry => [entry.key, entry]))
        const locked = new Set(assigned.keys())

        // Follow shared answers to another group when a group needs a free answer.
        function addAnswer(group) {
            const queue = [group]
            const paths = new Map([[group, null]])
            const visited = new Set(locked)
            for (const current of queue) {
                for (const entry of current.entries) {
                    if (visited.has(entry.key))
                        continue
                    visited.add(entry.key)
                    const previous = assigned.get(entry.key)
                    if (!previous) {
                        for (let step = entry; step; step = paths.get(step.group))
                            assigned.set(step.key, step)
                        return true
                    }
                    if (!paths.has(previous.group)) {
                        paths.set(previous.group, entry)
                        queue.push(previous.group)
                    }
                }
            }
            return false
        }

        for (const group of groups.values()) {
            let remaining = group.limit - reserved.filter(entry => entry.group === group).length
            for (const entry of group.entries) {
                if (!remaining)
                    break
                if (!assigned.has(entry.key)) {
                    assigned.set(entry.key, entry)
                    --remaining
                }
            }
            while (remaining && addAnswer(group))
                --remaining
        }
        return assigned
    }

    let assigned = allocate([])
    if (mixed) {
        const isSingle = entry => answerKind(entry.question) === 1
        const isMulti = entry => answerKind(entry.question) === 2
        const picked = Array.from(assigned.values())
        if (!picked.some(isSingle) || !picked.some(isMulti)) {
            if (picked.length < 2)
                return []
            const singles = entries.filter(isSingle)
            const multis = entries.filter(isMulti)
            // Reserve a pair only when the initial allocation lacks an answer type.
            let mixedAssignment = null
            findPair: for (const single of singles) {
                for (const multi of multis) {
                    if (single.key === multi.key || (single.group === multi.group && single.group.limit < 2))
                        continue
                    const candidate = allocate([single, multi])
                    if (candidate.size === picked.length) {
                        mixedAssignment = candidate
                        break findPair
                    }
                }
            }
            if (!mixedAssignment)
                return []
            assigned = mixedAssignment
        }
    }
    return entries.filter(entry => assigned.get(entry.key) === entry).map(entry => entry.question)
}
