import QtQuick
import QtQuick.Layouts

ExpressiveSurface {
    id: tile
    required property string value
    property string caption
    property int symbol: -1
    readonly property int iconExtent: IconContext.plate("metric")
    property real inset: Mui.spacing(1.5)
    readonly property real iconGap: Mui.spacing(1.5)
    property int valueSize: Theme.typeSize.metric
    property color iconColor: Theme.dashboardAccent
    readonly property real contentFloor: Math.max(plate.visible ? iconExtent : 0, textGroup.implicitHeight) + 2 * inset
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    Layout.minimumHeight: contentFloor
    implicitHeight: contentFloor
    bottomRightRadius: Theme.dashboardInnerRadius
    Accessible.role: Accessible.StaticText
    Accessible.name: value + ", " + caption

    ExpressiveIcon {
        id: plate
        visible: tile.symbol >= 0
        x: tile.inset
        anchors.verticalCenter: textGroup.verticalCenter
        width: tile.iconExtent
        height: width
        variant: "metric"
        symbol: tile.symbol
        ink: tile.iconColor
        alignmentTarget: textGroup
        alignmentContext: "metric group"
    }

    ColumnLayout {
        id: textGroup
        anchors.left: parent.left
        anchors.leftMargin: tile.inset + (plate.visible ? plate.width + tile.iconGap : 0)
        anchors.right: parent.right
        anchors.rightMargin: tile.inset
        anchors.verticalCenter: parent.verticalCenter
        spacing: Mui.spacing(0.5)

        MotionMetric {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            value: tile.value
            role: "metric"
            font.pixelSize: tile.valueSize
            elide: Text.ElideRight
        }
        ExpressiveText {
            Layout.fillWidth: true
            visible: text.length > 0
            text: tile.caption
            role: "caption"
            Layout.minimumWidth: 0
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
        }
    }
}
