import { selectSet, orderQuestions, choiceCounts } from "./SetSelection.mjs"
import { compare, needsReview, moduleKey } from "./Classification.mjs"

export const modes = ["Random", "Exam Blueprint", "Custom by Domain", "Custom by Module"]
const blueprints = [
    { code: "CLF-C02", title: "AWS Certified Cloud Practitioner",
      guide: "https://docs.aws.amazon.com/aws-certification/latest/cloud-practitioner-02/cloud-practitioner-02.html",
      domains: [["Cloud Concepts", 24], ["Security and Compliance", 30],
                ["Cloud Technology and Services", 34], ["Billing, Pricing, and Support", 12]] },
    { code: "SAA-C03", title: "AWS Certified Solutions Architect - Associate",
      guide: "https://docs.aws.amazon.com/aws-certification/latest/solutions-architect-associate-03.html",
      domains: [["Design Secure Architectures", 30], ["Design Resilient Architectures", 26],
                ["Design High-Performing Architectures", 24], ["Design Cost-Optimized Architectures", 20]] }
]

export { moduleKey }

export function blueprintFor(exam) {
    const value = (exam || "").trim().toLowerCase().replace(/[–—]/g, "-")
    return blueprints.find(blueprint => value === blueprint.title.toLowerCase()
        || value.split(/[^a-z0-9-]+/).includes(blueprint.code.toLowerCase()))
}

export function blueprintDomain(blueprint, section) {
    const labelFor = value => value.toLowerCase().replace(/&/g, " and ").replace(/[^a-z0-9]+/g, " ").trim()
    const label = labelFor(section)
    const numbered = label.match(/^(?:content )?domain (\d+)(?: (.*))?$/)
    if (numbered) {
        const domain = blueprint.domains[Number(numbered[1]) - 1]
        return domain && (!numbered[2] || labelFor(domain[0]) === numbered[2]) ? domain[0] : ""
    }
    return blueprint.domains.find(domain => labelFor(domain[0]) === label)?.[0] || ""
}

export function blueprintQuotas(blueprint, total) {
    const shares = blueprint.domains.map(([name, weight], index) => ({
        name, index, whole: Math.floor(total * weight / 100), remainder: total * weight % 100
    }))
    const remaining = total - shares.reduce((sum, share) => sum + share.whole, 0)
    shares.sort((a, b) => b.remainder - a.remainder || a.index - b.index)
    const quotas = Object.create(null)
    shares.forEach((share, index) => quotas[share.name] = share.whole + Number(index < remaining))
    return quotas
}

function normalized(value) {
    return String(value || "").toLowerCase().replace(/[^\p{L}\p{N}]+/gu, " ").trim()
}

const stopWords = new Set(("a an and are as at be been by can could did do does for from has have how i in is it may " +
    "of on or should that the their these this those to use used using was were what when where which who will with " +
    "would you your best following needs need most choose select").split(" "))

// Keep polarity, numbers and units. Normalize common phrasing only where context also agrees.
function terms(value) {
    const text = String(value).replace(/\bnot\b|\bnever\b/gi, " negative ")
        .replace(/\bback\s+up\b/gi, "backup")
        .replace(/\b(?:encrypting|encrypted|encryption)\b/gi, "encrypt")
        .replace(/\bencrypt data at rest\b/gi, "encrypt at rest")
        .replace(/\b(?:permissions|authorization|authorisation)\b/gi, "permission")
        .replace(/\b(?:deleting|deleted|removing|remove)\b/gi, "delete")
        .replace(/\b(?:virtual machines?|virtual servers?)\b/gi, "virtualmachine")
        .replace(/\b(?:automatically|automatic)\b/gi, "auto")
        .replace(/\bturn on\b/gi, "enable")
        .replace(/\bturn off\b/gi, "disable")
        .replace(/\b(?:recovery|recovering|restoring|restore)\b/gi, "recover")
    return Array.from(new Set(normalized(text).split(" ").filter(word => word && !stopWords.has(word)).map(word =>
        word.length > 4 && /[^sui]s$/.test(word) ? word.slice(0, -1) : word))).sort()
}

function overlap(a, b) {
    const right = new Set(b)
    const common = a.filter(word => right.has(word)).length
    return common / Math.max(a.length, b.length, 1)
}

function criticalTerms(text, tokens) {
    const content = String(text)
    const route = content.match(/\bfrom\s+(.+?)\s+to\s+([^.!?;]+)/i)
    return JSON.stringify([content.match(/[+-]?\d+(?:[.,]\d+)?/g) || [],
        tokens.filter(word => ["negative", "except", "least", "only", "without", "increase", "decrease",
                               "enable", "disable", "before", "after"].includes(word)),
        route ? [terms(route[1]), terms(route[2])] : []])
}

function indexConcept(postings, entry) {
    for (const term of entry.concept) {
        if (!postings.has(term))
            postings.set(term, [])
        const matches = postings.get(term)
        if (matches.length < 128)
            matches.push(entry)
    }
}

export function similarityKeys(questions) {
    const groups = new Map()
    const fingerprints = new Map()
    const buckets = new Map()
    for (const question of questions) {
        if (!question.answers.length)
            continue
        const prompt = question.prompt + " " + question.scenario
        const concept = terms(prompt)
        const stem = terms(question.prompt)
        const normalizeSpacing = text => text.trim().toLowerCase().replace(/\s+/g, " ")
        if (!question.prompt.trim())
            continue
        const answers = question.answers.map(answer => {
            const words = terms(answer)
            return { exact: String(answer).trim().toLowerCase().replace(/\s+/g, " "),
                words, critical: criticalTerms(answer, words) }
        }).sort((a, b) => a.words.join(" ").localeCompare(b.words.join(" ")) || a.exact.localeCompare(b.exact))
        const exam = blueprintFor(question.exam)?.code || normalized(question.exam)
        const critical = JSON.stringify([criticalTerms(question.prompt, stem),
            criticalTerms(question.scenario, terms(question.scenario))])
        const partition = JSON.stringify([exam, answers.length, critical])
        const fingerprint = JSON.stringify([partition, normalizeSpacing(question.prompt),
            normalizeSpacing(question.scenario), answers.map(answer => answer.exact),
            concept.length < 2 ? [question.section, question.topic] : null])
        let representative = fingerprints.get(fingerprint)
        if (!representative && concept.length >= 2) {
            const bucket = buckets.get(partition)
            const candidates = new Map()
            if (bucket?.postings) {
                for (const term of concept) {
                    for (const entry of bucket.postings.get(term) || [])
                        candidates.set(entry, (candidates.get(entry) || 0) + 1)
                }
            } else if (bucket) {
                candidates.set(bucket.first, concept.filter(term => bucket.first.concept.includes(term)).length)
            }
            for (const [entry, common] of candidates) {
                const conceptThreshold = Math.max(2, Math.ceil(0.74 * Math.max(concept.length, entry.concept.length)))
                if (common < conceptThreshold
                        || (Math.max(stem.length, entry.stem.length) > 0 && overlap(stem, entry.stem) < 0.7))
                    continue
                if (answers.every((answer, index) => {
                    const other = entry.answers[index]
                    return answer.exact === other.exact || (answer.critical === other.critical
                        && answer.words.length > 0 && overlap(answer.words, other.words) >= 0.8)
                })) {
                    representative = entry.question
                    break
                }
            }
            if (!representative) {
                const entry = { question, concept, stem, answers }
                if (!bucket) {
                    buckets.set(partition, { first: entry })
                } else {
                    if (!bucket.postings) {
                        bucket.postings = new Map()
                        indexConcept(bucket.postings, bucket.first)
                        bucket.first = null
                    }
                    indexConcept(bucket.postings, entry)
                }
            }
        }
        representative = representative || question
        fingerprints.set(fingerprint, representative)
        if (question !== representative)
            groups.set(question, representative)
    }
    return groups
}

function groupRows(questions, keyFor, settings) {
    const domains = new Map()
    function domainRow(name) {
        if (!domains.has(name))
            domains.set(name, { name, keys: new Set(), selected: 0, modules: new Map() })
        return domains.get(name)
    }
    function moduleRow(domain, name) {
        if (!domain.modules.has(name))
            domain.modules.set(name, { name, keys: new Set(), selected: 0 })
        return domain.modules.get(name)
    }
    for (const question of questions) {
        const domain = domainRow(question.section)
        const key = keyFor(question)
        domain.keys.add(key)
        moduleRow(domain, question.topic).keys.add(key)
    }
    for (const name of Object.keys(settings.domainQuotas))
        domainRow(name)
    for (const key of Object.keys(settings.moduleQuotas)) {
        const [section, topic] = JSON.parse(key)
        moduleRow(domainRow(section), topic)
    }
    return { domains, domainRow, moduleRow }
}

export function calculate(pool, settings, duplicates) {
    const keyFor = question => settings.allowSimilar ? question : duplicates.get(question) || question
    let blueprint = settings.mode === 1 ? blueprintFor(settings.exam) : null
    if (settings.mode === 1 && !settings.exam && pool.length) {
        const candidate = blueprintFor(pool[0].exam)
        if (candidate && pool.every(question => blueprintFor(question.exam) === candidate))
            blueprint = candidate
    }
    const domainFor = question => blueprint ? blueprintDomain(blueprint, question.section) : question.section
    const groupFor = settings.mode === 3 ? question => moduleKey(question.section, question.topic)
        : settings.mode !== 0 ? domainFor : ""
    const candidates = settings.mode === 1
        ? (blueprint ? pool.filter(question => blueprintFor(question.exam) === blueprint && domainFor(question)) : [])
        : pool
    const available = settings.mode === 1 && !blueprint ? pool : candidates
    const totalEligible = new Set(available.map(keyFor)).size
    const quotas = blueprint ? blueprintQuotas(blueprint, settings.count)
        : settings.mode === 2 ? settings.domainQuotas : settings.mode === 3 ? settings.moduleQuotas : {}
    const requested = settings.mode >= 2 ? Object.values(quotas).reduce((sum, count) => sum + count, 0)
        : settings.useAll ? totalEligible : settings.count
    const chosen = selectSet(candidates, requested, settings.mixed, settings.seed,
        settings.allowSimilar, groupFor, quotas, keyFor)
    const delivery = settings.bankOrder ? chosen.slice().sort((a, b) => a.index - b.index) : chosen
    const ordered = orderQuestions(delivery, settings.order, question => question.difficultyRank)
    const rows = groupRows(pool, keyFor, settings)
    const blueprintKeys = new Map()
    for (const question of candidates) {
        if (blueprint) {
            const domain = domainFor(question)
            if (!blueprintKeys.has(domain))
                blueprintKeys.set(domain, new Set())
            blueprintKeys.get(domain).add(keyFor(question))
        }
    }
    const counts = new Map()
    for (const item of ordered) {
        const domain = rows.domainRow(item.section)
        ++domain.selected
        ++rows.moduleRow(domain, item.topic).selected
        if (groupFor) {
            const key = groupFor(item)
            counts.set(key, (counts.get(key) || 0) + 1)
        }
    }
    const mix = choiceCounts(ordered)
    const byName = (a, b) => compare(a.name, b.name)
    return {
        indices: ordered.map(question => question.index), requested, rawEligible: pool.length,
        eligible: totalEligible, selected: ordered.length, single: mix.single, multi: mix.multi,
        excluded: available.length - totalEligible,
        unmatchedBlueprint: blueprint ? pool.length - candidates.length : 0,
        classificationReview: pool.filter(question => needsReview(question.section, question.topic)).length,
        domains: Array.from(rows.domains.values(), domain => ({
            name: domain.name, available: domain.keys.size, selected: domain.selected,
            modules: Array.from(domain.modules.values(), module => ({
                name: module.name, available: module.keys.size, selected: module.selected
            })).sort(byName)
        })).sort(byName),
        blueprint: blueprint ? {
            code: blueprint.code, guide: blueprint.guide,
            domains: blueprint.domains.map(([name, weight]) => ({
                name, weight, requested: quotas[name], available: blueprintKeys.get(name)?.size || 0,
                selected: counts.get(name) || 0
            }))
        } : null
    }
}
