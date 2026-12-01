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
    indicator: Rectangle {
        x: control.trailing ? control.width - control.rightPadding - width : control.leftPadding
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: control.trackWidth
        implicitHeight: control.trackHeight
        radius: height / 2
        color: control.checked ? Theme.dashboardAccent : Theme.dashboardContainerHighest
        border.width: control.visualFocus ? 2 : 0
        border.color: control.checked ? Theme.dashboardOnAccent : Theme.dashboardAccent
        Rectangle {
            width: parent.height - 8
            height: width
            radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            x: control.checked ? parent.width - width - 4 : 4
            color: control.checked ? Theme.dashboardOnAccent : Theme.dashboardMuted
            Behavior on x { NumberAnimation { duration: Theme.controlMotion; easing.type: Easing.OutCubic } }
        }
    }
}
