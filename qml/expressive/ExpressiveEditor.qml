import QtQuick
import QtQuick.Controls

TextArea {
    id: editor
    padding: Theme.spaceMedium
    font.family: Theme.dashboardFont
    font.pixelSize: Theme.typeSize.body
    color: Theme.dashboardInk
    placeholderTextColor: Theme.dashboardMuted
    selectionColor: Theme.dashboardAccent
    selectedTextColor: Theme.dashboardOnAccent
    Accessible.name: placeholderText
    background: Rectangle {
        color: Theme.dashboardContainerLow
        radius: Theme.fieldRadius
        border.width: editor.activeFocus ? 2 : 0
        border.color: Theme.dashboardAccent
    }
}
