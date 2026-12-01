import QtQuick
import QtQuick.Effects

Rectangle {
    id: surface
    property string materialRole: "cards"
    property color fillColor: Theme.dashboardContainer
    property real fillOpacity: Theme.dashboardOpacity(materialRole)
    property color borderColor: Theme.dashboardAccent
    property real borderOpacity: Theme.settings.borders
    property bool blurEnabled: false
    property real blurRadius: Theme.popupBlur
    property bool glowOnHover: false
    property bool highlightBorder: false
    readonly property bool glow: !Theme.reducedMotion && (highlightBorder || glowOnHover && hover.hovered)
    readonly property bool backdropBlur: blurEnabled && visible && !!Theme.backdrop && GraphicsInfo.api !== GraphicsInfo.Software

    radius: Theme.materialRadius
    color: backdropBlur ? "transparent" : Qt.rgba(fillColor.r, fillColor.g, fillColor.b, fillColor.a * fillOpacity)
    border.width: highlightBorder ? 1 : 0
    readonly property color effectiveEdge: glow ? Qt.lighter(borderColor, 1.55) : borderColor
    border.color: Qt.rgba(effectiveEdge.r, effectiveEdge.g, effectiveEdge.b, effectiveEdge.a * borderOpacity)
    Behavior on border.color { ColorAnimation { duration: Theme.reducedMotion ? 0 : 150 } }

    HoverHandler { id: hover; enabled: surface.glowOnHover }

    Loader {
        anchors.fill: parent
        active: surface.backdropBlur
        sourceComponent: Item {
            anchors.fill: parent
            layer.enabled: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: roundedMask
            }
            ShaderEffectSource {
                id: captured
                anchors.fill: parent
                sourceItem: Theme.backdrop
                sourceRect: {
                    const origin = surface.mapToItem(Theme.backdrop, 0, 0)
                    return Qt.rect(origin.x, origin.y, surface.width, surface.height)
                }
                hideSource: false
                visible: false
            }
            MultiEffect {
                anchors.fill: parent
                source: captured
                autoPaddingEnabled: false
                blurEnabled: true
                blurMax: 40
                blur: surface.blurRadius / 40
            }
            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(surface.fillColor.r, surface.fillColor.g, surface.fillColor.b,
                               surface.fillColor.a * surface.fillOpacity)
                border.width: surface.border.width
                border.color: surface.border.color
                radius: surface.radius
            }
        }
    }
    Rectangle {
        id: roundedMask
        anchors.fill: parent
        radius: surface.radius
        visible: false
        layer.enabled: surface.backdropBlur
    }
}
