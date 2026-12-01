import QtQuick
import QtQuick.Layouts

ExpressiveSurface {
    id: tile
    required property string value
    property string caption
    property int symbol: -1
    property int iconExtent: 48
    property int valueSize: Theme.typeSize.metric
    property int inset: Theme.spaceMedium
    property color iconColor: Theme.dashboardAccent
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    implicitHeight: iconExtent + 2 * inset
    bottomRightRadius: Theme.dashboardInnerRadius
    Accessible.role: Accessible.StaticText
    Accessible.name: value + ", " + caption

    RowLayout {
        anchors.fill: parent
        anchors.margins: tile.inset
        spacing: tile.inset
        ExpressiveIcon { symbol: tile.symbol; extent: tile.iconExtent; ink: tile.iconColor }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 3
            ExpressiveText {
                Layout.fillWidth: true
                text: tile.value
                role: "metric"
                font.pixelSize: tile.valueSize
                elide: Text.ElideRight
            }
            ExpressiveText {
                Layout.fillWidth: true
                text: tile.caption
                role: "caption"
                elide: Text.ElideRight
            }
        }
    }
}
