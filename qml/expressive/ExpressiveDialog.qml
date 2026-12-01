import QtQuick
import QtQuick.Controls

Dialog {
    id: dialog
    parent: Overlay.overlay
    property Item previousFocus: null
    property Item trigger: null
    property Item body: null
    readonly property bool anchored: trigger !== null
    readonly property point origin: trigger ? trigger.mapToItem(parent, 0, 0) : Qt.point(0, 0)
    readonly property real below: origin.y + (trigger?.height ?? 0) + Theme.overlayGap

    x: anchored ? Theme.overlayPosition(origin.x + trigger.width - width, width, parent.width)
                : (parent.width - width) / 2
    y: anchored ? Theme.overlayPosition(below + height <= parent.height - Theme.overlayGap
                                        ? below : origin.y - height - Theme.overlayGap, height, parent.height)
                : (parent.height - height) / 2
    implicitHeight: Math.min((parent?.height ?? 0) - 2 * Theme.overlayGap,
                             implicitContentHeight + topPadding + bottomPadding + implicitHeaderHeight + implicitFooterHeight
                             + (header?.visible ? spacing : 0) + (footer?.visible ? spacing : 0))
    focus: true
    modal: !anchored
    dim: modal
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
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

    Overlay.modal: Rectangle { color: Theme.scrim }
    background: ExpressiveSurface {
        color: Theme.overlayTone(dialog.anchored ? "popups" : "dialogs")
        radius: Theme.overlayRadius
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
            value: viewport.availableWidth
            when: dialog.body !== null
        }
    }
    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.controlMotion }
    }
    exit: Transition {
        NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Theme.controlMotion }
    }
}
