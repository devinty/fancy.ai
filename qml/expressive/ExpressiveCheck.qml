import QtQuick
import QtQuick.Controls

CheckDelegate {
    id: check
    implicitHeight: Theme.fieldHeight
    hoverEnabled: true
    font.family: Theme.dashboardFont
    font.pixelSize: Theme.typeSize.label
    contentItem: ExpressiveText {
        text: check.text
        role: "label"
        rightPadding: check.indicator.width + Theme.spaceSmall
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    indicator: Rectangle {
        x: check.width - check.rightPadding - width
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: Theme.iconMedium
        implicitHeight: width
        radius: 5
        border.color: Theme.dashboardAccent
        border.width: 1
        color: check.checked ? Theme.dashboardAccent : "transparent"
        ExpressiveText {
            anchors.centerIn: parent
            visible: check.checked
            text: "✓"
            color: Theme.dashboardOnAccent
        }
    }
    background: Rectangle {
        radius: Theme.fieldRadius
        color: check.checked || check.hovered || check.highlighted ? Theme.dashboardAccentContainer : "transparent"
        border.width: check.visualFocus ? 2 : 0
        border.color: Theme.dashboardAccent
    }
}
