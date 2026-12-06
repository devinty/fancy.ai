.pragma library

function validLimits(limits) {
    return limits == null || (typeof limits === "object" && !Array.isArray(limits)
        && Object.values(limits).every(value => typeof value === "number" && Number.isFinite(value)
            && value > 0 && value <= 1440))
}

function plan(questions, limits) {
    if (!limits || !Object.keys(limits).length)
        return { questions, sections: [] }
    const groups = new Map()
    for (const question of questions) {
        const name = question.section || ""
        if (!groups.has(name))
            groups.set(name, [])
        groups.get(name).push(question)
    }
    const ordered = []
    const sections = []
    for (const [name, items] of groups) {
        const start = ordered.length
        for (const item of items)
            ordered.push(item)
        const minutes = Object.prototype.hasOwnProperty.call(limits, name) ? limits[name] : 0
        sections.push({ name, start, end: ordered.length, limit: minutes * 60000 })
    }
    return sections.some(section => section.limit) ? { questions: ordered, sections }
                                                   : { questions, sections: [] }
}

function start(sections) {
    return sections.length ? { index: 0, expires: sections[0].limit || 0 } : null
}

function advance(sections, state, elapsed, manual = false) {
    if (!state)
        return state
    let index = state.index
    let expires = state.expires
    let boundary = manual ? elapsed : expires
    while (manual || (expires > 0 && elapsed >= expires)) {
        ++index
        if (index === sections.length)
            return { index, expires: 0 }
        const limit = sections[index].limit
        expires = limit ? boundary + limit : 0
        boundary = expires
        manual = false
    }
    return index === state.index ? state : { index, expires }
}

function permits(section, index) {
    return !section || (index >= section.start && index < section.end)
}


function validState(questions, limits, state, current) {
    if (state == null)
        return !limits || !Object.keys(limits).length
    const sections = plan(questions, limits).sections
    const section = sections[state.index]
    return !!section && Number.isInteger(state.index) && Number.isFinite(state.expires)
        && (section.limit ? state.expires >= section.limit : state.expires === 0)
        && permits(section, current)
}
