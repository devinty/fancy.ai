import QtQuick

Rectangle {
    implicitHeight: Mui.spacing(2)
    radius: AppShape.small
    color: Theme.dashboardContainerHighest
    opacity: 0.7
    Accessible.ignored: true

    SequentialAnimation on opacity {
        running: parent.visible && Motion.spatial
        loops: Animation.Infinite
        NumberAnimation { from: 0.9; to: 0.45; duration: Motion.loadingCycle / 2; easing.type: Motion.easing }
        NumberAnimation { from: 0.45; to: 0.9; duration: Motion.loadingCycle / 2; easing.type: Motion.easing }
    }
}
