import QtQuick
import QtQuick.Controls

Popup {
    id: popover
    readonly property Item overlayHost: Overlay.overlay
    parent: overlayHost
    property bool requestedOpen: false
    property Item previousFocus: null
    property Item anchorItem: null
    property bool alignTrailing: false
    property bool handingOff: false
    OverlayPlacement {
        id: placement
        host: popover.overlayHost
        anchor: popover.anchorItem
        tracking: popover.visible
        panelWidth: popover.width
        panelHeight: popover.height
        trailing: popover.alignTrailing
    }
    readonly property point localPosition: parent && overlayHost && parent !== overlayHost
        ? overlayHost.mapToItem(parent, placement.x, placement.y) : Qt.point(placement.x, placement.y)
    x: localPosition.x
    y: localPosition.y
    margins: Theme.overlayGap
    readonly property real anchorWidth: placement.anchorBounds.width
    readonly property real availableAnchorHeight: Math.max(placement.spaceAbove, placement.spaceBelow)
    padding: Theme.overlayPadding
    z: Mui.stacking.modal
    focus: true
    dim: modal
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    Connections {
        target: popover
        function onAboutToShow() {
            popover.requestedOpen = true
            popover.previousFocus = popover.parent?.Window.window?.activeFocusItem ?? null
        }
        function onAboutToHide() { popover.requestedOpen = false }
        function onClosed() {
            const previous = popover.previousFocus
            popover.previousFocus = null
            const window = popover.parent?.Window.window
            if (previous?.visible && previous.enabled && (!window?.activeFocusItem || window.activeFocusItem === window.contentItem))
                previous.forceActiveFocus(Qt.PopupFocusReason)
        }
    }

    Connections {
        target: popover.anchorItem
        function onVisibleChanged() {
            if (popover.visible && !popover.anchorItem?.visible)
                popover.close()
        }
    }

    Overlay.modal: Rectangle {
        color: Theme.scrim
        Behavior on opacity { NumberAnimation { duration: Motion.quick; easing.type: Motion.easing } }
    }
    background: ExpressiveSurface {
        color: Theme.overlayTone(popover.modal ? "dialogs" : "popups",
                                 popover.modal ? Mui.overlayElevation.dialog : Mui.overlayElevation.menu)
        radius: AppShape.clamp(popover.modal ? AppShape.container : AppShape.extraLarge, width, height)
        followOpacity: false
    }
    transformOrigin: placement.origin
    Component.onCompleted: scale = Motion.popupScale
    enter: OverlayMotion {}
    exit: OverlayMotion { closing: true; instantaneous: popover.handingOff }
}
