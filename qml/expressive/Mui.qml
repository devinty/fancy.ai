pragma Singleton
import QtQuick

QtObject {
    readonly property string version: "9.6.0"
    readonly property string commit: "595a6eb64f2c629d0bfaaad43aca86862e963d7c"

    function spacing(units) { return units * 8 }

    readonly property var breakpoint: Object.freeze({xs: 0, sm: 600, md: 900, lg: 1200, xl: 1536})
    readonly property var stacking: Object.freeze({navigation: 1000, appBar: 1100, drawer: 1200, modal: 1300, snackbar: 1400, tooltip: 1500})
    readonly property var duration: Object.freeze({shortest: 150, shorter: 200, short: 250, standard: 300,
                                                  complex: 375, entering: 225, leaving: 195})
    readonly property list<real> standardCurve: [0.4, 0, 0.2, 1, 1, 1]
    readonly property list<real> enterCurve: [0, 0, 0.2, 1, 1, 1]
    readonly property list<real> leaveCurve: [0.4, 0, 1, 1, 1, 1]

    readonly property int radius: 4
    readonly property int icon: 24
    readonly property int compactIcon: 20
    readonly property int chipIcon: 18
    readonly property int outlinedInputInset: 14
    readonly property int iconButton: 40
    readonly property int buttonMinWidth: 64
    readonly property int buttonHeight: 36
    readonly property int denseInput: 40
    readonly property int input: 56
    readonly property int menuRow: 48
    readonly property int denseMenuRow: 32
    readonly property int tabsHeight: 48
    readonly property int chipHeight: 32
    readonly property int switchWidth: 58
    readonly property int switchHeight: 38
    readonly property int switchTrackHeight: 14
    readonly property int switchThumb: 20
    readonly property int linearHeight: 4
    readonly property int popoverMargin: 16
    readonly property int dialogMargin: 32
    readonly property int dialogPadding: 24
    readonly property int dialogActionsPadding: 8

    function hover(dark) { return dark ? 0.08 : 0.04 }
    function selected(dark) { return dark ? 0.16 : 0.08 }
    readonly property real disabledOpacity: 0.38
    readonly property real focusOpacity: 0.12
    readonly property color backdrop: "#80000000"
    readonly property var overlayElevation: Object.freeze({card: 1, button: 2, menu: 8, dialog: 24})

    // Each entry stores pixel size, weight, line height, and tracking.
    readonly property var typography: Object.freeze({
        h1: [96, Font.Light, 1.167, -1.5], h2: [60, Font.Light, 1.2, -0.5],
        h3: [48, Font.Normal, 1.167, 0], h4: [34, Font.Normal, 1.235, 0.25],
        h5: [24, Font.Normal, 1.334, 0], h6: [20, Font.Medium, 1.6, 0.15],
        subtitle1: [16, Font.Normal, 1.75, 0.15], subtitle2: [14, Font.Medium, 1.57, 0.1],
        body1: [16, Font.Normal, 1.5, 0.15], body2: [14, Font.Normal, 1.43, 0.15],
        button: [14, Font.Medium, 1.75, 0.4], caption: [12, Font.Normal, 1.66, 0.4],
        overline: [12, Font.Normal, 2.66, 1]
    })
    readonly property var textRole: Object.freeze({
        display: "h4", headline: "h5", title: "h6", metric: "h4", body: "body1",
        label: "subtitle2", caption: "caption", button: "button"
    })
    function type(role) { return typography[textRole[role] ?? role] ?? typography.body1 }
}
