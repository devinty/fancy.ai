.pragma library
.import "Import.js" as Import

function preview(bank, selected, operation, input) {
    const keys = new Set(selected)
    const value = input.trim()
    if (!value || !["topic", "section", "difficulty", "addTags", "removeTags"].includes(operation))
        return { changes: [], updates: new Map() }

    const isTagEdit = operation === "addTags" || operation === "removeTags"
    const field = isTagEdit ? "tags" : operation
    const tags = isTagEdit ? Import.tagList(value) : []
    const removeKeys = new Set(tags.map(Import.tagKey))
    const tagIndex = operation === "addTags" ? Import.existingTagIndex(bank) : null
    const additions = tagIndex ? Import.reuseTags(tags, tagIndex) : []
    const difficulty = operation === "difficulty" ? Import.difficultyName(value) : ""
    const changes = []
    const updates = new Map()
    if ((isTagEdit && !tags.length) || (operation === "difficulty" && !difficulty))
        return { changes, updates }

    for (const question of bank) {
        if (!keys.has(question.uid))
            continue
        const before = question[field] ?? (isTagEdit ? [] : "")
        let after = operation === "difficulty" ? difficulty : value
        if (operation === "addTags") {
            const existing = new Set(before.map(Import.tagKey))
            after = before.concat(additions.filter(tag => !existing.has(Import.tagKey(tag))))
        } else if (operation === "removeTags") {
            after = before.filter(tag => !removeKeys.has(Import.tagKey(tag)))
        }
        if (JSON.stringify(before) === JSON.stringify(after))
            continue
        changes.push({ uid: question.uid, field, before, after })
        updates.set(question.uid, Object.assign({}, question, { [field]: after }))
    }
    return { changes, updates }
}
