import QtQuick

QtObject {
    property bool dark: true
    property int preset: 0

    readonly property var presets: [
        { name: "Glacier", hue: 0.59, lightAccent: "#225c87", darkAccent: "#accdff" },
        { name: "Orchid", hue: 0.77, lightAccent: "#683c90", darkAccent: "#dabbff" },
        { name: "Fern", hue: 0.37, lightAccent: "#2d6543", darkAccent: "#a3dbb3" },
        { name: "Ember", hue: 0.07, lightAccent: "#854621", darkAccent: "#ffc19b" }
    ]
    readonly property var colors: presets[preset] || presets[0]
    readonly property color accent: dark ? colors.darkAccent : colors.lightAccent
    readonly property color accentText: dark ? tone(0.50, 0.15) : Qt.rgba(1, 1, 1, 1)
    readonly property color background: dark ? tone(0.22, 0.073) : tone(0.30, 0.946)
    readonly property color backdrop: dark ? tone(0.25, 0.135) : tone(0.42, 0.905)
    readonly property color surface: dark ? tone(0.16, 0.122) : tone(0.35, 0.985)
    readonly property color layer: dark ? tone(0.18, 0.164) : tone(0.36, 0.939)
    readonly property color tint: dark ? tone(0.32, 0.23) : tone(0.56, 0.902)
    readonly property color line: dark ? tone(0.15, 0.28) : tone(0.23, 0.80)
    readonly property color ink: dark ? tone(0.30, 0.95) : tone(0.28, 0.145)
    readonly property color muted: dark ? tone(0.16, 0.77) : tone(0.15, 0.34)
    readonly property color hero: dark ? tone(0.36, 0.23) : tone(0.58, 0.885)
    readonly property color heroInk: dark ? tone(0.50, 0.96) : tone(0.43, 0.17)

    function tone(saturation, lightness) {
        return Qt.hsla(colors.hue, saturation, lightness, 1)
    }
}
