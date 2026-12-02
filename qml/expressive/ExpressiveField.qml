import QtQuick
import QtQuick.Controls

TextField {
    id: field
    property color fill: Theme.dashboardContainerLow
    property bool dense: true
    property bool error: false
    implicitHeight: dense ? Mui.denseInput : Mui.input
    property int leadingSymbol: -1
    leftPadding: Mui.outlinedInputInset + (leadingSymbol >= 0 ? IconContext.glyph("input") + Mui.spacing(1) : 0)
    rightPadding: Mui.outlinedInputInset
    verticalAlignment: TextInput.AlignVCenter
    Icon {
        visible: field.leadingSymbol >= 0
        variant: "input"
        anchors.left: parent.left
        anchors.leftMargin: Mui.outlinedInputInset
        anchors.verticalCenter: parent.verticalCenter
        alignmentTarget: field
        alignmentContext: "field line"
        destination: field.leadingSymbol
        ink: Theme.dashboardMuted
    }
    font.family: Theme.dashboardFont
    font.pixelSize: Mui.type("body1")[0]
    color: enabled ? Theme.dashboardInk : Theme.mix(Theme.dashboardContainer, Theme.dashboardInk, Mui.disabledOpacity)
    placeholderTextColor: Theme.dashboardMuted
    selectionColor: Theme.dashboardAccent
    selectedTextColor: Theme.dashboardOnAccent
    Accessible.name: placeholderText
    background: Rectangle {
        property real focusShape: field.activeFocus ? 1 : 0
        Behavior on focusShape { enabled: Motion.spatial; MotionSpring { epsilon: 0.001 } }
        radius: AppShape.morph(AppShape.large, AppShape.medium, focusShape, width, height)
        color: field.activeFocus ? Theme.mix(field.fill, Theme.dashboardAccent, 0.07) : field.fill
        Behavior on color { ColorAnimation { duration: Motion.quick } }
        border.width: field.activeFocus ? 2 : 1
        border.color: field.error ? Theme.dashboardIncorrect : field.activeFocus ? Theme.dashboardAccent : Theme.divider
    }
    Loader {
        anchors.fill: parent
        active: AlignmentDebug.enabled
        z: 120
        sourceComponent: AlignmentGuide { baselineY: field.baselineOffset; leftInset: field.leftPadding; rightInset: field.rightPadding; topInset: field.topPadding; bottomInset: field.bottomPadding }
    }
}
