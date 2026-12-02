import QtQuick
import QtQuick.Controls

Switch {
    id: control
    property bool trailing: false
    property int trackWidth: Theme.switchWidth
    property int trackHeight: Theme.switchHeight
    font.family: Theme.dashboardFont
    font.pixelSize: Theme.typeSize.label
    palette.windowText: Theme.dashboardInk
    Accessible.name: text
    spacing: Theme.spaceSmall
    implicitHeight: Math.max(Mui.switchHeight, implicitContentHeight + topPadding + bottomPadding)
    contentItem: ExpressiveText {
        text: control.text
        role: "label"
        leftPadding: control.trailing ? 0 : control.trackWidth + control.spacing
        rightPadding: control.trailing ? control.trackWidth + control.spacing : 0
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        opacity: control.enabled ? 1 : Mui.disabledOpacity
    }
    indicator: Item {
        id: slot
        anchors.left: control.trailing ? undefined : parent.left
        anchors.leftMargin: control.leftPadding
        anchors.right: control.trailing ? parent.right : undefined
        anchors.rightMargin: control.rightPadding
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: control.trackWidth
        implicitHeight: control.trackHeight
        Rectangle {
            id: rail
            anchors.centerIn: parent
            width: Math.min(slot.width, slot.width >= Mui.switchWidth ? Mui.switchWidth - Mui.spacing(3) : 26)
            height: Mui.switchTrackHeight
            radius: AppShape.full(width, height)
            color: control.checked ? Theme.dashboardAccent : Theme.dashboardMuted
            opacity: control.enabled ? (control.checked ? 0.5 : 0.3) : Mui.disabledOpacity
            Behavior on color { ColorAnimation { duration: Motion.quick } }
        }
        Rectangle {
            width: Math.min(slot.width >= Mui.switchWidth ? Mui.switchThumb : 16, slot.height)
            height: width
            radius: AppShape.full(width, height)
            anchors.verticalCenter: parent.verticalCenter
            readonly property real travel: Math.max(0, rail.width - Mui.switchTrackHeight)
            x: (slot.width - width + (control.checked ? travel : -travel)) / 2
            color: control.checked ? Theme.dashboardAccent : Theme.dashboardInk
            opacity: control.enabled ? 1 : Mui.disabledOpacity
            border.width: control.visualFocus ? 2 : 0
            border.color: Theme.dashboardAccent
            Behavior on x { enabled: Motion.spatial; MotionSpring {} }
            Behavior on color { ColorAnimation { duration: Motion.quick } }
        }
    }
    Loader {
        anchors.fill: parent
        active: AlignmentDebug.enabled
        z: 120
        sourceComponent: AlignmentGuide { leftInset: control.leftPadding; rightInset: control.rightPadding; topInset: control.topPadding; bottomInset: control.bottomPadding }
    }
}
