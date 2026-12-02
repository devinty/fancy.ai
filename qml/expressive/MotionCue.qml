import QtQuick

QtObject {
    id: cue
    property real offset: 0
    property real opacity: 1
    property bool permitted: true

    function play(direction = 1, distance = Motion.travel) {
        if (!Motion.enabled || !permitted)
            return
        if (!settle.running) {
            offset = direction * distance
            opacity = Motion.spatial ? 0.90 : 0.94
        }
        settle.restart()
    }

    onPermittedChanged: if (!permitted) reset()
    function reset() {
        settle.stop()
        offset = 0
        opacity = 1
    }

    property Connections settings: Connections {
        target: Motion
        function onLevelChanged() { cue.reset() }
    }

    property ParallelAnimation settle: ParallelAnimation {
        NumberAnimation { target: cue; property: "offset"; to: 0; duration: Motion.standard; easing.type: Motion.recovery }
        NumberAnimation { target: cue; property: "opacity"; to: 1; duration: Motion.quick; easing.type: Motion.easing }
    }
}
