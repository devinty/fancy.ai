import QtQuick
import QtQuick.Layouts

RowLayout {
    id: heading
    required property string title
    property string description: ""
    property int symbol: -1
    property int iconExtent: Theme.expressiveTouch
    property int titleSize: Theme.typeSize.display
    property string titleRole: "display"
    Layout.fillWidth: true
    spacing: Theme.spaceMedium
    ExpressiveIcon { visible: heading.symbol >= 0; symbol: heading.symbol; extent: heading.iconExtent }
    ColumnLayout {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        spacing: 4
        ExpressiveText {
            Layout.fillWidth: true
            text: heading.title
            role: heading.titleRole
            font.pixelSize: heading.titleSize
            wrapMode: Text.Wrap
            Accessible.role: Accessible.Heading
        }
        ExpressiveText {
            visible: text.length > 0
            Layout.fillWidth: true
            text: heading.description
            role: "caption"
            wrapMode: Text.Wrap
        }
    }
}
