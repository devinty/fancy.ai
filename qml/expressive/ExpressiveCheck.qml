import QtQuick
import QtQuick.Controls

CheckDelegate {
    id: check
    property bool wrapLabel: false
    implicitHeight: Math.max(Mui.menuRow, implicitContentHeight + topPadding + bottomPadding)
    hoverEnabled: true
    font.family: Theme.dashboardFont
    font.pixelSize: Theme.typeSize.label
    contentItem: ExpressiveText {
        text: check.text
        role: "label"
        rightPadding: check.indicator.width + Theme.spaceSmall
        verticalAlignment: Text.AlignVCenter
        wrapMode: check.wrapLabel ? Text.Wrap : Text.NoWrap
        elide: check.wrapLabel ? Text.ElideNone : Text.ElideRight
        opacity: check.enabled ? 1 : Mui.disabledOpacity
    }
    indicator: ExpressiveChoiceIndicator {
        anchors.right: parent.right
        anchors.rightMargin: check.rightPadding
        anchors.verticalCenter: parent.verticalCenter
        checked: check.checked
        multiple: true
        ink: check.checked ? Theme.dashboardAccent : Theme.dashboardMuted
        opacity: check.enabled ? 1 : Mui.disabledOpacity
    }
    background: Rectangle {
        radius: Theme.fieldRadius
        color: check.checked || check.hovered || check.highlighted ? Theme.dashboardAccentContainer : "transparent"
        Behavior on color { ColorAnimation { duration: Motion.quick } }
        border.width: check.visualFocus ? 2 : 0
        border.color: Theme.dashboardAccent
    }
    Loader {
        anchors.fill: parent
        active: AlignmentDebug.enabled
        z: 120
        sourceComponent: AlignmentGuide { leftInset: check.leftPadding; rightInset: check.rightPadding; topInset: check.topPadding; bottomInset: check.bottomPadding }
    }
}
