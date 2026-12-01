import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: chart
    required property var points
    property int pinnedIndex: -1
    readonly property var guides: [100, 50, 0]
    readonly property int leftInset: 42
    readonly property int rightInset: 11
    readonly property int verticalInset: 12
    readonly property real plotWidth: Math.max(0, width - leftInset - rightInset)
    readonly property real plotHeight: Math.max(0, height - 2 * verticalInset)
    readonly property bool hasScores: points.some(point => point.percent !== null)
    readonly property color lineColor: Theme.dashboardAccent
    readonly property color gridColor: Theme.dashboardContainerHighest

    Accessible.role: Accessible.Graphic
    Accessible.name: "Score trend"
    Accessible.description: hasScores ? "Attempts in chronological order. Use Tab to inspect scores."
                                      : "No scored attempts in this range."
    onPointsChanged: { pinnedIndex = -1; plot.requestPaint() }
    onLineColorChanged: plot.requestPaint()
    onGridColorChanged: plot.requestPaint()

    function pointX(index) {
        return leftInset + plotWidth * (points.length < 2 ? 0.5 : index / (points.length - 1))
    }

    function pointY(percent) {
        return verticalInset + plotHeight * (1 - percent / 100)
    }

    Canvas {
        id: plot
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            if (chart.plotWidth <= 0 || chart.plotHeight <= 0)
                return

            ctx.strokeStyle = chart.gridColor
            ctx.lineWidth = 1
            ctx.beginPath()
            for (const guide of chart.guides) {
                const y = chart.pointY(guide)
                ctx.moveTo(chart.leftInset, y)
                ctx.lineTo(width - chart.rightInset, y)
            }
            ctx.stroke()

            // Each x-position is an attempt, and an ungraded attempt breaks the line.
            ctx.strokeStyle = chart.lineColor
            ctx.lineWidth = 2.5
            ctx.lineJoin = "round"
            ctx.beginPath()
            let hasPrevious = false
            chart.points.forEach((point, index) => {
                if (point.percent === null) {
                    hasPrevious = false
                    return
                }
                const x = chart.pointX(index), y = chart.pointY(point.percent)
                if (hasPrevious)
                    ctx.lineTo(x, y)
                else
                    ctx.moveTo(x, y)
                hasPrevious = true
            })
            ctx.stroke()
        }
    }

    Repeater {
        model: chart.guides
        ExpressiveText {
            required property int modelData
            role: "caption"
            font.pixelSize: 12
            width: chart.leftInset - 8
            horizontalAlignment: Text.AlignRight
            y: chart.pointY(modelData) - height / 2
            text: modelData + "%"
        }
    }

    Repeater {
        model: chart.points
        AbstractButton {
            id: marker
            required property var modelData
            required property int index
            visible: modelData.percent !== null
            hoverEnabled: true
            text: modelData.percent === null ? "" : modelData.percent + "%"
            focusPolicy: Qt.StrongFocus
            width: Math.max(16, Math.min(29, chart.plotWidth / Math.max(1, chart.points.length - 1)))
            height: 29
            x: chart.pointX(index) - width / 2
            y: chart.pointY(modelData.percent ?? 0) - height / 2
            Accessible.name: modelData.title + ", " + modelData.percent + "%, " + modelData.score
            onClicked: chart.pinnedIndex = chart.pinnedIndex === index ? -1 : index

            background: Item {
                Rectangle {
                    width: marker.hovered || marker.visualFocus || chart.pinnedIndex === marker.index ? 12 : 8
                    height: width
                    radius: width / 2
                    anchors.centerIn: parent
                    color: chart.lineColor
                    border.width: marker.visualFocus ? 2 : 0
                    border.color: Theme.dashboardOnAccent
                }
            }

            ToolTip {
                id: valueTip
                width: Math.min(310, tipText.implicitWidth + leftPadding + rightPadding)
                visible: marker.visible && (marker.hovered || marker.visualFocus || chart.pinnedIndex === marker.index)
                text: marker.modelData.percent + "% · " + marker.modelData.score + "\n" + marker.modelData.title
                delay: 120
                padding: 9
                contentItem: ExpressiveText {
                    id: tipText
                    text: valueTip.text
                    role: "caption"
                    secondary: false
                    wrapMode: Text.Wrap
                }
                background: ExpressiveSurface { role: "highest"; followOpacity: false; radius: 13 }
            }
        }
    }

    ExpressiveText {
        anchors.centerIn: parent
        visible: !chart.hasScores
        role: "caption"
        text: "No scored attempts in this range."
        padding: 6
        background: ExpressiveSurface { followOpacity: false; radius: 10 }
    }
}
