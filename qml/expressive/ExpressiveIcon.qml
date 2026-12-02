import QtQuick

Rectangle {
    id: plate
    required property int symbol
    property string variant: "heading"
    readonly property int extent: IconContext.plate(variant)
    property Item alignmentTarget: null
    property string alignmentContext: ""
    property color ink: Theme.dashboardAccent
    property bool organic: true
    implicitWidth: extent
    implicitHeight: extent
    radius: AppShape.clamp(AppShape.large, width, height)
    topLeftRadius: organic ? AppShape.clamp(AppShape.extraLarge, width, height) : radius
    bottomRightRadius: organic ? AppShape.clamp(AppShape.container, width, height) : radius
    color: Theme.dashboardAccentContainer

    readonly property bool plateSizeViolation: Math.abs(width - extent) > 0.5 || Math.abs(height - extent) > 0.5
    Loader {
        anchors.fill: parent
        active: AlignmentDebug.enabled && plate.plateSizeViolation
        sourceComponent: AlignmentGuide { outline: "#ff765b" }
    }

    Icon {
        anchors.centerIn: parent
        variant: plate.variant
        alignmentTarget: plate.alignmentTarget ?? plate
        alignmentContext: plate.alignmentContext || "plate"
        destination: plate.symbol
        ink: plate.ink
    }
}
