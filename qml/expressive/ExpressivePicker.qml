import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ExpressivePopover {
    id: picker
    required property string caption
    required property var options
    required property var selection
    property bool multiple: true
    property var displayOption: value => value
    signal picked(string value)
    signal cleared()

    width: Math.min(parent.width - 2 * Theme.overlayGap, Math.max(300, anchorItem?.width ?? 0))
    height: Math.min(348, parent.height - 2 * Theme.overlayGap)
    padding: Theme.spaceMedium
    onAboutToShow: search.clear()
    onOpened: search.forceActiveFocus()
    contentItem: ColumnLayout {
        spacing: Theme.spaceSmall
        ExpressiveText { text: picker.caption; role: "title"; Layout.fillWidth: true; wrapMode: Text.Wrap }
        ExpressiveField {
            id: search
            Layout.fillWidth: true
            placeholderText: "Search " + picker.caption.toLowerCase() + "…"
            Keys.onDownPressed: {
                if (optionsList.count) {
                    optionsList.currentIndex = 0
                    optionsList.forceActiveFocus()
                }
            }
        }
        ExpressiveText { visible: !optionsList.count; text: "No matching options."; role: "caption" }
        ListView {
            id: optionsList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: picker.options.filter(value => picker.displayOption(value).toLowerCase().includes(search.text.trim().toLowerCase()))
            ScrollBar.vertical: ScrollBar {}
            Keys.onUpPressed: event => {
                if (currentIndex === 0) {
                    search.forceActiveFocus(Qt.TabFocusReason)
                    event.accepted = true
                } else
                    event.accepted = false
            }
            Keys.onReturnPressed: if (currentItem) currentItem.clicked()
            Keys.onEnterPressed: if (currentItem) currentItem.clicked()
            delegate: ExpressiveCheck {
                required property string modelData
                width: optionsList.width
                text: picker.displayOption(modelData)
                wrapLabel: true
                checked: picker.selection.includes(modelData)
                highlighted: optionsList.activeFocus && ListView.isCurrentItem
                onClicked: {
                    picker.picked(modelData)
                    if (!picker.multiple)
                        picker.close()
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            ExpressiveButton {
                text: "Clear selection"
                enabled: picker.selection.length > 0
                onClicked: picker.cleared()
            }
            Item { Layout.fillWidth: true }
            ExpressiveButton { text: "Done"; filled: true; onClicked: picker.close() }
        }
    }
}
