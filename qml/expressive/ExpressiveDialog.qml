import QtQuick
import QtQuick.Controls

Dialog {
    id: dialog
    parent: Overlay.overlay
    property Item previousFocus: null
    property Item trigger: null
    property Item body: null
    readonly property bool anchored: trigger !== null
    OverlayPlacement {
        id: placement
        host: dialog.parent
        anchor: dialog.trigger
        tracking: dialog.visible
        panelWidth: dialog.width
        panelHeight: dialog.height
        trailing: true
    }
    x: placement.x
    y: placement.y
    margins: Theme.overlayGap
    implicitHeight: Math.min((parent?.height ?? 0) - 2 * Theme.overlayGap,
                             implicitContentHeight + topPadding + bottomPadding + implicitHeaderHeight + implicitFooterHeight
                             + (title.length > 0 ? spacing : 0) + (footer ? spacing : 0))
    z: Mui.stacking.modal
    focus: true
    modal: !anchored
    dim: modal
    closePolicy: anchored ? Popup.CloseOnEscape | Popup.CloseOnPressOutside : Popup.CloseOnEscape
    padding: Theme.overlayPadding
    spacing: Theme.spaceSmall

    function openAt(control) {
        trigger = control
        open()
    }

    onClosed: trigger = null

    Connections {
        target: dialog
        function onAboutToShow() {
            dialog.previousFocus = dialog.parent?.Window.window?.activeFocusItem ?? null
        }
        function onClosed() {
            const previous = dialog.previousFocus
            dialog.previousFocus = null
            const window = dialog.parent?.Window.window
            if (previous?.visible && previous.enabled && (!window?.activeFocusItem || window.activeFocusItem === window.contentItem))
                previous.forceActiveFocus(Qt.PopupFocusReason)
        }
    }

    Connections {
        target: dialog.trigger
        function onVisibleChanged() {
            if (dialog.visible && !dialog.trigger?.visible)
                dialog.close()
        }
    }

    Overlay.modal: Rectangle {
        color: Theme.scrim
        Behavior on opacity { NumberAnimation { duration: Motion.quick; easing.type: Motion.easing } }
    }
    background: ExpressiveSurface {
        color: Theme.overlayTone(dialog.anchored ? "popups" : "dialogs",
                                 dialog.anchored ? Mui.overlayElevation.menu : Mui.overlayElevation.dialog)
        radius: AppShape.clamp(dialog.anchored ? AppShape.extraLarge : AppShape.container, width, height)
        followOpacity: false
    }
    header: ExpressiveText {
        visible: dialog.title.length > 0
        text: dialog.title
        role: "title"
        wrapMode: Text.Wrap
        leftPadding: Theme.overlayPadding
        rightPadding: Theme.overlayPadding
        topPadding: Theme.overlayPadding
    }
    contentItem: ScrollView {
        id: viewport
        implicitWidth: dialog.body?.implicitWidth ?? 0
        implicitHeight: dialog.body?.implicitHeight ?? 0
        contentWidth: availableWidth
        contentHeight: implicitHeight
        clip: true
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        Binding {
            target: dialog.body
            property: "parent"
            value: viewport.contentItem.contentItem
            when: dialog.body !== null
        }
        Binding {
            target: dialog.body
            property: "width"
            value: dialog.availableWidth
            when: dialog.body !== null
        }
    }
    transformOrigin: placement.origin
    Component.onCompleted: scale = Motion.popupScale
    enter: OverlayMotion {}
    exit: OverlayMotion { closing: true }
}
