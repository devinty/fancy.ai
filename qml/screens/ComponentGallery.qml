import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: gallery
    visible: true
    width: 1000
    height: 760
    minimumWidth: 480
    minimumHeight: 480
    title: "fancy.ai Component Gallery"
    color: Theme.dashboardBackground
    property bool darkTheme: true
    property var choices: ["Science"]
    property int segment: 0
    property int destination: 4

    Binding { target: Theme; property: "dark"; value: gallery.darkTheme }

    component Section: ExpressiveSurface {
        default property alias examples: stack.data
        required property string heading
        Layout.fillWidth: true
        followOpacity: false
        implicitHeight: stack.implicitHeight + Mui.spacing(4)
        ColumnLayout {
            id: stack
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Mui.spacing(2)
            spacing: Mui.spacing(1)
            ExpressiveText { text: parent.parent.heading; role: "title" }
        }
    }

    ScrollView {
        id: viewport
        anchors.fill: parent
        contentWidth: availableWidth
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        ColumnLayout {
            width: Math.min(Mui.breakpoint.lg, viewport.availableWidth - Mui.spacing(4))
            x: (viewport.availableWidth - width) / 2
            spacing: Mui.spacing(2)
            ExpressiveHeading {
                title: "Component gallery"
                description: "Native Qt controls · Material UI " + Mui.version
                symbol: 4
                Layout.topMargin: Mui.spacing(2)
            }
            ExpressiveSwitch {
                text: "Dark theme"
                checked: gallery.darkTheme
                onToggled: gallery.darkTheme = checked
            }

            Section {
                heading: "Icon viewport sizes"
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Mui.spacing(2)
                    Repeater {
                        model: Object.keys(IconContext.variants).slice(0, 5)
                        delegate: ColumnLayout {
                            required property string modelData
                            spacing: Mui.spacing(0.5)
                            Icon {
                                Layout.alignment: Qt.AlignHCenter
                                variant: parent.modelData
                                destination: 14
                                ink: Theme.dashboardAccent
                            }
                            ExpressiveText { Layout.alignment: Qt.AlignHCenter; text: IconContext.glyph(parent.modelData); role: "caption" }
                        }
                    }
                }
            }
            Section {
                heading: "Buttons and interaction states"
                Flow {
                    Layout.fillWidth: true
                    spacing: Mui.spacing(1)
                    ExpressiveButton { text: "Contained"; variant: "contained" }
                    ExpressiveButton { text: "Outlined"; variant: "outlined" }
                    ExpressiveButton { text: "Text"; variant: "text" }
                    ExpressiveButton { text: "Tonal" }
                    ExpressiveButton { text: "Remove"; destructive: true; variant: "outlined" }
                    ExpressiveButton { text: "Disabled"; filled: true; enabled: false }
                    ExpressiveButton { text: "Add item"; label: ""; symbol: 11 }
                    ExpressiveButton { text: "Compact actions"; label: ""; symbol: 29; implicitWidth: 28; implicitHeight: 28 }
                }
                ExpressiveSegments {
                    Layout.fillWidth: true
                    options: [{label: "First"}, {label: "Second"}, {label: "Disabled", enabled: false}]
                    currentIndex: gallery.segment
                    onActivated: index => gallery.segment = index
                }
            }

            Section {
                heading: "Input and selection"
                GridLayout {
                    Layout.fillWidth: true
                    columns: width < Mui.breakpoint.sm ? 1 : 2
                    columnSpacing: Mui.spacing(2)
                    rowSpacing: Mui.spacing(1)
                    ExpressiveField { Layout.fillWidth: true; placeholderText: "Search questions"; leadingSymbol: 17 }
                    ExpressiveField { Layout.fillWidth: true; dense: false; placeholderText: "Standard outlined field" }
                    ExpressiveField { Layout.fillWidth: true; error: true; text: "Invalid sample" }
                    ExpressiveField { Layout.fillWidth: true; enabled: false; text: "Disabled sample" }
                    SurfaceSelect {
                        Layout.fillWidth: true
                        Accessible.name: "Sample selection"
                        model: ["Default order", "Difficulty", "Question text"]
                    }
                    ExpressiveSlider { Layout.fillWidth: true; Accessible.name: "Sample volume"; from: 0; to: 100; value: 35 }
                    ExpressiveSwitch { text: "Notifications"; checked: true }
                    ExpressiveSwitch { text: "Unavailable"; enabled: false }
                    ExpressiveCheck { Layout.fillWidth: true; text: "Selected checkbox"; checked: true }
                    ExpressiveCheck { Layout.fillWidth: true; text: "Disabled checkbox"; enabled: false }
                    ExpressiveRadio { text: "First radio option"; checked: true; ButtonGroup.group: sampleRadios }
                    ExpressiveRadio { text: "Second radio option"; ButtonGroup.group: sampleRadios }
                    ButtonGroup { id: sampleRadios }
                }
                ExpressiveEditor {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Mui.spacing(8)
                    placeholderText: "Multi-line editor"
                    wrapMode: Text.Wrap
                }
            }

            Section {
                heading: "Surfaces, feedback and navigation"
                Row {
                    spacing: Mui.spacing(1)
                    ExpressiveChip { caption: "Science"; symbol: 1 }
                    ExpressiveChip { caption: "Reading"; outlined: true }
                }
                ExpressiveSkeleton { Layout.fillWidth: true }
                ExpressiveStat { value: "72%"; caption: "Accuracy"; symbol: 3 }
                ExpressiveStat { value: "128"; valueSize: 21; caption: "Completed attempts"; symbol: 36 }
                ExpressiveProgress { Layout.fillWidth: true; value: .65; Accessible.name: "Sample completion" }
                ExpressiveProgress { Layout.fillWidth: true; indeterminate: true; Accessible.name: "Sample loading" }
                ExpressiveEmpty { Layout.fillWidth: true; text: "No matching questions." }
                RowLayout {
                    Layout.fillWidth: true
                    ExpressiveRing {
                        Layout.preferredWidth: Mui.spacing(16)
                        Layout.preferredHeight: Layout.preferredWidth
                        value: "72%"
                        segments: [{count: 72, color: Theme.dashboardCorrect}, {count: 28, color: Theme.dashboardIncorrect}]
                    }
                    ScoreTrend {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Mui.spacing(15)
                        points: [{title: "First", percent: 45, score: "45 pts"}, {title: "Second", percent: 72, score: "72 pts"}]
                    }
                }
                FloatingPixelNav {
                    Layout.fillWidth: true
                    Layout.preferredHeight: implicitHeight
                    compact: width < Mui.breakpoint.sm
                    motion: Motion.standard
                    selection: gallery.destination
                    onNavigate: mode => gallery.destination = mode
                }
            }

            Section {
                heading: "Menus, autocomplete and dialogs"
                Flow {
                    Layout.fillWidth: true
                    spacing: Mui.spacing(1)
                    ExpressiveButton { id: menuTrigger; text: "Open menu"; onClicked: demoMenu.open() }
                    ExpressiveButton { id: pickerTrigger; text: "Searchable picker"; onClicked: demoPicker.open() }
                    ExpressiveButton { text: "Open dialog"; filled: true; onClicked: demoDialog.open() }
                }
            }
        }
    }

    SurfaceMenu {
        id: demoMenu
        anchorItem: menuTrigger
        SurfaceMenuItem { text: "Selected option"; symbol: 16; highlighted: true }
        SurfaceMenuItem { text: "Disabled option"; enabled: false }
        SurfaceMenuItem { text: "Open nested dialog"; opensOverlay: true; onTriggered: demoDialog.open() }
    }
    ExpressivePicker {
        id: demoPicker
        anchorItem: pickerTrigger
        caption: "Topics"
        options: ["Science", "Reading", "Reasoning"]
        selection: gallery.choices
        onPicked: value => gallery.choices = selection.includes(value)
            ? selection.filter(item => item !== value) : selection.concat(value)
        onCleared: gallery.choices = []
    }
    ExpressiveDialog {
        id: demoDialog
        title: "Review choice"
        width: Math.min(gallery.width - Mui.spacing(4), Mui.breakpoint.sm)
        body: ExpressiveText { text: "Use Tab or Shift+Tab to move between controls. Press Escape to dismiss."; wrapMode: Text.Wrap }
        footer: ExpressiveActions {
            ExpressiveButton { text: "Cancel"; variant: "text"; onClicked: demoDialog.reject() }
            ExpressiveButton { text: "Apply"; filled: true; onClicked: demoDialog.accept() }
        }
    }
}
