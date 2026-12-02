import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ItemDelegate {
    id: entry
    signal triggered
    property int symbol: -1
    property bool opensOverlay: false
    property bool expressive: true
    property bool dense: false
    Layout.fillWidth: true
    Accessible.role: Accessible.MenuItem
    Keys.onReturnPressed: if (enabled) clicked()
    Keys.onEnterPressed: if (enabled) clicked()
    onClicked: {
        if (parent && typeof parent.dismiss === "function")
            parent.dismiss(opensOverlay)
        triggered()
    }
    font.family: expressive ? Theme.dashboardFont : Theme.bodyFamily
    font.pixelSize: Mui.type(dense ? "body2" : "body1")[0]
    implicitHeight: dense ? Mui.denseMenuRow : Mui.menuRow
    verticalPadding: dense ? 4 : 6
    leftPadding: Mui.spacing(2)
    rightPadding: Mui.spacing(2)
    Accessible.name: text
    contentItem: RowLayout {
        spacing: Mui.spacing(1)
        opacity: entry.enabled ? 1 : Mui.disabledOpacity
        Icon {
            visible: entry.symbol >= 0
            variant: "menu"
            Layout.alignment: Qt.AlignVCenter
            alignmentTarget: menuLabel
            alignmentContext: "menu label"
            destination: entry.symbol
            ink: Theme.dashboardMuted
        }
        ExpressiveText {
            id: menuLabel
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: entry.text
            role: entry.dense ? "body2" : "body1"
            alignmentContext: "menu label"
            font: entry.font
            color: entry.expressive ? Theme.dashboardInk : Theme.materialText
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
    }
    background: Surface {
        fillColor: entry.expressive ? Theme.dashboardAccent : Theme.materialAccent
        fillOpacity: entry.hovered || entry.visualFocus || entry.highlighted || (entry.expressive && entry.checked) ? (entry.highlighted || entry.checked ? Mui.selected(Theme.dark)
            : entry.visualFocus ? Mui.focusOpacity : Mui.hover(Theme.dark)) : 0
        Behavior on fillOpacity { NumberAnimation { duration: Motion.quick; easing.type: Motion.easing } }
        border.width: 0
        // Inset only the state layer. Preserve the MUI MenuItem hit area and text padding.
        x: AppShape.small
        width: Math.max(0, entry.width - 2 * AppShape.small)
        radius: AppShape.clamp(AppShape.medium, width, height)
        glowOnHover: false
        Rectangle {
            visible: !entry.expressive && (entry.highlighted || entry.checked)
            x: 3; width: 2; height: parent.height - 10
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.materialAccent
        }
    }
    Loader {
        anchors.fill: parent
        active: AlignmentDebug.enabled
        z: 120
        sourceComponent: AlignmentGuide { leftInset: entry.leftPadding; rightInset: entry.rightPadding; topInset: entry.topPadding; bottomInset: entry.bottomPadding }
    }
}
