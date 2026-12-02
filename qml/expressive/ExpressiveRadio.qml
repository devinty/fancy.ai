import QtQuick
import QtQuick.Controls

RadioButton {
    id: radio
    spacing: Mui.spacing(1)
    padding: 9
    implicitHeight: Math.max(Mui.iconButton, implicitContentHeight + topPadding + bottomPadding)
    indicator: ExpressiveChoiceIndicator {
        anchors.left: parent.left
        anchors.leftMargin: radio.leftPadding
        anchors.verticalCenter: parent.verticalCenter
        checked: radio.checked
        ink: radio.checked ? Theme.dashboardAccent : Theme.dashboardMuted
        opacity: radio.enabled ? 1 : Mui.disabledOpacity
    }
    contentItem: ExpressiveText {
        text: radio.text
        leftPadding: Mui.icon + radio.spacing
        verticalAlignment: Text.AlignVCenter
        opacity: radio.enabled ? 1 : Mui.disabledOpacity
    }
    background: Rectangle {
        color: radio.visualFocus ? Theme.dashboardAccentContainer : "transparent"
        radius: AppShape.small
        border.width: radio.visualFocus ? 2 : 0
        border.color: Theme.dashboardAccent
    }
    Loader {
        anchors.fill: parent
        active: AlignmentDebug.enabled
        z: 120
        sourceComponent: AlignmentGuide { leftInset: radio.leftPadding; rightInset: radio.rightPadding; topInset: radio.topPadding; bottomInset: radio.bottomPadding }
    }
}
