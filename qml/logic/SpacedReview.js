.pragma library

// Map the four recall buttons to SM-2's six-point quality scale.
function schedule(previous, rating, now) {
    const quality = { Again: 2, Hard: 3, Good: 4, Easy: 5 }[rating]
    if (quality === undefined)
        return null
    const ease = previous.ease || 2.5
    const repetitions = quality < 3 ? 0 : (previous.repetitions || 0) + 1
    const interval = repetitions === 0 ? 0 : repetitions === 1 ? 1 : repetitions === 2 ? 6
                     : Math.max(1, Math.round(previous.interval * ease))
    const missed = 5 - quality
    const next = new Date(now)
    if (interval)
        next.setDate(next.getDate() + interval)
    return { ease: Math.max(1.3, ease + 0.1 - missed * (0.08 + missed * 0.02)),
             repetitions, interval, due: interval ? next.getTime() : now + 600000 }
}
