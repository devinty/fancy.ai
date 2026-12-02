import QtQuick
import QtQuick.Controls

ProgressBar {
    id: bar
    property color track: Theme.dashboardContainerHighest
    property color ink: Theme.dashboardAccent
    property int thickness: Theme.progressHeight
    padding: 0
    background: Rectangle {
        implicitHeight: bar.thickness
        implicitWidth: 72
        radius: AppShape.full(width, height)
        color: bar.track
    }
    contentItem: Item {
        clip: true
        property real progressPosition: bar.visualPosition
        Behavior on progressPosition { enabled: Motion.spatial && !bar.indeterminate; MotionSpring { epsilon: 0.001 } }
        Rectangle {
            width: parent.width * (bar.indeterminate ? 0.26 : Math.max(0, Math.min(1, parent.progressPosition)))
            height: parent.height
            x: bar.indeterminate && !Motion.spatial ? (parent.width - width) / 2 : 0
            radius: AppShape.full(width, height)
            color: bar.ink
            NumberAnimation on x {
                running: bar.visible && bar.indeterminate && Motion.spatial
                from: -parent.width * 0.26
                to: parent.width
                loops: Animation.Infinite
                duration: Motion.loadingCycle
            }
        }
    }
}
