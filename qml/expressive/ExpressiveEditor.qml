import QtQuick
import QtQuick.Controls

TextArea {
    textFormat: TextEdit.PlainText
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
        radius: AppShape.clamp(AppShape.large, width, height)
        border.width: editor.activeFocus ? 2 : 1
        border.color: Theme.dashboardAccent
    }
}
