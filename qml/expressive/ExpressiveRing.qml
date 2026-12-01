import QtQuick
import QtQuick.Layouts

Item {
    id: ring
    required property var segments
    required property string value
    property string caption: "Score"
    property color track: Theme.dashboardContainerHighest
    implicitWidth: 160
    implicitHeight: 160
    Accessible.role: Accessible.Graphic
    Accessible.name: caption + " " + value
    onSegmentsChanged: chart.requestPaint()
    onTrackChanged: chart.requestPaint()

    Canvas {
        id: chart
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d")
            const radius = Math.min(width, height) / 2 - 15
            ctx.clearRect(0, 0, width, height)
            if (radius <= 0)
                return
            ctx.lineWidth = Math.max(12, Math.min(24, radius * 0.25))
            ctx.strokeStyle = ring.track
            ctx.beginPath()
            ctx.arc(width / 2, height / 2, radius, 0, Math.PI * 2)
            ctx.stroke()
            const total = ring.segments.reduce((sum, entry) => sum + entry.count, 0)
            if (total <= 0)
                return
            let start = -Math.PI / 2
            for (const entry of ring.segments) {
                if (entry.count <= 0)
                    continue
                const sweep = Math.PI * 2 * entry.count / total
                const gap = Math.min(0.025, sweep * 0.14)
                ctx.strokeStyle = entry.color
                ctx.beginPath()
                ctx.arc(width / 2, height / 2, radius, start + gap, start + sweep - gap)
                ctx.stroke()
                start += sweep
            }
        }
    }
    ColumnLayout {
        anchors.centerIn: parent
        spacing: 1
        ExpressiveText {
            Layout.alignment: Qt.AlignHCenter
            text: ring.value
            role: "metric"
            font.pixelSize: Math.min(48, Math.max(24, Math.floor(Math.min(ring.width, ring.height) * 0.26)))
        }
        ExpressiveText { Layout.alignment: Qt.AlignHCenter; text: ring.caption; role: "caption" }
    }
}
