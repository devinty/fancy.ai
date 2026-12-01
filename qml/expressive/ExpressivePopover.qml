import QtQuick
import QtQuick.Controls

Popup {
    id: popover
    parent: Overlay.overlay
    property Item previousFocus: null
    property Item anchorItem: null
    property bool alignTrailing: false
    readonly property point origin: anchorItem ? anchorItem.mapToItem(parent, 0, 0) : Qt.point(0, 0)
    readonly property real below: origin.y + (anchorItem?.height ?? 0) + Theme.overlayGap

    x: anchorItem ? Theme.overlayPosition(origin.x + (alignTrailing ? anchorItem.width - width : 0), width, parent.width)
                  : (parent.width - width) / 2
    y: anchorItem ? Theme.overlayPosition(below + height <= parent.height - Theme.overlayGap
                                          ? below : origin.y - height - Theme.overlayGap, height, parent.height)
                  : (parent.height - height) / 2
    padding: Theme.overlayPadding
    focus: true
    dim: modal
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    Connections {
        target: popover
        function onAboutToShow() {
            popover.previousFocus = popover.parent?.Window.window?.activeFocusItem ?? null
        }
        function onClosed() {
            const previous = popover.previousFocus
            popover.previousFocus = null
            const window = popover.parent?.Window.window
            if (previous?.visible && previous.enabled && (!window?.activeFocusItem || window.activeFocusItem === window.contentItem))
                previous.forceActiveFocus(Qt.PopupFocusReason)
        }
    }

    Overlay.modal: Rectangle { color: Theme.scrim }
    background: ExpressiveSurface {
        color: Theme.overlayTone(popover.modal ? "dialogs" : "popups")
        radius: Theme.overlayRadius
        followOpacity: false
    }
    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.controlMotion }
    }
    exit: Transition {
        NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Theme.controlMotion }
    }
}
