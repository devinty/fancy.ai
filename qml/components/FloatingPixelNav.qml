import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ExpressiveSurface {
    id: nav
    required property int motion
    required property int selection
    property bool compact: false
    readonly property var destinations: [
        {label: "Dashboard", mode: 4, icon: 24}, {label: "Sets", mode: 1, icon: 1},
        {label: "Question Bank", mode: 0, icon: 31}, {label: "Simulator", mode: 2, icon: 14},
        {label: "Analytics", mode: 3, icon: 3}
    ]
    readonly property int activeIndex: destinations.findIndex(entry => entry.mode === selection)
    readonly property real itemWidth: (width - 20) / destinations.length
    signal navigate(int mode)

    role: "raised"
    opacityRole: "nav"
    implicitHeight: compact ? 63 : 84
    radius: height / 2

    Rectangle {
        visible: nav.activeIndex >= 0
        x: 10 + nav.itemWidth * Math.max(0, nav.activeIndex) + 3
        y: 7
        width: Math.max(0, nav.itemWidth - 6)
        height: parent.height - 14
        radius: height / 2
        color: Theme.dashboardAccent
        Behavior on x { NumberAnimation { duration: nav.motion; easing.type: Easing.OutCubic } }
        Behavior on width { NumberAnimation { duration: nav.motion; easing.type: Easing.OutCubic } }
    }

    Row {
        anchors.centerIn: parent
        Repeater {
            model: nav.destinations
            delegate: Button {
                id: tab
                required property var modelData
                required property int index
                readonly property bool selected: nav.activeIndex === index
                width: nav.itemWidth
                height: nav.height - 14
                text: modelData.label
                hoverEnabled: true
                Accessible.role: Accessible.PageTab
                Accessible.selected: selected

                background: Rectangle {
                    anchors.fill: parent
                    anchors.margins: 3
                    radius: tab.down ? 16 : height / 2
                    color: tab.selected
                        ? tab.down ? Theme.mix(Theme.dashboardAccent, Theme.dashboardOnAccent, 0.15) : "transparent"
                        : tab.hovered || tab.down ? Theme.dashboardContainerHighest : "transparent"
                    border.width: tab.visualFocus ? 2 : 0
                    border.color: tab.selected ? Theme.dashboardOnAccent : Theme.dashboardAccent
                    Behavior on color { ColorAnimation { duration: nav.motion } }
                    Behavior on radius { NumberAnimation { duration: nav.motion } }
                }
                contentItem: ColumnLayout {
                    spacing: 4
                    Item { Layout.fillHeight: true }
                    DockIcon {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: nav.compact ? 23 : 29
                        Layout.preferredHeight: width
                        destination: tab.modelData.icon
                        ink: tab.selected ? Theme.dashboardOnAccent : Theme.dashboardInk
                    }
                    ExpressiveText {
                        visible: !nav.compact
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        role: "label"
                        color: tab.selected ? Theme.dashboardOnAccent : Theme.dashboardInk
                        text: tab.text
                        elide: Text.ElideRight
                    }
                    Item { Layout.fillHeight: true }
                }
                SurfaceTooltip { visible: nav.compact && tab.hovered; text: tab.text }
                onClicked: nav.navigate(modelData.mode)
            }
        }
    }
}
