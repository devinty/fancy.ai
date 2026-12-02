import QtQuick

Item {
    id: indicator
    required property bool checked
    property bool multiple: false
    property color ink: Theme.dashboardAccent
    implicitWidth: Mui.icon
    implicitHeight: Mui.icon

    Rectangle {
        anchors.centerIn: parent
        width: Mui.icon - Mui.spacing(0.5)
        height: width
        radius: indicator.multiple ? AppShape.extraSmall : AppShape.full(width, height)
        color: indicator.multiple && indicator.checked ? indicator.ink : "transparent"
        border.width: 2
        border.color: indicator.ink
        Behavior on color { ColorAnimation { duration: Motion.quick } }

        Rectangle {
            anchors.centerIn: parent
            width: Mui.spacing(1)
            height: width
            radius: AppShape.full(width, height)
            color: indicator.ink
            visible: !indicator.multiple
            opacity: indicator.checked ? 1 : 0
            scale: !Motion.spatial || indicator.checked ? 1 : 0.65
            Behavior on opacity { NumberAnimation { duration: Motion.quick } }
            Behavior on scale { enabled: Motion.spatial; MotionSpring { epsilon: 0.001 } }
        }
        Icon {
            anchors.centerIn: parent
            variant: "status"
            visible: indicator.multiple
            destination: 16
            ink: Theme.luminance(indicator.ink) > 0.179 ? "#241b2f" : "white"
            opacity: indicator.checked ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Motion.quick } }
        }
    }
}
