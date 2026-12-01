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
        radius: height / 2
        color: bar.track
    }
    contentItem: Item {
        clip: true
        Rectangle {
            width: parent.width * (bar.indeterminate ? 0.26 : bar.visualPosition)
            height: parent.height
            x: bar.indeterminate && Theme.reducedMotion ? (parent.width - width) / 2 : 0
            radius: height / 2
            color: bar.ink
            NumberAnimation on x {
                running: bar.visible && bar.indeterminate && !Theme.reducedMotion
                from: -parent.width * 0.26
                to: parent.width
                loops: Animation.Infinite
                duration: 1250
            }
        }
    }
}
