import QtQuick
import QtQuick.Layouts

RowLayout {
    id: group
    required property var options
    required property int currentIndex
    property bool iconOnly: false
    property bool showIcons: true
    property bool distribute: true
    signal activated(int index)

    spacing: Theme.spaceExtraSmall / 2
    Accessible.role: Accessible.PageTabList

    function focusNeighbor(from, direction) {
        for (let offset = 1; offset <= group.options.length; ++offset) {
            const index = (from + direction * offset + group.options.length) % group.options.length
            const button = buttons.itemAt(index)
            if (button?.enabled) {
                button.forceActiveFocus(Qt.TabFocusReason)
                return
            }
        }
    }

    Repeater {
        id: buttons
        model: group.options
        ExpressiveButton {
            required property int index
            required property var modelData
            Layout.fillWidth: group.distribute
            Layout.preferredWidth: group.distribute ? 1 : implicitWidth
            Layout.minimumWidth: 0
            text: modelData.label
            label: group.iconOnly ? "" : text
            symbol: group.showIcons ? (modelData.icon ?? -1) : -1
            segment: group.options.length < 2 ? "" : index === 0 ? "start"
                : index === group.options.length - 1 ? "end" : "middle"
            filled: group.currentIndex === index
            enabled: modelData.enabled ?? true
            Accessible.role: Accessible.PageTab
            Accessible.selected: filled
            Keys.onLeftPressed: group.focusNeighbor(index, -1)
            Keys.onRightPressed: group.focusNeighbor(index, 1)
            Keys.onReturnPressed: group.activated(index)
            Keys.onEnterPressed: group.activated(index)
            onClicked: group.activated(index)
        }
    }
}
