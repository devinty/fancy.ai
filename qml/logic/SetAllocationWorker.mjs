import * as Allocation from "./SetAllocation.mjs"

var pool = []
var duplicates = null
var generation = -1

WorkerScript.onMessage = function(message) {
    if (message.reset) {
        generation = message.generation
        pool = []
        duplicates = null
        return
    }
    if (message.generation !== generation)
        return
    if (message.rows) {
        for (const row of message.rows)
            pool.push(row)
        return
    }
    try {
        if (!message.settings.allowSimilar && !duplicates)
            duplicates = Allocation.similarityKeys(pool)
        const result = Allocation.calculate(pool, message.settings, duplicates)
        WorkerScript.sendMessage({ generation, request: message.request, result })
    } catch (error) {
        WorkerScript.sendMessage({ generation, request: message.request, error: String(error) })
    }
}
