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
    readonly property real inset: Mui.spacing(1)
    readonly property real itemWidth: (width - 2 * inset) / destinations.length
    signal navigate(int mode)

    role: "raised"
    opacityRole: "nav"
    implicitHeight: compact ? 63 : 84
    radius: AppShape.full(width, height)

    readonly property real targetInset: compact || activeIndex < 0 ? 8
        : Math.max(5, 21 - destinations[activeIndex].label.length)
    property real visualIndex: Math.max(0, activeIndex)
    property real visualInset: targetInset
    Behavior on visualIndex { enabled: Motion.spatial && nav.visible; MotionSpring {} }
    Behavior on visualInset { enabled: Motion.spatial && nav.visible; MotionSpring {} }

    Rectangle {
        id: selectedPill
        visible: nav.activeIndex >= 0
        x: nav.inset + nav.itemWidth * (Math.max(0, Math.min(nav.destinations.length - 1, nav.visualIndex)) + 0.5) - width / 2
        y: nav.inset
        width: Math.max(0, nav.itemWidth - nav.visualInset)
        height: parent.height - 2 * nav.inset
        radius: AppShape.full(width, height)
        color: Theme.dashboardAccent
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
                readonly property real centerOnIsland: nav.inset + nav.itemWidth * (index + 0.5)
                readonly property bool onPill: pillCovers(0)
                function pillCovers(halfWidth) {
                    return selectedPill.visible && centerOnIsland - halfWidth >= selectedPill.x
                        && centerOnIsland + halfWidth <= selectedPill.x + selectedPill.width
                }
                width: nav.itemWidth
                height: nav.height - 2 * nav.inset
                text: modelData.label
                padding: 0
                hoverEnabled: true
                Accessible.role: Accessible.PageTab
                Accessible.selected: selected

                background: Rectangle {
                    anchors.fill: parent
                    anchors.margins: 3
                    property real pressShape: tab.down ? 1 : 0
                    Behavior on pressShape { enabled: Motion.spatial; MotionSpring { epsilon: 0.001 } }
                    radius: AppShape.morph(Infinity, AppShape.large, pressShape, width, height)
                    color: tab.onPill
                        ? tab.down ? Theme.mix(Theme.dashboardAccent, Theme.dashboardOnAccent, 0.15) : "transparent"
                        : tab.hovered || tab.down ? Theme.dashboardContainerHighest : "transparent"
                    border.width: tab.visualFocus ? 2 : 0
                    border.color: tab.selected ? Theme.dashboardOnAccent : Theme.dashboardAccent
                    Behavior on color { ColorAnimation { duration: Motion.quick } }
                }
                contentItem: ColumnLayout {
                    spacing: Mui.spacing(0.5)
                    Item { Layout.fillHeight: true }
                    Icon {
                        id: navGlyph
                        Layout.alignment: Qt.AlignHCenter
                        variant: "navigation"
                        alignmentTarget: navGlyph
                        alignmentContext: "nav icon slot"
                        destination: tab.modelData.icon
                        ink: tab.pillCovers(width / 2) ? Theme.dashboardOnAccent : Theme.dashboardInk
                    }
                    ExpressiveText {
                        visible: !nav.compact
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        role: "label"
                        alignmentContext: "navigation label"
                        font.pixelSize: nav.itemWidth < Mui.spacing(13) ? Mui.type("caption")[0] : Mui.type("label")[0]
                        color: tab.pillCovers(Math.min(width, implicitWidth) / 2) ? Theme.dashboardOnAccent : Theme.dashboardInk
                        opacity: tab.selected ? 1 : 0.84
                        Behavior on opacity { NumberAnimation { duration: Motion.quick } }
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
