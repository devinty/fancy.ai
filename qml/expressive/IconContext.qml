pragma Singleton
import QtQuick

QtObject {
    // [painted size, container size] in logical pixels. Zero means no plate.
    readonly property var variants: Object.freeze({
        metric: [40, 64], set: [28, 48],
        heading: [24, 32], action: [20, 0], toolbar: [24, 40],
        menu: [24, 0], input: [20, 0], navigation: [24, 0], status: [16, 0]
    })
    // Reserve room for the plate, padding, and text, then balance partial rows.
    function metricColumns(width, count, spacing) {
        const minimum = plate("metric") + Mui.spacing(15)
        const capacity = Math.max(1, Math.floor((width + spacing) / (minimum + spacing)))
        return Math.ceil(count / Math.ceil(count / capacity))
    }
    function glyph(variant) { return variants[variant][0] }
    function plate(variant) { return variants[variant][1] }
}
