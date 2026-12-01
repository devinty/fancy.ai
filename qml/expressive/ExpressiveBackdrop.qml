import QtQuick

Canvas {
    id: backdrop
    property color base: Theme.dashboardBackground
    property color accent: Theme.dashboardAccent
    onBaseChanged: requestPaint()
    onAccentChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        const u = Math.min(width / 1500, height / 900)
        ctx.save()
        ctx.scale(u, u)
        ctx.fillStyle = Theme.mix(base, accent, 0.15)
        ctx.beginPath()
        ctx.moveTo(0, 0)
        ctx.lineTo(350, 0)
        ctx.bezierCurveTo(328, 62, 240, 65, 157, 74)
        ctx.bezierCurveTo(90, 82, 87, 150, 0, 145)
        ctx.closePath()
        ctx.fill()
        ctx.fillStyle = Theme.mix(base, accent, 0.08)
        ctx.beginPath()
        ctx.moveTo(0, 123)
        ctx.bezierCurveTo(71, 132, 100, 61, 173, 65)
        ctx.bezierCurveTo(100, 90, 87, 194, 0, 185)
        ctx.closePath()
        ctx.fill()
        ctx.restore()
        ctx.save()
        ctx.translate(width, height)
        ctx.scale(-u, -u)
        ctx.fillStyle = Theme.mix(base, accent, 0.11)
        ctx.beginPath()
        ctx.moveTo(0, 0)
        ctx.lineTo(385, 0)
        ctx.bezierCurveTo(301, 82, 218, 51, 133, 92)
        ctx.bezierCurveTo(68, 118, 63, 175, 0, 186)
        ctx.closePath()
        ctx.fill()
        ctx.restore()
    }
}
