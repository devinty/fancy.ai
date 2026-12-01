import QtQuick

Item {
    default property alias actions: flow.data
    implicitHeight: flow.implicitHeight + 2 * Theme.spaceMedium
    Flow {
        id: flow
        readonly property real preferredWidth: children.reduce((sum, item) => sum + (item.visible ? item.width + spacing : 0), -spacing)
        x: parent.width - width - Theme.overlayPadding
        y: Theme.spaceMedium
        width: Math.max(0, Math.min(preferredWidth, parent.width - 2 * Theme.overlayPadding))
        spacing: Theme.spaceSmall
    }
}
