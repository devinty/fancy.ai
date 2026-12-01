import QtQuick

Rectangle {
    id: plate
    required property int symbol
    property int extent: 48
    property color ink: Theme.dashboardAccent
    property bool organic: true
    implicitWidth: extent
    implicitHeight: extent
    radius: extent * 0.37
    topLeftRadius: organic ? extent * 0.49 : radius
    bottomRightRadius: organic ? extent * 0.47 : radius
    color: Theme.dashboardAccentContainer

    DockIcon {
        anchors.centerIn: parent
        width: plate.extent * 0.57
        height: width
        destination: plate.symbol
        ink: plate.ink
    }
}
