import QtQuick
import QtQuick.Controls

Slider {
    id: control
    background: Rectangle {
        x: control.leftPadding
        y: control.topPadding + (control.availableHeight - height) / 2
        width: control.availableWidth
        implicitWidth: 120
        implicitHeight: Theme.progressHeight
        height: implicitHeight
        radius: height / 2
        color: Theme.dashboardContainerHighest
        Rectangle {
            width: parent.width * control.visualPosition
            height: parent.height
            radius: height / 2
            color: Theme.dashboardAccent
        }
    }
    handle: Rectangle {
        x: control.leftPadding + control.visualPosition * (control.availableWidth - width)
        y: control.topPadding + (control.availableHeight - height) / 2
        implicitWidth: Theme.iconMedium
        implicitHeight: width
        radius: width / 2
        color: Theme.dashboardAccent
        border.width: control.visualFocus ? 2 : 0
        border.color: Theme.dashboardOnAccent
    }
}
