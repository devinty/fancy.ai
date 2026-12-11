import QtQuick
import QtQuick.Controls

Canvas {
    id: chart
    required property var entries
    required property string kind
    property color textColor: Theme.dashboardMuted
    property color barColor: Theme.dashboardAccent
    property color gridColor: Theme.dashboardContainerHighest
    property var segmentColors: Theme.dashboardChartSegments

    onEntriesChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onTextColorChanged: requestPaint()
    onGridColorChanged: requestPaint()
    onBarColorChanged: requestPaint()
    onSegmentColorsChanged: requestPaint()

    function paintBars(ctx) {
        const left = 30
        const right = width - 7
        const top = 7
        const bottom = height - 20
        if (entries.length === 0 || right <= left || bottom <= top)
            return
        const maximum = Math.max(5, ...entries.map(entry => entry.value))
        const step = Math.max(1, Math.ceil(maximum / 4 / (maximum > 10 ? 5 : 1)) * (maximum > 10 ? 5 : 1))
        ctx.font = Theme.typeSize.caption + "px " + Theme.dashboardFont
        ctx.textBaseline = "middle"
        ctx.textAlign = "right"
        ctx.lineWidth = 1
        for (let i = 0; i <= 4; ++i) {
            const y = bottom - i * (bottom - top) / 4
            ctx.strokeStyle = gridColor
            ctx.beginPath()
            ctx.moveTo(left, y)
            ctx.lineTo(right, y)
            ctx.stroke()
            ctx.fillStyle = textColor
            ctx.fillText(String(i * step), left - 6, y)
        }
        const stride = (right - left) / entries.length
        const barWidth = Math.min(30, stride * 0.58)
        for (let i = 0; i < entries.length; ++i) {
            const entry = entries[i]
            const x = left + (i + 0.5) * stride
            const size = Math.max(0, entry.value / (4 * step)) * (bottom - top)
            if (size > 0) {
                ctx.fillStyle = barColor
                ctx.beginPath()
                ctx.roundedRect(x - barWidth / 2, bottom - size, barWidth, size, 4, 4)
                ctx.fill()
            }
            if (i % Math.max(1, Math.ceil(48 / stride)) === 0) {
                ctx.fillStyle = textColor
                ctx.textAlign = "center"
                ctx.fillText(entry.label, x, bottom + 11)
            }
        }
    }

    function paintDonut(ctx) {
        const thickness = 13
        const radius = Math.min(width, height) / 2 - thickness / 2 - 1
        if (radius <= 0)
            return
        const total = entries.reduce((sum, entry) => sum + entry.percent, 0)
        ctx.lineWidth = thickness
        ctx.beginPath()
        ctx.strokeStyle = gridColor
        ctx.arc(width / 2, height / 2, radius, 0, 2 * Math.PI)
        ctx.stroke()
        if (!total)
            return
        let start = -Math.PI / 2
        for (let i = 0; i < entries.length; ++i) {
            const next = start + 2 * Math.PI * entries[i].percent / total
            ctx.beginPath()
            ctx.strokeStyle = segmentColors[i % segmentColors.length]
            ctx.arc(width / 2, height / 2, radius, start, next)
            ctx.stroke()
            start = next
        }
    }

    HoverHandler { id: plotHover }
    readonly property int hoveredBar: plotHover.hovered && kind === "bars" && plotHover.point.position.x >= 30
        && plotHover.point.position.x < width - 7
        ? Math.floor((plotHover.point.position.x - 30) * entries.length / Math.max(1, width - 37)) : -1
    ToolTip.visible: hoveredBar >= 0 && hoveredBar < entries.length
    ToolTip.delay: 200
    ToolTip.text: hoveredBar >= 0 && hoveredBar < entries.length
        ? entries[hoveredBar].label + " · " + entries[hoveredBar].value + " questions" : ""

    onPaint: {
        const ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)
        if (kind === "bars")
            paintBars(ctx)
        else
            paintDonut(ctx)
    }
}
