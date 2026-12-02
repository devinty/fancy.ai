import QtQuick
import QtQuick.Layouts

ExpressiveSurface {
    id: chip
    required property string caption
    property int symbol: -1
    property real maximumWidth: Infinity
    property bool outlined: false
    implicitWidth: Math.min(maximumWidth, labelRow.implicitWidth + 2 * labelInset)
    implicitHeight: Mui.chipHeight
    readonly property int labelInset: Mui.spacing(1.5)
    width: implicitWidth
    height: implicitHeight
    radius: AppShape.full(width, height)
    role: "raised"
    followOpacity: false
    border.width: outlined ? 1 : 0
    border.color: Theme.divider
    Accessible.role: Accessible.StaticText
    Accessible.name: caption
    RowLayout {
        id: labelRow
        anchors.fill: parent
        anchors.leftMargin: chip.labelInset
        anchors.rightMargin: chip.labelInset
        spacing: Mui.spacing(0.5)
        Icon {
            visible: chip.symbol >= 0
            alignmentTarget: chipLabel
            alignmentContext: "chip label"
            destination: chip.symbol
            ink: Theme.dashboardAccent
            Layout.alignment: Qt.AlignVCenter
            variant: "status"
        }
        ExpressiveText {
            id: chipLabel
            text: chip.caption
            role: "body2"
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.alignment: Qt.AlignVCenter
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
    }
}
