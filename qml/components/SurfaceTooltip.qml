import QtQuick
import QtQuick.Controls

ToolTip {
    id: tip
    delay: 100
    z: Mui.stacking.tooltip
    horizontalPadding: Mui.spacing(1)
    verticalPadding: Mui.spacing(0.5)
    enter: Transition {
        NumberAnimation { property: "opacity"; from: Motion.enabled ? 0.5 : 1; to: 1; duration: Motion.quick; easing.type: Motion.easing }
    }
    exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Motion.exit } }
    font.family: Theme.dashboardFont
    font.pixelSize: Theme.typeSize.caption
    contentItem: Label { text: tip.text; font: tip.font; color: Theme.dashboardInk }
    background: ExpressiveSurface { role: "highest"; radius: AppShape.clamp(AppShape.medium, width, height); followOpacity: false }
}
