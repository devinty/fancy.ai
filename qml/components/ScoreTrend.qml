import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: chart
    required property var points
    property int pinnedIndex: -1
    readonly property var guides: [100, 50, 0]
    readonly property int leftInset: 42
    readonly property int rightInset: 16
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
    onPointsChanged: pinnedIndex = -1

    function pointX(index) {
        return leftInset + plotWidth * (points.length < 2 ? 0.5 : index / (points.length - 1))
    }

    function pointY(percent) {
        return verticalInset + plotHeight * (1 - percent / 100)
    }

    Repeater {
        model: chart.guides
        Rectangle {
            required property int modelData
            x: chart.leftInset
            y: chart.pointY(modelData) - height / 2
            width: chart.plotWidth
            height: 1
            color: chart.gridColor
        }
    }

    // Plot segments and markers use the same logical coordinates at every display scale.
    Repeater {
        model: chart.points
        Rectangle {
            required property int index
            required property var modelData
            readonly property var previous: chart.points[index - 1]
            readonly property bool hasSegment: !!previous && previous.percent !== null && modelData.percent !== null
            readonly property real deltaX: index > 0 ? chart.pointX(index) - chart.pointX(index - 1) : 0
            readonly property real deltaY: hasSegment ? chart.pointY(modelData.percent) - chart.pointY(previous.percent) : 0
            visible: hasSegment
            x: index > 0 ? chart.pointX(index - 1) : 0
            y: hasSegment ? chart.pointY(previous.percent) - height / 2 : 0
            width: Math.hypot(deltaX, deltaY)
            height: 2.5
            rotation: Math.atan2(deltaY, deltaX) * 180 / Math.PI
            transformOrigin: Item.Left
            radius: AppShape.full(width, height)
            color: chart.lineColor
            antialiasing: true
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
                    Behavior on width { enabled: Motion.spatial; MotionSpring {} }
                    radius: AppShape.full(width, height)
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
                background: ExpressiveSurface { role: "highest"; followOpacity: false; radius: AppShape.medium }
            }
        }
    }

    ExpressiveText {
        anchors.centerIn: parent
        visible: !chart.hasScores
        role: "caption"
        text: "No scored attempts in this range."
        padding: 6
        background: ExpressiveSurface { followOpacity: false; radius: AppShape.medium }
    }
}
