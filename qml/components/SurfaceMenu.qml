import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ExpressivePopover {
    id: menu
    default property alias entries: entriesLayout.data
    alignTrailing: true
    horizontalPadding: 0
    verticalPadding: Mui.spacing(1)
    onOpened: entriesLayout.moveFocus(1, true)
    onClosed: handingOff = false
    width: Math.min(parent.width - 2 * Theme.overlayGap, Math.max(Mui.spacing(24), entriesLayout.implicitWidth))
    height: Math.min(parent.height - 2 * Theme.overlayGap, entriesLayout.implicitHeight + topPadding + bottomPadding)

    contentItem: ScrollView {
        id: viewport
        clip: true
        contentWidth: availableWidth
        contentHeight: entriesLayout.implicitHeight
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        ColumnLayout {
            id: entriesLayout
            width: viewport.availableWidth
            spacing: 0
            function moveFocus(direction, edge = false) {
                const items = children.filter(item => item.visible && item.enabled && typeof item.clicked === "function")
                if (!items.length)
                    return
                const current = edge ? -1 : items.findIndex(item => item.activeFocus)
                const index = current < 0 ? (direction > 0 ? 0 : items.length - 1)
                    : (current + direction + items.length) % items.length
                const entry = items[index]
                entry.forceActiveFocus(Qt.TabFocusReason)
                const scroll = viewport.contentItem
                if (entry.y < scroll.contentY)
                    scroll.contentY = entry.y
                else if (entry.y + entry.height > scroll.contentY + scroll.height)
                    scroll.contentY = Math.max(0, entry.y + entry.height - scroll.height)
            }
            Keys.onDownPressed: moveFocus(1)
            Keys.onUpPressed: moveFocus(-1)
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Home || event.key === Qt.Key_End) {
                    moveFocus(event.key === Qt.Key_Home ? 1 : -1, true)
                    event.accepted = true
                }
            }
            function dismiss(opensOverlay) {
                menu.handingOff = opensOverlay
                menu.close()
            }
        }
    }

}
