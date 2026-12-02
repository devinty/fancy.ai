import QtQuick

Item {
    id: guide
    property color outline: "#e181dc"
    property real targetY: -1
    property real glyphCenterY: -1
    property string targetContext: ""
    readonly property color targetColor: Math.abs(targetY - glyphCenterY) < 1.05 ? "#69ed83" : "#ff765b"
    property real baselineY: -1
    property real lineStep: 0
    property int lineCount: 1
    property rect inkBounds: Qt.rect(0, 0, 0, 0)
    Rectangle {
        visible: guide.inkBounds.width > 0 && guide.inkBounds.height > 0
        x: guide.inkBounds.x
        y: guide.inkBounds.y
        width: guide.inkBounds.width
        height: guide.inkBounds.height
        color: "transparent"
        border.color: "#85eea4"
    }
    property real leftInset: 0
    property real rightInset: 0
    property real topInset: 0
    property real bottomInset: 0
    visible: AlignmentDebug.enabled
    z: 120
    Accessible.ignored: true
    Rectangle {
        visible: guide.targetY >= 0
        y: guide.targetY
        width: parent.width
        height: 1
        color: guide.targetColor
    }
    Text {
        visible: (guide.targetY >= 0 || guide.baselineY >= 0) && !!guide.targetContext
        text: guide.lineStep > 0 ? guide.targetContext + " · " + guide.lineStep : guide.targetContext
        color: guide.targetY >= 0 ? guide.targetColor : "#eabe63"
        font.pixelSize: 8
        anchors.left: parent.left
        anchors.bottom: parent.top
    }
    Rectangle { anchors.fill: parent; color: "transparent"; border.color: guide.outline }
    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 1; color: "#806ad5ff" }
    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 1; height: parent.height; color: "#806ad5ff" }
    Repeater {
        model: guide.baselineY >= 0 ? guide.lineCount : 0
        Rectangle {
            required property int index
            y: guide.baselineY + index * guide.lineStep
            width: guide.width
            height: 1
            color: "#eabe63"
        }
    }
    Rectangle {
        visible: guide.leftInset || guide.rightInset || guide.topInset || guide.bottomInset
        x: guide.leftInset
        y: guide.topInset
        width: Math.max(0, guide.width - guide.leftInset - guide.rightInset)
        height: Math.max(0, guide.height - guide.topInset - guide.bottomInset)
        color: "transparent"
        border.color: "#a09f82ff"
    }
}
