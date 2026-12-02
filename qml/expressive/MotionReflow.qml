import QtQuick

Transition {
    enabled: Motion.spatial
    NumberAnimation { properties: "x,y"; duration: Motion.standard; easing.type: Motion.easing }
}
