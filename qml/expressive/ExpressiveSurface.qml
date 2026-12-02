import QtQuick

Rectangle {
    property string role: "container"
    property string opacityRole: "cards"
    property bool followOpacity: true
    readonly property color tone: Theme.expressiveSurface(role)
    color: Qt.rgba(tone.r, tone.g, tone.b, followOpacity ? Theme.dashboardOpacity(opacityRole) : 1)
    radius: AppShape.clamp(role === "nested" ? AppShape.large : AppShape.container, width, height)
}
