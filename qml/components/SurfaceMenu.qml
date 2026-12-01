import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ExpressivePopover {
    id: menu
    default property alias entries: entriesLayout.data
    alignTrailing: true
    padding: 5
    width: Math.min(parent.width - 2 * Theme.overlayGap, Math.max(220, entriesLayout.implicitWidth + 10))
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
            spacing: 2
            function dismiss() { menu.close() }
        }
    }

}
