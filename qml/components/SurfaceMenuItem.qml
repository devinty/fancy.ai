import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ItemDelegate {
    id: entry
    signal triggered
    property bool expressive: true
    Layout.fillWidth: true
    Accessible.role: Accessible.MenuItem
    onClicked: {
        if (parent && typeof parent.dismiss === "function")
            parent.dismiss()
        triggered()
    }
    font.family: expressive ? Theme.dashboardFont : Theme.bodyFamily
    font.pixelSize: 13
    implicitHeight: 36
    verticalPadding: 8
    leftPadding: 13
    Accessible.name: text
    contentItem: Label {
        text: entry.text
        font: entry.font
        color: entry.expressive ? Theme.dashboardInk : Theme.materialText
        opacity: entry.enabled ? 1 : 0.5
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    background: Surface {
        fillColor: entry.expressive ? Theme.dashboardAccent : Theme.materialAccent
        fillOpacity: entry.hovered || entry.visualFocus || entry.highlighted || (entry.expressive && entry.checked) ? 0.12 : 0
        border.width: 0
        radius: entry.expressive ? 11 : 6
        glowOnHover: false
        Rectangle {
            visible: !entry.expressive && (entry.highlighted || entry.checked)
            x: 3; width: 2; height: parent.height - 10
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.materialAccent
        }
    }
}
