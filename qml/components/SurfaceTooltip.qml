import QtQuick
import QtQuick.Controls

ToolTip {
    id: tip
    delay: 450
    font.family: Theme.dashboardFont
    font.pixelSize: Theme.typeSize.caption
    contentItem: Label { text: tip.text; font: tip.font; color: Theme.dashboardInk }
    background: ExpressiveSurface { role: "highest"; radius: Theme.fieldRadius; followOpacity: false }
}
