import QtQuick
import QtQuick.Shapes
import "IconPaths.js" as Paths

Item {
    id: icon
    required property int destination
    required property color ink
    property string variant: "heading"
    readonly property int size: IconContext.glyph(variant)
    property Item alignmentTarget: null
    property string alignmentContext: ""
    // Debug geometry is expressed in the icon's own slot coordinates.
    function targetCenterY() {
        const target = alignmentTarget
        if (!target)
            return height / 2
        for (let item = target; item; item = item.parent) {
            // Explicit reads make mapping reactive when either a label or its layout moves.
            if (!Number.isFinite(item.y + item.height))
                return height / 2
        }
        for (let item = icon; item; item = item.parent) {
            if (!Number.isFinite(item.y + item.height))
                return height / 2
        }
        return target.mapToItem(icon, 0, target.opticalCenterY ?? target.height / 2).y
    }
    implicitWidth: size
    implicitHeight: size
    Accessible.ignored: true

    readonly property var glyph: Paths.glyphs[destination] ?? ["", "", 0, 0, 0, 0]
    readonly property real extent: Math.max(0, Math.min(size, width, height))
    readonly property real unit: extent / Math.max(1, glyph[4], glyph[5])
    readonly property bool sizeViolation: glyph[4] > 0 && Math.abs(extent - size) > 0.5
    readonly property rect glyphBounds: Qt.rect((width - glyph[4] * unit) / 2,
                                               (height - glyph[5] * unit) / 2,
                                               glyph[4] * unit, glyph[5] * unit)

    Item {
        id: viewport
        width: 24
        height: width
        scale: icon.extent / width
        anchors.centerIn: parent
        Shape {
            id: artwork
            width: 18
            height: 18
            anchors.centerIn: parent
            preferredRendererType: Shape.CurveRenderer
            scale: icon.unit * viewport.width / Math.max(1, icon.extent)
            ShapePath {
                strokeWidth: 1.45
                strokeColor: icon.glyph[0].length ? icon.ink : "transparent"
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: icon.glyph[0] }
            }
            ShapePath {
                strokeColor: "transparent"
                fillColor: icon.ink
                PathSvg { path: icon.glyph[1] }
            }
            transform: Translate {
                x: (9 - icon.glyph[2] - icon.glyph[4] / 2) * artwork.scale
                y: (9 - icon.glyph[3] - icon.glyph[5] / 2) * artwork.scale
            }
        }
        Loader { anchors.fill: parent; active: AlignmentDebug.enabled; sourceComponent: AlignmentGuide { outline: icon.sizeViolation ? "#ff765b" : "#49d8ff" } }
    }

    Rectangle {
        visible: AlignmentDebug.enabled && icon.glyph[4] > 0
        x: icon.glyphBounds.x
        y: icon.glyphBounds.y
        width: icon.glyphBounds.width
        height: icon.glyphBounds.height
        z: 100
        color: "transparent"
        border.color: "#80eb83"
    }
    Loader {
        active: AlignmentDebug.enabled && icon.glyph[4] > 0
        anchors.fill: parent
        z: 130
        sourceComponent: AlignmentGuide {
            outline: icon.sizeViolation ? "#ff765b" : "transparent"
            targetY: icon.targetCenterY()
            targetContext: icon.variant + " " + icon.extent.toFixed(1) + "/" + icon.size + "px"
                + (icon.alignmentContext ? " · " + icon.alignmentContext : "")
            glyphCenterY: icon.glyphBounds.y + icon.glyphBounds.height / 2
        }
    }
}
