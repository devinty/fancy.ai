import QtQuick
import QtQuick.Controls

TextField {
    id: field
    property color fill: Theme.dashboardContainerLow
    implicitHeight: Theme.fieldHeight
    leftPadding: Theme.spaceMedium
    rightPadding: Theme.spaceMedium
    font.family: Theme.dashboardFont
    font.pixelSize: Theme.typeSize.label
    color: Theme.dashboardInk
    placeholderTextColor: Theme.dashboardMuted
    selectionColor: Theme.dashboardAccent
    selectedTextColor: Theme.dashboardOnAccent
    Accessible.name: placeholderText
    background: Rectangle {
        radius: Theme.fieldRadius
        color: field.fill
        border.width: field.activeFocus ? 2 : 0
        border.color: Theme.dashboardAccent
    }
}
