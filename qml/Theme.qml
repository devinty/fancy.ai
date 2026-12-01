pragma Singleton
import QtQuick

QtObject {
    property bool dark: true
    property bool reducedMotion: false
    property Item backdrop: null
    readonly property var settings: themeSettings.values
    readonly property color materialFill: dark ? "#16142e" : "#f4eaf8"
    readonly property color materialBorder: dark ? "#4a3c8a" : "#8564aa"
    readonly property color materialText: dark ? "#fbf7ff" : "#241a39"
    readonly property color materialAccent: settings.accent
    readonly property color materialAccentInk: luminance(materialAccent) > 0.179 ? "#12101e" : "#ffffff"
    function luminance(color) {
        const linear = value => value <= 0.04045 ? value / 12.92 : Math.pow((value + 0.055) / 1.055, 2.4)
        return 0.2126 * linear(color.r) + 0.7152 * linear(color.g) + 0.0722 * linear(color.b)
    }
    // Material roles used by the Dashboard and its navigation.
    readonly property color dashboardBackground: dark ? "#18171b" : "#f9f7f9"
    readonly property color dashboardContainer: dark ? "#25242a" : "#efedf1"
    readonly property color dashboardContainerLow: dark ? "#2c2b31" : "#e8e5eb"
    readonly property color dashboardContainerHigh: dark ? "#35333b" : "#dfdbe5"
    readonly property color dashboardContainerHighest: dark ? "#44414b" : "#d4cdda"
    readonly property color dashboardInk: dark ? "#f2eeeb" : "#252229"
    readonly property color dashboardMuted: dark ? "#c0bac5" : "#57505f"
    readonly property color dashboardAccentBase: dark ? "#d2c2e8" : "#532d77"
    readonly property color dashboardAccent: dark
        ? mix(dashboardAccentBase, materialAccent, 0.30) : mix(dashboardAccentBase, materialAccent, 0.12)
    readonly property color dashboardOnAccent: dark ? "#241b2f" : "#ffffff"
    readonly property color dashboardAccentContainer: mix(dashboardContainerHigh, dashboardAccent, dark ? 0.18 : 0.16)
    readonly property color dashboardCorrect: dark ? "#b8c9ae" : "#486543"
    readonly property color dashboardIncorrect: dark ? "#e0aaa7" : "#963d43"
    readonly property color dashboardPending: dark ? "#e2c496" : "#72552f"
    readonly property color dashboardSkipped: dark ? "#a39bad" : "#62596d"
    readonly property var dashboardChartSegments: [
        dashboardAccent, dashboardCorrect, dashboardPending, dashboardIncorrect, dashboardSkipped
    ]
    readonly property string dashboardFont: "sans-serif"
    readonly property int dashboardRadius: 28
    readonly property int dashboardInnerRadius: 17

    function mix(base, tint, amount) {
        return Qt.rgba(base.r + (tint.r - base.r) * amount,
                       base.g + (tint.g - base.g) * amount,
                       base.b + (tint.b - base.b) * amount, 1)
    }

    function dashboardOpacity(role) {
        // Keep the default solid and let the existing opacity controls opt into translucency.
        return Math.min(1, opacityFor(role) / 0.8)
    }

    readonly property var typeSize: ({
        display: 40, headline: 29, title: 22, metric: 34, body: 15, label: 14, caption: 13
    })
    readonly property int expressiveGap: 16
    readonly property int expressiveTouch: 48

    readonly property int spaceExtraSmall: 4
    readonly property int spaceSmall: 8
    readonly property int spaceMedium: 12
    readonly property int fieldHeight: 38
    readonly property int fieldRadius: 12
    readonly property int iconMedium: 20
    readonly property int buttonHeight: 44
    readonly property int progressHeight: 8
    readonly property int switchWidth: 42
    readonly property int switchHeight: 24
    readonly property int overlayGap: 8
    readonly property int overlayPadding: 16
    readonly property int overlayRadius: 22
    readonly property int controlMotion: reducedMotion ? 0 : duration
    readonly property color scrim: "#99000000"

    function overlayPosition(preferred, extent, available) {
        return Math.max(overlayGap, Math.min(available - extent - overlayGap, preferred))
    }

    function overlayTone(role) {
        return mix(dashboardBackground, dashboardContainerHigh, Math.max(0.80, dashboardOpacity(role)))
    }

    function expressiveSurface(role) {
        switch (role) {
        case "canvas": return dashboardBackground
        case "nested": return dashboardContainerLow
        case "raised": return dashboardContainerHigh
        case "highest": return dashboardContainerHighest
        case "accent": return dashboardAccentContainer
        default: return dashboardContainer
        }
    }

    readonly property int materialRadius: 14
    readonly property int pillRadius: 999
    readonly property int popupBlur: 14
    function opacityFor(role) { return settings[role] ?? settings.cards }

    readonly property FontLoader pixelFont: FontLoader { source: "fonts/PixelifySans.ttf" }
    readonly property FontLoader bodyFont: FontLoader { source: "fonts/JetBrainsMono.ttf" }
    readonly property string pixelFamily: pixelFont.status === FontLoader.Ready ? pixelFont.name : "monospace"
    readonly property string bodyFamily: bodyFont.status === FontLoader.Ready ? bodyFont.name : "monospace"

    readonly property color background: "#0d1028"
    readonly property color surface: "#e8171933"
    readonly property color outline: "#4b406f"
    readonly property color accent: materialAccent
    readonly property color accentLight: Qt.lighter(materialAccent, 1.18)
    readonly property color accentDark: "#7340ce"
    readonly property color text: "#fbf7ff"
    readonly property color secondary: "#d7d0fa"
    readonly property color muted: "#b9b1e0"
    readonly property color blue: "#5999ff"
    readonly property color setPanel: "#ed0d1430"
    readonly property color setOutline: "#635098"
    readonly property color setField: "#141a3a"
    readonly property color setSuccess: "#81eba3"
    readonly property var setSegments: ["#cd59f1", "#6edcf2", "#f0eafb", "#8bd86b", "#f29a48"]
    readonly property color analyticsBackground: "#0b0f26"
    readonly property color analyticsPanel: "#e511142f"
    readonly property color analyticsTile: "#be232548"
    readonly property color analyticsEdge: "#8666cc"
    readonly property color analyticsBlueEdge: "#688aff"
    readonly property color analyticsChartLine: "#c6a4ff"
    readonly property color analyticsChartFill: "#7755b7"
    readonly property int analyticsRadius: 17
    readonly property color simulatorNight: "#0e0f24"
    readonly property color simulatorGlass: "#e9191a35"
    readonly property color simulatorOutline: "#68519c"
    readonly property color simulatorMuted: "#c9bde4"
    readonly property int simulatorRadius: 20
    readonly property int simulatorTitle: 46
    readonly property color bankCorrect: "#58ed91"
    readonly property color bankCorrectFill: "#163b30"
    readonly property color bankIncorrect: "#efb0e9"
    readonly property color track: "#30304f"
    readonly property int radius: 17
    readonly property int areaGap: 18
    readonly property int duration: 175
    readonly property int body: 14
    readonly property int caption: 12

    function tone(dark, darkColor, lightColor) {
        return dark ? darkColor : lightColor
    }
}
