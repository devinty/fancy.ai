export function compare(left, right) {
    const a = left.match(/\d+|\D+/g) || []
    const b = right.match(/\d+|\D+/g) || []
    for (let index = 0; index < Math.min(a.length, b.length); ++index) {
        const first = a[index]
        const second = b[index]
        if (first === second)
            continue
        if (/^\d/.test(first) && /^\d/.test(second)) {
            const x = first.replace(/^0+(?=\d)/, "")
            const y = second.replace(/^0+(?=\d)/, "")
            const numeric = x.length - y.length || x.localeCompare(y)
            if (numeric)
                return numeric
        } else {
            const alphabetical = first.toLocaleLowerCase().localeCompare(second.toLocaleLowerCase())
            if (alphabetical)
                return alphabetical
        }
    }
    return a.length - b.length || left.localeCompare(right)
}

export function needsReview(section, topic) {
    return /^module\s+\d+\b/i.test((section || "").trim())
        || /^domain\s+\d+\b/i.test((topic || "").trim())
}

export function moduleKey(section, topic) {
    return JSON.stringify([section || "", topic || ""])
}

export function moduleKeys(questions) {
    const keys = new Set()
    for (const question of questions) {
        if (question.topic)
            keys.add(moduleKey(question.section, question.topic))
    }
    return Array.from(keys).sort(compare)
}

export function moduleLabel(key) {
    const [domain, module] = JSON.parse(key)
    return (domain || "Unassigned domain") + " › " + module
}
