import QtQuick

QtObject {
    id: tools

    signal timerEnded

    required property var clockSource
    property double now: clockSource.monotonicNow()
    property double timerDuration: 0
    property double timerStored: 0
    property double timerDeadline: 0
    property double stopwatchStored: 0
    property double stopwatchStarted: 0

    readonly property bool timerRunning: timerDeadline > 0
    readonly property bool stopwatchRunning: stopwatchStarted > 0
    readonly property double timerRemaining: timerRunning ? Math.max(0, timerDeadline - now) : timerStored
    readonly property double stopwatchElapsed: stopwatchStored + (stopwatchRunning ? Math.max(0, now - stopwatchStarted) : 0)

    property Timer ticker: Timer {
        interval: 100
        repeat: true
        running: tools.timerRunning || tools.stopwatchRunning
        onTriggered: tools.tick(tools.clockSource.monotonicNow())
    }

    function tick(timestamp) {
        now = timestamp
        if (timerRunning && now >= timerDeadline) {
            timerStored = 0
            timerDeadline = 0
            timerEnded()
        }
    }

    function startTimer(seconds) {
        now = clockSource.monotonicNow()
        timerDuration = seconds * 1000
        timerStored = timerDuration
        resumeTimer()
    }

    function pauseTimer() {
        tick(clockSource.monotonicNow())
        if (timerRunning) {
            timerStored = timerRemaining
            timerDeadline = 0
        }
    }

    function resumeTimer() {
        now = clockSource.monotonicNow()
        if (timerStored > 0)
            timerDeadline = now + timerStored
    }

    function resetTimer() {
        timerDeadline = 0
        timerStored = timerDuration
    }

    function toggleStopwatch() {
        now = clockSource.monotonicNow()
        if (stopwatchRunning) {
            stopwatchStored = stopwatchElapsed
            stopwatchStarted = 0
        } else {
            stopwatchStarted = now
        }
    }

    function resetStopwatch() {
        stopwatchStored = 0
        stopwatchStarted = 0
    }

    function minutesValue(text) {
        const input = text.trim()
        const minutes = /^\d+$/.test(input) ? Number(input) : 0
        return validSeconds(minutes * 60) ? minutes : 0
    }

    function parseDuration(text) {
        const input = text.trim()
        if (/^\d+$/.test(input))
            return minutesValue(input) * 60
        const match = /^(\d+):([0-5]?\d):([0-5]?\d)$/.exec(input)
        if (!match)
            return 0
        const seconds = Number(match[1]) * 3600 + Number(match[2]) * 60 + Number(match[3])
        return validSeconds(seconds) ? seconds : 0
    }

    function validSeconds(seconds) {
        return seconds > 0 && Number.isSafeInteger(Date.now() + seconds * 1000)
    }

    function format(seconds, showHours) {
        const value = Math.max(0, Math.floor(seconds))
        const hours = Math.floor(value / 3600)
        const minutes = Math.floor(value / 60) % 60
        const tail = String(minutes).padStart(2, "0") + ":" + String(value % 60).padStart(2, "0")
        return showHours || hours ? String(hours).padStart(2, "0") + ":" + tail : tail
    }
}
