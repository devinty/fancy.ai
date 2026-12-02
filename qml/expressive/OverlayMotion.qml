import QtQuick

Transition {
    property bool closing: false
    property bool instantaneous: false
    NumberAnimation {
        property: "scale"
        to: closing ? Motion.popupScale : 1
        duration: instantaneous ? 0 : closing ? Motion.exit : Motion.enter
        easing.type: Easing.BezierSpline
        easing.bezierCurve: closing ? Mui.leaveCurve : Mui.enterCurve
    }
}
