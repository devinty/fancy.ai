import QtQuick
import QtQuick.Layouts

RowLayout {
    id: heading
    required property string title
    property string description: ""
    property int symbol: -1
    readonly property int iconExtent: IconContext.plate("heading")
    property int titleSize: Theme.typeSize.display
    property string titleRole: "display"
    Layout.fillWidth: true
    spacing: Theme.spaceMedium
    Item {
        visible: heading.symbol >= 0
        Layout.alignment: Qt.AlignTop
        implicitWidth: heading.iconExtent
        implicitHeight: titleSlot.implicitHeight

        ExpressiveIcon {
            anchors.centerIn: parent
            alignmentTarget: titleText
            alignmentContext: "heading"
            symbol: heading.symbol
        }
    }
    ColumnLayout {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.alignment: Qt.AlignVCenter
        spacing: Mui.spacing(0.5)
        Item {
            id: titleSlot
            Layout.fillWidth: true
            implicitHeight: Math.max(titleText.implicitHeight, heading.symbol >= 0 ? heading.iconExtent : 0)
            ExpressiveText {
                id: titleText
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: heading.title
                role: heading.titleRole
                font.pixelSize: heading.titleSize
                wrapMode: Text.Wrap
                Accessible.role: Accessible.Heading
            }
        }
        ExpressiveText {
            visible: text.length > 0
            Layout.fillWidth: true
            verticalAlignment: Text.AlignVCenter
            text: heading.description
            role: "caption"
            wrapMode: Text.Wrap
        }
    }
}
