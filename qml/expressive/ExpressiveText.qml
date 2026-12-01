import QtQuick
import QtQuick.Controls

Label {
    property string role: "body"
    property bool secondary: role === "caption"
    font.family: Theme.dashboardFont
    font.pixelSize: Theme.typeSize[role] ?? Theme.typeSize.body
    font.weight: role === "display" || role === "metric" ? Font.Bold
        : role === "headline" || role === "title" || role === "label" ? Font.DemiBold : Font.Normal
    color: secondary ? Theme.dashboardMuted : Theme.dashboardInk
    textFormat: Text.PlainText
}
