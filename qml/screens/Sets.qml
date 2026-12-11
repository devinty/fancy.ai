import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQml.WorkerScript
import "Practice.js" as Practice
import "Import.js" as QuestionImport
import "SetAllocation.mjs" as Allocation
import "Classification.mjs" as Classification

Item {
    id: screen
    required property var controller
    required property var core
    required property bool dark
    required property bool reducedMotion
    required property bool preview
    required property bool skipMastered
    required property bool skipPreviouslyWrong

    signal navigate(int mode)
    signal editOptions(var set)
    signal requestedPreview
    signal skipChanged(bool enabled)
    signal skipWrongChanged(bool enabled)
    signal importSet
    signal showImports
    signal generate
    signal practiceSettings

    readonly property color ink: Theme.dashboardInk
    readonly property color muted: Theme.dashboardMuted
    readonly property color fillField: Theme.dashboardContainerLow
    readonly property color accent: Theme.dashboardAccent
    readonly property color subtle: Theme.dashboardContainerHighest
    readonly property int motion: reducedMotion ? 0 : Theme.duration
    readonly property bool wide: width >= Mui.breakpoint.lg
    readonly property var overview: core.setsDashboard(controller.history, controller.bankMetadata,
        controller.masteredUids,
        controller.importHistory, preview)
    readonly property var saved: preview && !controller.savedSets.length ? (overview.saved || []) : controller.savedSets
    readonly property double minutes: controller.parseMinutes(minutesField.text)
    readonly property var picks: builder.picks
    readonly property bool untimed: builder.untimed
    readonly property var excluded: builder.excluded
    property int activityRange: 7
    property bool tileView: true
    property int catalogPage: 0
    property int savedFilter: 0
    property string focusSetId: ""

    readonly property var steps: ["Basics", "Question Filters", "Configuration", "Review and Create"]
    readonly property var templates: [
        {name: "Custom Set", detail: "Choose your own settings", icon: 4},
        {name: "Quick Practice", detail: "20 questions · 10 minutes", icon: 43},
        {name: "Topic Focus", detail: "Focus on selected topics", icon: 26},
        {name: "Exam Simulation", detail: "All questions · 120 minutes", icon: 38}
    ]
    property bool wizardOpen: false
    property int step: 0
    property int reached: 0
    property string draftBaseline: ""
    property var pendingDiscard: null
    readonly property bool hasUnsavedDraft: wizardOpen && draftBaseline !== builder.draftSignature

    function switchStep(destination) {
        if (destination === 3 && !builder.ready)
            destination = builder.pending || builder.summary.rawEligible ? 2 : 1
        step = destination
        reached = Math.max(reached, destination)
        wizardScroll.contentY = 0
        summaryDock.contentY = 0
    }

    function startWizard() {
        wizardOpen = true
        builder.restartScan()
        reached = 0
        switchStep(0)
        draftBaseline = builder.draftSignature
    }

    function replaceDraft(action) {
        if (hasUnsavedDraft) {
            pendingDiscard = action
            discardDialog.open()
        } else {
            action()
        }
    }

    function newDraft(template = 0, source = 0) {
        replaceDraft(() => {
            builder.reset()
            poolSelect.currentIndex = source
            builder.applyTemplate(template)
            startWizard()
        })
    }

    function usePicked() { newDraft(0, 1) }

    function openSavedSet(set, copy) {
        replaceDraft(() => {
            if (builder.loadSet(set, copy))
                startWizard()
        })
    }

    function leaveWizard() { replaceDraft(() => resetDraft()) }

    function confirmClose(closeWindow) {
        replaceDraft(() => {
            wizardOpen = false
            Qt.callLater(closeWindow)
        })
    }

    function exclude(uid) {
        const next = Object.assign({}, builder.excluded)
        next[uid] = true
        builder.excluded = next
    }

    function resetDraft() {
        wizardOpen = false
        builder.reset()
    }

    function clearExclusions() { builder.excluded = {} }

    function formatNumber(value) {
        return Number(value).toLocaleString(Qt.locale("en_US"), "f", 0)
    }

    function percent(value) { return value + "%" }

    function filterSelections(value) {
        if (typeof value === "string")
            return value ? [value] : []
        return value ? Array.from(value).filter(entry => typeof entry === "string" && entry.length > 0) : []
    }

    function dateLabel(entry) {
        return entry.relative || Qt.formatDate(new Date(entry.date), "MMM d")
    }

    component Copy: ExpressiveText {}
    component Dim: ExpressiveText { role: "caption" }
    component Heading: ExpressiveText { role: "title" }
    component TonalCard: ExpressiveSurface {}


    component Disclosure: ColumnLayout {
        id: disclosure
        required property string title
        property int symbol: -1
        property bool showChevron: false
        property alias expanded: disclosureButton.checked
        readonly property bool detailsVisible: disclosureDetails.visible
        signal expansionToggled(bool expanded)
        default property alias fields: details.data
        Layout.fillWidth: true
        spacing: 5

        OutlinedPillButton {
            id: disclosureButton
            Layout.fillWidth: true
            implicitHeight: disclosure.showChevron ? Math.max(40, implicitContentHeight + 12) : 38
            text: disclosure.title
            symbol: disclosure.symbol
            checkable: true
            onToggled: disclosure.expansionToggled(checked)
            rightPadding: 14
            contentItem: RowLayout {
                Copy { Layout.fillWidth: true; text: disclosure.title; font: disclosureButton.font; wrapMode: Text.Wrap }
                Copy { visible: !disclosure.showChevron; text: disclosureButton.checked ? "−" : "+"; color: screen.muted; font.pixelSize: 16 }
                Icon {
                    visible: disclosure.showChevron
                    destination: 57
                    ink: screen.muted
                    variant: "input"
                    rotation: disclosureButton.checked ? 180 : 0
                    Behavior on rotation { NumberAnimation { duration: screen.motion; easing.type: Easing.OutCubic } }
                }
            }
            corners: Theme.dashboardInnerRadius
            Accessible.description: checked ? "Expanded" : "Collapsed"
        }

        Item {
            id: disclosureDetails
            Layout.fillWidth: true
            implicitHeight: disclosure.expanded ? details.implicitHeight : 0
            visible: disclosure.expanded || height > 0
            clip: true
            Behavior on implicitHeight { NumberAnimation { duration: screen.motion; easing.type: Easing.OutCubic } }

            ColumnLayout {
                id: details
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: 7
            }
        }
    }

    component OutlinedPillButton: PixelPill {
        dark: screen.dark
        expressive: true
        motion: screen.motion
        implicitHeight: 34
        font.pixelSize: 12
    }

    component IconTile: ExpressiveIcon {
        variant: "set"
    }

    component SectionHeader: RowLayout {
        id: heading
        required property string text
        required property int symbol
        property string link: ""
        signal opened
        Layout.fillWidth: true
        spacing: 8
        ExpressiveIcon { symbol: heading.symbol; alignmentTarget: sectionTitleText; alignmentContext: "heading"; ink: screen.accent; Layout.alignment: Qt.AlignVCenter }
        Heading { id: sectionTitleText; Layout.fillWidth: true; text: heading.text; elide: Text.ElideRight }
        OutlinedPillButton {
            visible: !!heading.link
            text: heading.link
            label: text + " →"
            bare: true
            implicitHeight: 27
            onClicked: heading.opened()
        }
    }

    component Field: ExpressiveField { fill: screen.fillField }

    component DropdownField: SurfaceSelect {}

    component SetMenu: SurfaceMenu {}

    component SetMenuItem: SurfaceMenuItem { expressive: true }

    component FilterPicker: OutlinedPillButton {
        id: picker
        required property string caption
        required property string allLabel
        required property var options
        property bool multiple: false
        property var displayOption: value => value
        property var selected: []
        readonly property var choices: selected.filter(value => options.includes(value))
        readonly property string choice: choices[0] || ""
        signal userChanged
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        text: choices.length > 1 ? choices.length + " selected" : choice ? displayOption(choice) : allLabel
        Accessible.name: caption + ", " + text
        Accessible.description: choices.map(displayOption).join(", ")
        symbol: 17
        rightPadding: 13
        contentItem: RowLayout {
            Copy { Layout.fillWidth: true; text: picker.text; elide: Text.ElideRight }
            Icon { destination: 57; ink: screen.muted; variant: "input"; Layout.alignment: Qt.AlignVCenter }
        }
        onClicked: optionsPanel.open()

        function clearFilter() { selected = [] }
        function restore(value) { selected = screen.filterSelections(value) }
        function remove(value) {
            selected = selected.filter(item => item !== value)
            userChanged()
        }
        function toggle(value) {
            if (choices.includes(value))
                remove(value)
            else {
                selected = multiple ? choices.concat(value) : [value]
                userChanged()
            }
            if (!multiple)
                optionsPanel.close()
        }

        ExpressivePicker {
            id: optionsPanel
            anchorItem: picker
            caption: picker.caption
            options: picker.options
            selection: picker.choices
            multiple: picker.multiple
            displayOption: picker.displayOption
            onPicked: value => picker.toggle(value)
            onCleared: { picker.clearFilter(); picker.userChanged() }
        }
    }

    component FormRow: RowLayout {
        id: formRow
        required property string label
        property int labelWidth: 110
        default property alias controls: fieldArea.data
        Layout.fillWidth: true
        spacing: 8
        Copy {
            visible: !!formRow.label
            text: formRow.label
            Layout.preferredWidth: formRow.labelWidth
            Layout.minimumWidth: Math.min(formRow.labelWidth, 104)
            wrapMode: Text.WordWrap
        }
        RowLayout { id: fieldArea; Layout.fillWidth: true; spacing: 4 }
    }

    component ToggleRow: ExpressiveSwitch {
        font.pixelSize: Theme.typeSize.caption
        padding: 0
        trackWidth: 34
        trackHeight: 20
    }

    component CountInput: SpinBox {
        to: 1000000
        editable: true
        implicitWidth: 126
        implicitHeight: 40
        font.family: Theme.dashboardFont
        palette.button: screen.fillField
        palette.buttonText: screen.ink
        palette.text: screen.ink
        background: Rectangle {
            color: Theme.dashboardContainer
            radius: Theme.dashboardInnerRadius
            border.width: parent.activeFocus ? 2 : 1
            border.color: parent.activeFocus ? screen.accent : screen.subtle
        }
    }

    component DistributionScroll: Flickable {
        id: distribution
        property int maximumHeight: 250
        property color backing: Theme.dashboardContainer
        default property alias rows: content.data
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(maximumHeight, content.implicitHeight)
        contentWidth: width
        contentHeight: content.implicitHeight
        clip: true
        layer.enabled: GraphicsInfo.api === GraphicsInfo.Software
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { policy: distribution.contentHeight > distribution.height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff }
        Rectangle {
            parent: distribution
            anchors.fill: parent
            visible: distribution.layer.enabled
            z: -1
            color: distribution.backing
        }
        ColumnLayout {
            id: content
            width: Math.max(0, distribution.width - 12)
            spacing: 6
        }
    }

    component AllocationInput: RowLayout {
        id: allocationInput
        required property string label
        property string accessibleLabel: label
        required property int available
        required property int target
        required property int selected
        readonly property int shortfall: Math.max(0, target - (builder.pending ? available : selected))
        signal countChanged(int count)
        Layout.fillWidth: true
        Layout.leftMargin: Mui.spacing(1)
        Layout.rightMargin: Mui.spacing(1)
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Copy { Layout.fillWidth: true; text: allocationInput.label; wrapMode: Text.Wrap }
            Dim {
                Layout.fillWidth: true
                text: allocationInput.available + " eligible"
                    + (allocationInput.shortfall ? " · " + allocationInput.shortfall + " short" : "")
                color: allocationInput.shortfall ? Theme.dashboardIncorrect : screen.muted
                wrapMode: Text.WordWrap
            }
        }
        CountInput {
            from: 0
            value: allocationInput.target
            Accessible.name: "Question count for " + allocationInput.accessibleLabel
            Accessible.description: allocationInput.available + " eligible"
            onValueModified: allocationInput.countChanged(value)
        }
    }

    component Meter: Rectangle {
        required property real amount
        property color paintColor: screen.accent
        implicitHeight: 7
        radius: AppShape.full(width, height)
        color: screen.subtle
        Rectangle {
            width: parent.width * Math.max(0, Math.min(100, parent.amount)) / 100
            height: parent.height
            radius: parent.radius
            color: parent.paintColor
            Behavior on width { NumberAnimation { duration: screen.motion } }
        }
    }

    component StatTile: ExpressiveStat {
        required property var entry
        value: entry.value
        caption: entry.label
        symbol: entry.icon
        iconColor: entry.color || screen.accent
        valueSize: 25
        color: "transparent"
    }

    component TemplateCard: OutlinedPillButton {
        id: template
        property bool selected: false
        filled: selected
        Accessible.selected: selected
        required property string summary
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: implicitContentHeight + 2 * Mui.spacing(1)
        corners: Theme.dashboardInnerRadius
        leftPadding: 8
        rightPadding: 8
        topPadding: 8
        bottomPadding: 8
        contentItem: ColumnLayout {
            spacing: Mui.spacing(0.5)
            ExpressiveIcon { variant: "set"; symbol: template.symbol; ink: template.selected ? Theme.dashboardOnAccent : screen.accent; color: template.selected ? Theme.mix(Theme.dashboardAccent, Theme.dashboardOnAccent, Mui.hover(Theme.dark)) : Theme.dashboardAccentContainer }
            Copy { Layout.fillWidth: true; text: template.text; color: template.selected ? Theme.dashboardOnAccent : screen.ink; font.bold: true; elide: Text.ElideRight }
            Dim { Layout.fillWidth: true; text: template.summary; color: template.selected ? Theme.dashboardOnAccent : screen.muted; elide: Text.ElideRight }
        }
        showSymbol: false
    }

    Flickable {
        id: viewport
        visible: !screen.wizardOpen
        anchors.fill: parent
        anchors.topMargin: screen.wide ? 39 : 17
        anchors.bottomMargin: 10
        contentWidth: width
        contentHeight: content.implicitHeight + 10
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        ColumnLayout {
            id: content
            width: Math.min(1474, Math.max(0, viewport.width - (screen.wide ? 2 * Math.max(32, viewport.width * 0.055) : 32)))
            x: (viewport.width - width) / 2
            height: implicitHeight
            spacing: screen.wide ? 22 : 13

            RowLayout {
                Layout.fillWidth: true
                Layout.minimumHeight: screen.wide ? 90 : 63
                spacing: 14
                ExpressiveHeading {
                    symbol: 1

                    title: "Sets"
                    titleSize: screen.wide ? Theme.typeSize.display : Theme.typeSize.headline
                    description: "Create, manage and practice question sets."
                }
                ExpressiveButton { text: "Create set"; filled: true; symbol: 11; implicitHeight: 56; onClicked: screen.newDraft() }
            }

            TonalCard {
                Layout.fillWidth: true
                implicitHeight: summaryGrid.implicitHeight + 14
                radius: AppShape.extraLarge
                GridLayout {
                    id: summaryGrid
                    anchors.fill: parent
                    anchors.margins: 7
                    columns: IconContext.metricColumns(width, 6, columnSpacing)
                    columnSpacing: 7
                    rowSpacing: 3
                    Repeater {
                        model: [
                            {label: "Questions in bank", value: screen.formatNumber(screen.overview.questions), icon: 1},
                            {label: "Saved sets", value: String(screen.saved.length), icon: 44},
                            {label: "Completed attempts", value: String(screen.overview.completed), icon: 28, color: Theme.dashboardCorrect},
                            {label: "Overall progress", value: screen.percent(screen.overview.percent), icon: 3},
                            {label: "This week", value: screen.formatNumber(screen.overview.week), icon: 26},
                            {label: "Day streak", value: String(screen.overview.streak), icon: 45, color: Theme.dashboardPending}
                        ]
                        StatTile { required property var modelData; entry: modelData }
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 1
                columnSpacing: 14
                rowSpacing: 12

                TonalCard {
                    Layout.fillWidth: true
                    Layout.preferredWidth: content.width
                    Layout.alignment: Qt.AlignTop
                    implicitHeight: savedContent.implicitHeight + 36

                    ColumnLayout {
                        id: savedContent
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 18
                        spacing: 14
                        GridLayout {
                            id: catalogControls
                            Layout.fillWidth: true
                            columns: width >= 1030 && screen.catalogPage === 0 ? 2 : 1
                            columnSpacing: 15
                            rowSpacing: 9
                            RowLayout {
                                Layout.fillWidth: true
                                Layout.preferredWidth: catalogControls.width * 0.59
                                spacing: 10
                                Repeater {
                                    model: [{label: "My sets", icon: 1}, {label: "Imports", icon: 5}, {label: "Templates", icon: 4}]
                                    ExpressiveButton {
                                        required property var modelData
                                        required property int index
                                        text: modelData.label
                                        label: screen.width < 660 && screen.catalogPage !== index ? "" : text
                                        symbol: modelData.icon
                                        implicitHeight: 47
                                        filled: screen.catalogPage === index
                                        quiet: !filled
                                        Accessible.selected: filled
                                        onClicked: screen.catalogPage = index
                                    }
                                }
                                Item { Layout.fillWidth: true }
                                ExpressiveButton {
                                    id: secondaryActions
                                    text: "More set actions"
                                    label: ""
                                    symbol: 29
                                    quiet: true
                                    onClicked: actionsMenu.open()
                                }
                                SetMenu {
                                    id: actionsMenu
                                    anchorItem: secondaryActions
                                    SetMenuItem { text: "Import set"; onTriggered: screen.importSet() }
                                    SetMenuItem { text: "AI Generate"; onTriggered: screen.generate() }
                                    SetMenuItem {
                                        text: "Duplicate selected set"
                                        enabled: screen.controller.savedSets.length > 0
                                        onTriggered: screen.openSavedSet(screen.controller.savedSets.find(set => set.setId === screen.focusSetId)
                                                                     || screen.controller.savedSets[0], true)
                                    }
                                }
                            }

                            RowLayout {
                                visible: screen.catalogPage === 0
                                Layout.fillWidth: true
                                Layout.preferredWidth: catalogControls.width * 0.41
                                spacing: 8
                                Field {
                                    id: searchSets
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    implicitHeight: 49
                                    placeholderText: "Search saved sets..."
                                    leadingSymbol: 17
                                }
                                ExpressiveSegments {
                                    options: [{label: "Grid view", icon: 4}, {label: "List view", icon: 47}]
                                    currentIndex: screen.tileView ? 0 : 1
                                    distribute: false
                                    iconOnly: true
                                    onActivated: index => screen.tileView = index === 0
                                }
                                ExpressiveButton {
                                    id: filterMenuTrigger
                                    text: "Filter saved sets"
                                    label: ""
                                    symbol: 15
                                    filled: screen.savedFilter > 0
                                    onClicked: filterMenu.open()
                                }
                                SetMenu {
                                    id: filterMenu
                                    anchorItem: filterMenuTrigger
                                    SetMenuItem { text: "All sets"; onTriggered: screen.savedFilter = 0 }
                                    SetMenuItem { text: "Timed sets"; onTriggered: screen.savedFilter = 1 }
                                    SetMenuItem { text: "Untimed sets"; onTriggered: screen.savedFilter = 2 }
                                }
                            }
                        }

                        ExpressiveEmpty { Layout.fillWidth: true; visible: screen.catalogPage === 0 && !setList.count; text: "No matching saved sets." }
                        GridView {
                            id: setList
                            displaced: MotionReflow {}
                            visible: screen.catalogPage === 0
                            Layout.fillWidth: true
                            readonly property int columnCount: !screen.tileView ? 1 : width >= 1000 ? 3 : width >= 500 ? 2 : 1
                            Layout.preferredHeight: Math.min(2, Math.ceil(count / columnCount)) * cellHeight
                            clip: true
                            cellWidth: width / columnCount
                            cellHeight: screen.tileView ? 136 : Math.max(79, IconContext.plate("set") + 2 * Mui.spacing(1.5) + 4)
                            model: screen.saved.filter(set => set.name.toLowerCase().includes(searchSets.text.trim().toLowerCase())
                                && (!screen.savedFilter || (screen.savedFilter === 1 ? !set.untimed : !!set.untimed)))
                            ScrollBar.vertical: ScrollBar {}
                            delegate: ExpressiveSurface {
                                id: setItem
                                required property var modelData
                                width: setList.cellWidth - 5
                                height: setList.cellHeight - 4
                                radius: Theme.dashboardInnerRadius
                                role: setItem.realSet && screen.focusSetId === modelData.setId ? "accent" : "nested"
                                followOpacity: false
                                Behavior on color { ColorAnimation { duration: screen.motion } }
                                readonly property bool realSet: !!modelData.ids
                                readonly property int total: modelData.ids?.length ?? modelData.total
                                readonly property var questions: realSet ? screen.controller.questionsForIds(modelData.ids) : []
                                readonly property int available: realSet ? questions
                                    .filter(item => Practice.eligible(item) && screen.controller.keepForPractice(item)).length : modelData.available
                                readonly property int mastered: realSet ? questions.filter(item => screen.controller.isMastered(item)).length : 0
                                readonly property int progress: Math.round(100 * mastered / Math.max(1, total))

                                GridLayout {
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    columns: screen.tileView ? 3 : 5
                                    columnSpacing: 9
                                    rowSpacing: 4
                                    IconTile { symbol: 1 }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        spacing: 2
                                        Copy {
                                            Layout.fillWidth: true
                                            text: setItem.modelData.name
                                            elide: Text.ElideRight
                                            font.weight: Font.DemiBold
                                            font.pixelSize: 17
                                            MouseArea {
                                                anchors.fill: parent
                                                onClicked: if (setItem.realSet) screen.focusSetId = setItem.modelData.setId
                                            }
                                        }
                                        Dim {
                                            Layout.fillWidth: true
                                            text: setItem.available + " of " + setItem.total + " available · "
                                                + (setItem.modelData.untimed ? "Untimed" : setItem.modelData.minutes + " min")
                                            elide: Text.ElideRight
                                        }
                                    }
                                    Item {
                                        Layout.columnSpan: screen.tileView ? 2 : 1
                                        Layout.row: screen.tileView ? 1 : 0
                                        Layout.column: screen.tileView ? 0 : 2
                                        Layout.fillWidth: screen.tileView
                                        Layout.preferredWidth: screen.tileView ? 1 : 130
                                        Layout.preferredHeight: 33
                                        RowLayout {
                                            anchors.fill: parent
                                            visible: setItem.realSet
                                            Meter {
                                                Layout.fillWidth: true
                                                amount: setItem.progress
                                            }
                                            Dim { text: screen.percent(setItem.progress); Accessible.name: text + " mastered" }
                                        }
                                    }
                                    ExpressiveButton {
                                        Layout.row: screen.tileView ? 1 : 0
                                        Layout.column: screen.tileView ? 2 : 3
                                        Layout.alignment: Qt.AlignRight
                                        text: "Start"
                                        label: screen.tileView || setItem.width < 400 ? "" : text
                                        implicitHeight: 44
                                        symbol: 14
                                        filled: true
                                        enabled: setItem.available > 0 && !screen.controller.active && !screen.controller.pendingAttempt
                                        onClicked: {
                                            if (setItem.realSet)
                                                screen.controller.playSet(setItem.modelData, !!setItem.modelData.untimed)
                                            else
                                                screen.controller.notice = "The reference set is sample data. Create a set from your bank to start."
                                        }
                                    }
                                    Item {
                                        visible: setItem.realSet
                                        Layout.row: 0
                                        Layout.column: screen.tileView ? 2 : 4
                                        Layout.alignment: Qt.AlignRight
                                        Layout.preferredWidth: 32
                                        Layout.preferredHeight: 30
                                        OutlinedPillButton { id: setMenuTrigger;
                                            anchors.fill: parent
                                            text: "Saved set actions"
                                            label: ""
                                            symbol: 29
                                            onClicked: { screen.focusSetId = setItem.modelData.setId; setMenu.open() }
                                        }
                                        SetMenu {
                                            id: setMenu
                                            anchorItem: setMenuTrigger
                                            SetMenuItem { text: "Edit questions"; onTriggered: screen.openSavedSet(setItem.modelData, false) }
                                            SetMenuItem { text: "Duplicate"; onTriggered: screen.openSavedSet(setItem.modelData, true) }
                                            SetMenuItem { text: "Set options"; onTriggered: screen.editOptions(setItem.modelData) }
                                            SetMenuItem {
                                                text: "Start untimed"
                                                enabled: !screen.controller.active && !screen.controller.pendingAttempt && setItem.available > 0
                                                onTriggered: screen.controller.playSet(setItem.modelData, true)
                                            }
                                        }
                                    }
                                }
                            }
                        }


                        GridLayout {
                            visible: screen.catalogPage === 2
                            Layout.fillWidth: true
                            columns: width < Mui.breakpoint.sm ? 2 : 4
                            rowSpacing: 7
                            columnSpacing: 8
                            Repeater {
                                model: screen.templates
                                TemplateCard {
                                    required property var modelData
                                    required property int index
                                    text: modelData.name
                                    symbol: modelData.icon
                                    summary: modelData.detail
                                    onClicked: screen.newDraft(index)
                                }
                            }
                        }
                        ColumnLayout {
                            visible: screen.catalogPage === 1
                            Layout.fillWidth: true
                            OutlinedPillButton { text: "View all imports"; symbol: 5; onClicked: screen.showImports() }
                            Dim { visible: !screen.overview.imports.length; text: "No imports yet." }
                            Repeater {
                                model: screen.overview.imports
                                RowLayout {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    spacing: 7
                                    IconTile { symbol: modelData.name.endsWith(".json") ? 48 : 0 }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        spacing: 3
                                        Copy { Layout.fillWidth: true; text: modelData.name; elide: Text.ElideRight; font.bold: true }
                                        Dim { text: screen.formatNumber(modelData.count) + " questions · " + screen.dateLabel(modelData) }
                                    }
                                    Copy {
                                        text: "✓ Imported"
                                        padding: 5
                                        color: Theme.dashboardCorrect
                                        background: Rectangle { radius: AppShape.medium; color: screen.fillField }
                                    }
                                    OutlinedPillButton { text: "Import details"; label: ""; symbol: 29; bare: true; implicitWidth: 26; onClicked: screen.showImports() }
                                }
                            }
                        }
                    }
                }
            }

            TonalCard {
                Layout.fillWidth: true
                implicitHeight: overviewPanel.implicitHeight + 24
                Disclosure {
                    id: overviewPanel
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 12
                    title: "Activity and progress overview"
                    symbol: 3
                    Item {
                        Layout.fillWidth: true
                        implicitHeight: 180
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 9
                            spacing: 2
                            RowLayout {
                                Layout.fillWidth: true
                                SectionHeader { text: "Your activity"; symbol: 3 }
                                DropdownField {
                                    id: rangeSelect
                                    Layout.preferredWidth: 112
                                    model: ["Last 7 days", "Last 14 days", "Last 30 days"]
                                    Accessible.name: "Activity range"
                                    onActivated: screen.activityRange = [7, 14, 30][currentIndex]
                                }
                            }
                            SetsChart {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                kind: "bars"
                                entries: screen.core.setsActivity(screen.controller.history, screen.activityRange, screen.preview)
                                textColor: screen.muted
                                Accessible.role: Accessible.Graphic
                                Accessible.name: "Daily question counts"
                            }
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: width < Mui.breakpoint.sm ? 1 : 2
                        columnSpacing: 10
                        rowSpacing: 8
                        Item {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 0.63
                            implicitHeight: 184
                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 9
                                spacing: 6
                                SectionHeader { text: "Module distribution"; symbol: 26 }
                                RowLayout {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    spacing: 7
                                    Item {
                                        Layout.preferredWidth: 94
                                        Layout.preferredHeight: 94
                                        SetsChart { anchors.fill: parent; kind: "donut"; entries: screen.overview.topics }
                                        ColumnLayout {
                                            anchors.centerIn: parent
                                            spacing: 0
                                            Copy { Layout.alignment: Qt.AlignHCenter; text: screen.formatNumber(screen.overview.questions); font.bold: true }
                                            Dim { Layout.alignment: Qt.AlignHCenter; text: "Questions"; font.pixelSize: Theme.typeSize.caption }
                                        }
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 5
                                        Repeater {
                                            model: screen.overview.topics
                                            RowLayout {
                                                required property int index
                                                required property var modelData
                                                Layout.fillWidth: true
                                                spacing: 4
                                                Rectangle { width: 8; height: 8; radius: AppShape.extraSmall; color: Theme.dashboardChartSegments[index % Theme.dashboardChartSegments.length] }
                                                Dim {
                                                    Layout.fillWidth: true
                                                    text: modelData.domain ? modelData.label + " (" + modelData.domain + ")" : modelData.label
                                                    elide: Text.ElideRight
                                                }
                                                Dim { text: screen.percent(modelData.percent) }
                                                HoverHandler { id: legendHover }
                                                ToolTip.visible: legendHover.hovered
                                                ToolTip.delay: 225
                                                ToolTip.text: (modelData.detail || modelData.label) + " · "
                                                    + (modelData.count === undefined ? screen.percent(modelData.percent)
                                                        : screen.formatNumber(modelData.count) + " questions · " + screen.percent(modelData.percent))
                                            }
                                        }
                                        Dim { visible: !screen.overview.topics.length; text: "No modules yet." }
                                    }
                                }
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 0.37
                            implicitHeight: 184
                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 9
                                spacing: 4
                                SectionHeader { text: "Difficulty"; symbol: 3 }
                                Repeater {
                                    model: screen.overview.difficulty
                                    RowLayout {
                                        required property var modelData
                                        required property int index
                                        Layout.fillWidth: true
                                        spacing: 4
                                        Dim { text: modelData.label; font.pixelSize: Theme.typeSize.caption }
                                        Meter {
                                            Layout.fillWidth: true
                                            amount: modelData.percent
                                            paintColor: Theme.dashboardChartSegments[index % Theme.dashboardChartSegments.length]
                                        }
                                        Dim { text: screen.percent(modelData.percent); font.pixelSize: Theme.typeSize.caption }
                                    }
                                }
                            }
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: width < Mui.breakpoint.sm ? 1 : 2
                        columnSpacing: 10
                        rowSpacing: 8
                        Item {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 0.47
                            implicitHeight: 91
                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 3
                                SectionHeader { text: "Practice timer"; symbol: 10 }
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 4
                                    Copy { Layout.fillWidth: true; text: screen.controller.formatClock(screen.core.setsPracticeSeconds, false); font.pixelSize: 19; font.bold: true; elide: Text.ElideLeft }
                                    OutlinedPillButton {
                                        text: screen.core.setsPracticeRunning ? "Pause practice timer" : "Start practice timer"
                                        label: ""
                                        symbol: screen.core.setsPracticeRunning ? 50 : 14
                                        filled: true
                                        implicitWidth: 32
                                        onClicked: screen.core.toggleSetsPracticeTimer(screen.controller.setsPracticeDuration)
                                    }
                                    OutlinedPillButton {
                                        text: "Practice timer settings"
                                        label: ""
                                        symbol: 33
                                        implicitWidth: 30
                                        onClicked: screen.practiceSettings()
                                    }
                                }
                            }
                        }
                        Item {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 0.53
                            implicitHeight: 91
                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 9
                                spacing: 4
                                SectionHeader { text: "Progress"; symbol: 3 }
                                Dim { Layout.alignment: Qt.AlignRight; text: screen.formatNumber(screen.overview.mastered) + " / " + screen.formatNumber(screen.overview.progressTotal) }
                                RowLayout {
                                    Layout.fillWidth: true
                                    Copy { text: screen.percent(screen.overview.percent); font.pixelSize: 16; font.bold: true }
                                    Meter { Layout.fillWidth: true; amount: screen.overview.percent }
                                }
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        implicitHeight: Math.max(132, recentContent.implicitHeight + 20)
                        ColumnLayout {
                            id: recentContent
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 9
                            spacing: 5
                            SectionHeader { text: "Recent activity"; symbol: 27; link: "View all"; onOpened: screen.navigate(3) }
                            Dim { visible: !screen.overview.recent.length; text: "Your activity will appear here." }
                            Repeater {
                                model: screen.overview.recent
                                ColumnLayout {
                                    required property int index
                                    required property var modelData
                                    Layout.fillWidth: true
                                    spacing: 4
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 5
                                        Icon { destination: modelData.icon; variant: "status"; ink: modelData.icon === 28 ? Theme.dashboardCorrect : screen.accent }
                                        Dim { Layout.fillWidth: true; text: modelData.label; elide: Text.ElideRight; font.pixelSize: Theme.typeSize.caption }
                                        Dim { text: modelData.detail; font.pixelSize: Theme.typeSize.caption }
                                    }
                                    Rectangle { visible: index + 1 < screen.overview.recent.length; Layout.fillWidth: true; implicitHeight: 1; color: screen.subtle }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    QtObject {
        id: builder
        property string editingId: ""
        property int templateIndex: 0
        property var sourceIds: []
        property var excluded: ({})
        property double seed: Math.floor(Math.random() * 2147483647)
        property var marking: screen.controller.defaultMarking
        property var sectionLimits: null
        property bool untimed: false
        readonly property string difficulty: difficultySelect.choice.toLowerCase()
        property var loadedFilters: ({})
        property bool preserveLoadedOrder: false

        function optionsWithSaved(values, saved) {
            return Array.from(new Set(values.concat(screen.filterSelections(saved)))).sort(Practice.compareClassification)
        }

        readonly property var source: {
            if (!screen.wizardOpen)
                return []
            if (poolSelect.currentIndex === 3)
                return screen.controller.questionsForIds(sourceIds)
            const picked = poolSelect.currentIndex === 1 ? screen.controller.selectedForSet : null
            const missed = poolSelect.currentIndex === 2 ? new Set(screen.controller.lastMissed) : null
            return picked || missed
                ? screen.controller.bank.filter(item => (!picked || picked[item.uid]) && (!missed || missed.has(item.uid)))
                : screen.controller.bank
        }
        readonly property var examPool: examSelect.choice ? source.filter(item => item.exam === examSelect.choice) : source
        readonly property var sectionPool: sectionSelect.choices.length
            ? examPool.filter(item => sectionSelect.choices.includes(item.section)) : examPool
        readonly property string keywords: keywordField.text.trim()
        property var sectionCounts: Object.create(null)
        property var moduleCounts: Object.create(null)
        property var expandedDomains: Object.create(null)
        property var picks: []
        property var summary: emptySummary
        readonly property var emptySummary: ({
            rawEligible: 0, eligible: 0, selected: 0, single: 0, multi: 0,
            requested: 0, excluded: 0, unmatchedBlueprint: 0, classificationReview: 0, domains: [], blueprint: null
        })
        property int generation: 0
        property int request: 0
        property int offset: 0
        property bool scanning: false
        property bool pending: false
        property string calculationError: ""
        readonly property var criteria: ({
            source, exam: examSelect.choice, sections: sectionSelect.choices, topics: topicSelect.choices,
            keywords, difficulty, tag: tagSelect.choice.toLowerCase(), type: typeSelect.currentIndex,
            excluded, savedSource: poolSelect.currentIndex === 3,
            history: screen.controller.answerHistory, mastery: screen.controller.masteryRevisions,
            skipMastered: screen.skipMastered, skipWrong: screen.skipPreviouslyWrong
        })
        onCriteriaChanged: if (screen.wizardOpen) restartScan()

        readonly property int mode: countMode.currentIndex
        readonly property bool useAll: mode === 0 && allQuestions.checked
        readonly property bool shuffle: orderSelect.currentIndex <= 0 && shuffleChoice.checked
        readonly property var settings: ({
            mode, exam: examSelect.choice, domainQuotas: sectionCounts, moduleQuotas: moduleCounts,
            count: countField.value, useAll, mixed: typeSelect.currentIndex === 1,
            seed: preserveLoadedOrder ? null : seed,
            bankOrder: !shuffle, order: Practice.questionOrderKeys[orderSelect.currentIndex],
            allowSimilar: repeatedAnswers.checked
        })
        onSettingsChanged: if (screen.wizardOpen) scheduleAllocation()

        function restartScan() {
            ++generation
            offset = 0
            scanning = true
            pending = true
            calculationError = ""
            scanDelay.restart()
        }

        function scanBatch() {
            const filter = criteria
            const rows = []
            const end = Math.min(offset + (filter.keywords ? 256 : 1024), filter.source.length)
            const deadline = Date.now() + 4
            let index = offset
            for (; index < end; ++index) {
                if (index > offset && index % 32 === 0 && Date.now() >= deadline)
                    break
                const question = filter.source[index]
                if ((filter.exam && question.exam !== filter.exam)
                        || (filter.sections.length && !filter.sections.includes(question.section))
                        || (filter.topics.length && !filter.topics.includes(Allocation.moduleKey(question.section, question.topic)))
                        || (filter.difficulty && (question.difficulty || "").toLowerCase() !== filter.difficulty)
                        || (filter.tag && !(question.tags || []).some(tag => tag.toLowerCase() === filter.tag))
                        || (filter.type && (!question.choices.length || (filter.type === 2 && question.correct.length !== 1)
                            || (filter.type === 3 && question.correct.length <= 1)))
                        || filter.excluded[question.uid] === true || !Practice.eligible(question)
                        || (!filter.savedSource && !screen.controller.keepForPractice(question)))
                    continue
                const row = { index, exam: question.exam || "", section: question.section || "",
                    topic: question.topic || "",
                    difficultyRank: QuestionImport.difficultyLevels.indexOf(QuestionImport.difficultyName(question.difficulty)),
                    prompt: question.prompt || "", scenario: question.scenario || "",
                    answers: Practice.keyed(question) && question.type !== "descriptive"
                        ? question.correct.map(answer => String(question.choices.length ? question.choices[answer]
                            : question.type === "numerical" ? Number(answer) : answer)) : [],
                    answerKind: question.choices.length ? Math.min(2, question.correct.length) : 0 }
                if (filter.keywords) {
                    row.uid = question.uid
                    row.tags = question.tags || []
                }
                rows.push(row)
            }
            const matching = filter.keywords ? new Set(screen.core.setKeywordMatches(rows, filter.keywords)) : null
            const eligible = matching ? rows.filter(row => matching.has(row.uid)) : rows
            if (eligible.length)
                allocationWorker.sendMessage({ generation, rows: eligible })
            offset = index
            scanning = offset < filter.source.length
            if (scanning)
                scanBatchTimer.restart()
            else
                scheduleAllocation()
        }

        function scheduleAllocation() {
            ++request
            pending = true
            calculationError = ""
            if (!scanning)
                allocationDelay.restart()
        }

        function applyAllocation(message) {
            if (!screen.wizardOpen || message.generation !== generation || message.request !== request)
                return
            calculationError = message.error || ""
            if (message.error) {
                picks = []
                summary = emptySummary
                console.warn("Set allocation:", message.error)
                pending = false
                return
            }
            picks = message.result.indices.map(index => criteria.source[index])
            summary = message.result
            pending = false
        }

        function setGroupCount(section, topic, value) {
            const domain = topic === null
            const original = domain ? sectionCounts : moduleCounts
            const key = domain ? section : Allocation.moduleKey(section, topic)
            const updated = Object.assign(Object.create(null), original)
            if (value)
                updated[key] = value
            else
                delete updated[key]
            if (domain)
                sectionCounts = updated
            else
                moduleCounts = updated
        }

        function restoreGroupCounts(saved, modules = false) {
            const counts = Object.create(null)
            for (const [name, count] of Object.entries(saved || {})) {
                if (!Number.isInteger(count) || count <= 0 || count > 1000000)
                    continue
                if (modules) {
                    try {
                        const pair = JSON.parse(name)
                        if (!Array.isArray(pair) || pair.length !== 2 || pair.some(value => typeof value !== "string"))
                            continue
                    } catch (error) {
                        continue
                    }
                }
                counts[name] = count
            }
            return counts
        }

        readonly property var domains: summary.domains
        readonly property string domainNames: JSON.stringify(domains.map(domain => domain.name))
        readonly property var domainsByName: {
            const map = Object.create(null)
            for (const domain of domains)
                map[domain.name] = domain
            return map
        }

        function setExpanded(name, expanded) {
            const updated = Object.assign(Object.create(null), expandedDomains)
            updated[name] = expanded
            expandedDomains = updated
        }

        readonly property string setName: nameField.text.trim() || keywords || "Practice set " + (screen.controller.savedSets.length + 1)
        readonly property int requestedCount: mode === 2 || mode === 3
            ? Object.values(mode === 2 ? sectionCounts : moduleCounts).reduce((sum, count) => sum + count, 0)
            : useAll ? summary.eligible : countField.value
        readonly property string countError: {
            if (pending)
                return ""
            if (calculationError)
                return "Question allocation could not be calculated. Change a filter or allocation setting to retry."
            if (mode === 1 && !summary.blueprint)
                return "Choose a supported exam in Question Filters to use its official blueprint."
            if (!summary.rawEligible)
                return "No eligible questions match these filters."
            if (!requestedCount)
                return mode >= 2 ? "Enter a count for at least one " + (mode === 2 ? "domain." : "module.")
                    : "No eligible questions match these filters."
            if (picks.length === requestedCount)
                return ""
            if (typeSelect.currentIndex === 1 && !picks.length)
                return "This allocation needs an eligible single-answer and multi-select question."
            return "Only " + screen.formatNumber(picks.length) + " of " + screen.formatNumber(requestedCount)
                + " requested questions fit. Adjust the counts, question filters, or similarity setting."
        }
        readonly property bool ready: !pending && !calculationError && picks.length > 0
            && picks.length === requestedCount && (untimed || screen.minutes > 0)
        readonly property string draftSignature: JSON.stringify([
            nameField.text, poolSelect.currentIndex, templateIndex, keywordField.text, examSelect.selected,
            sectionSelect.selected, topicSelect.selected, tagSelect.selected, difficulty, typeSelect.currentIndex,
            orderSelect.currentIndex, countField.value, allQuestions.checked, minutesField.text, untimed, shuffleChoice.checked,
            mode, sectionCounts, moduleCounts, repeatedAnswers.checked, excluded, seed
        ])

        function clearFilters() {
            keywordField.clear()
            examSelect.clearFilter()
            sectionSelect.clearFilter()
            topicSelect.clearFilter()
            tagSelect.clearFilter()
            difficultySelect.clearFilter()
            excluded = {}
        }

        function reset() {
            editingId = ""
            templateIndex = 0
            sourceIds = []
            loadedFilters = {}
            preserveLoadedOrder = false
            poolSelect.currentIndex = 0
            clearFilters()
            nameField.clear()
            countField.value = 30
            countMode.currentIndex = 0
            sectionCounts = Object.create(null)
            moduleCounts = Object.create(null)
            expandedDomains = Object.create(null)
            picks = []
            summary = emptySummary
            repeatedAnswers.checked = true
            minutesField.text = "15"
            typeSelect.currentIndex = 0
            shuffleChoice.checked = true
            orderSelect.currentIndex = 0
            allQuestions.checked = false
            marking = screen.controller.defaultMarking
            sectionLimits = null
            untimed = false
            seed = Math.floor(Math.random() * 2147483647)
        }

        function applyTemplate(template) {
            const oldName = screen.templates[templateIndex].name
            if (!nameField.text.trim() || (templateIndex > 0 && nameField.text === oldName))
                nameField.text = template > 0 ? screen.templates[template].name : ""
            templateIndex = template
            countField.value = template === 1 ? 20 : 30
            minutesField.text = template === 1 ? "10" : template === 3 ? "120" : "15"
            allQuestions.checked = template === 3
            untimed = false
        }

        function loadSet(set, copy) {
            if (!set || !set.ids?.length)
                return false
            reset()
            editingId = copy ? "" : set.setId
            sourceIds = set.ids.slice()
            loadedFilters = set.filters || {}
            poolSelect.currentIndex = 3
            nameField.text = set.name + (copy ? " copy" : "")
            countField.value = Math.max(1, Math.min(set.ids.length, loadedFilters.count || set.ids.length))
            templateIndex = Math.max(0, Math.min(screen.templates.length - 1, Number(loadedFilters.template) || 0))
            minutesField.text = String(set.minutes)
            typeSelect.currentIndex = set.mixedChoice ? 1 : ([2, 3].includes(loadedFilters.type) ? loadedFilters.type : 0)
            orderSelect.currentIndex = Math.max(0, Practice.questionOrderKeys.indexOf(loadedFilters.order))
            shuffleChoice.checked = orderSelect.currentIndex === 0 && !!loadedFilters.shuffle
            allQuestions.checked = loadedFilters.all ?? true
            const savedMode = ["random", "blueprint", "domain", "module"].indexOf(loadedFilters.allocationMode)
            countMode.currentIndex = savedMode >= 0 ? savedMode
                : loadedFilters.countGroup === "section" ? 2 : loadedFilters.countGroup === "topic" ? 3 : 0
            sectionCounts = restoreGroupCounts(loadedFilters.sectionCounts)
            moduleCounts = restoreGroupCounts(loadedFilters.moduleCounts, true)
            if (savedMode < 0 && loadedFilters.countGroup === "topic") {
                const legacyCounts = restoreGroupCounts(loadedFilters.topicCounts)
                const converted = Object.create(null)
                for (const question of screen.controller.questionsForIds(sourceIds)) {
                    if (!legacyCounts[question.topic || ""])
                        continue
                    const key = Allocation.moduleKey(question.section, question.topic)
                    converted[key] = (converted[key] || 0) + 1
                }
                moduleCounts = converted
            }
            repeatedAnswers.checked = loadedFilters.allowSimilarAnswers ?? loadedFilters.allowRepeatedAnswers ?? true
            marking = set.marking || screen.controller.defaultMarking
            sectionLimits = set.sectionLimits || null
            untimed = !!set.untimed
            examSelect.restore(loadedFilters.exam)
            sectionSelect.restore(loadedFilters.sections ?? loadedFilters.section)
            const legacyTopics = screen.filterSelections(loadedFilters.topics ?? loadedFilters.topic)
            const moduleKeys = loadedFilters.moduleFilters ?? Classification.moduleKeys(
                screen.controller.questionsForIds(sourceIds).filter(question => legacyTopics.includes(question.topic)))
            topicSelect.restore(moduleKeys)
            difficultySelect.restore(QuestionImport.difficultyLevels.find(level => level.toLowerCase() === loadedFilters.difficulty))
            tagSelect.restore(loadedFilters.tag)
            keywordField.text = loadedFilters.keywords || ""
            preserveLoadedOrder = true
            return true
        }

        function snapshot() {
            return { setId: editingId || screen.controller.newSetId(),
                name: setName,
                ids: picks.map(item => item.uid), minutes: screen.minutes || 15,
                mixedChoice: typeSelect.currentIndex === 1, marking, untimed, sectionLimits: sectionLimits || undefined,
                filters: { source: poolSelect.currentIndex === 3 && loadedFilters.source ? loadedFilters.source : poolSelect.currentText,
                           exam: examSelect.choice, keywords: keywordField.text.trim(),
                           sections: sectionSelect.choices, moduleFilters: topicSelect.choices, difficulty,
                           tag: tagSelect.choice, type: typeSelect.currentIndex,
                           count: countField.value, all: allQuestions.checked, shuffle, template: templateIndex,
                           allocationMode: ["random", "blueprint", "domain", "module"][mode],
                           sectionCounts, moduleCounts, allowSimilarAnswers: repeatedAnswers.checked,
                           order: Practice.questionOrderKeys[orderSelect.currentIndex] || "default" } }
        }

        function save() {
            if (!ready)
                return
            const set = snapshot()
            if (screen.controller.saveSetDraft(set)) {
                editingId = set.setId
                screen.focusSetId = set.setId
                screen.wizardOpen = false
            }
        }
    }

    readonly property var activeFilters: {
        const filters = []
        if (builder.keywords)
            filters.push({label: "Keywords", value: builder.keywords, remove: () => keywordField.clear()})
        if (examSelect.choice)
            filters.push({label: "Exam", value: examSelect.choice, remove: () => examSelect.remove(examSelect.choice)})
        for (const section of sectionSelect.choices)
            filters.push({label: "Domain", value: section, remove: () => sectionSelect.remove(section)})
        for (const topic of topicSelect.choices)
            filters.push({label: "Module", value: Classification.moduleLabel(topic), remove: () => topicSelect.remove(topic)})
        if (builder.difficulty)
            filters.push({label: "Difficulty", value: difficultySelect.choice, remove: () => difficultySelect.clearFilter()})
        if (tagSelect.choice)
            filters.push({label: "Tag", value: tagSelect.choice, remove: () => tagSelect.remove(tagSelect.choice)})
        if (typeSelect.currentIndex > 0)
            filters.push({label: "Question type", value: typeSelect.currentText, remove: () => { typeSelect.currentIndex = 0 }})
        if (screen.skipMastered)
            filters.push({label: "Skip", value: "Mastered", remove: () => screen.skipChanged(false)})
        if (screen.skipPreviouslyWrong)
            filters.push({label: "Skip", value: "Previously wrong", remove: () => screen.skipWrongChanged(false)})
        if (Object.keys(builder.excluded).length)
            filters.push({label: "Excluded in preview", value: String(Object.keys(builder.excluded).length),
                          remove: () => screen.clearExclusions()})
        return filters
    }

    onWizardOpenChanged: if (!wizardOpen) {
        scanDelay.stop()
        scanBatchTimer.stop()
        allocationDelay.stop()
        allocationWorker.sendMessage({ generation: ++builder.generation, reset: true })
        builder.picks = []
        builder.summary = builder.emptySummary
        builder.pending = false
    }

    WorkerScript {
        id: allocationWorker
        source: "SetAllocationWorker.mjs"
        onMessage: message => builder.applyAllocation(message)
    }
    Timer {
        id: scanDelay
        interval: 40
        onTriggered: {
            allocationWorker.sendMessage({ generation: builder.generation, reset: true })
            builder.scanBatch()
        }
    }
    Timer {
        id: scanBatchTimer
        interval: 1
        onTriggered: if (!scanDelay.running && screen.wizardOpen) builder.scanBatch()
    }
    Timer {
        id: allocationDelay
        interval: 45
        onTriggered: if (!builder.scanning && screen.wizardOpen)
            allocationWorker.sendMessage({ generation: builder.generation, request: builder.request, settings: builder.settings })
    }

    readonly property string countText: builder.useAll
        ? (repeatedAnswers.checked ? "All eligible questions" : "All eligible questions with distinct answers")
        : builder.requestedCount + (builder.requestedCount === 1 ? " question" : " questions")
    readonly property string timeText: builder.untimed ? "Unlimited" : screen.minutes > 0 ? screen.minutes + " min" : "Not set"
    readonly property string allocationLabel: Allocation.modes[builder.mode] || Allocation.modes[0]
    readonly property string similarityText: repeatedAnswers.checked ? "Allowed"
        : "Filtered · " + screen.formatNumber(builder.summary.excluded) + " excluded"
    readonly property string configText: allocationLabel + " · " + countText + " · " + timeText
        + "\n" + orderSelect.currentText + " · Shuffle " + (builder.shuffle ? "on" : "off")
    readonly property int otherCount: builder.summary.selected - builder.summary.single - builder.summary.multi

    function clearAllWizardFilters() {
        builder.clearFilters()
        typeSelect.currentIndex = 0
        if (screen.skipMastered)
            screen.skipChanged(false)
        if (screen.skipPreviouslyWrong)
            screen.skipWrongChanged(false)
    }

    component WizardTitle: ColumnLayout {
        required property string title
        required property string detail
        Layout.fillWidth: true
        spacing: 3
        Heading { Layout.fillWidth: true; text: parent.title; role: "headline"; wrapMode: Text.WordWrap }
        Dim { Layout.fillWidth: true; text: parent.detail; wrapMode: Text.WordWrap }
    }

    component SummaryLine: Item {
        id: summaryLine
        required property string caption
        required property string value
        Layout.fillWidth: true
        implicitHeight: Math.max(propertyLabel.implicitHeight, propertyValue.implicitHeight)

        Copy {
            id: propertyLabel
            anchors.left: parent.left
            anchors.top: parent.top
            width: (parent.width - Mui.spacing(1.5)) * 0.4
            role: "body2"
            secondary: true
            text: summaryLine.caption
            wrapMode: Text.WordWrap
        }
        Copy {
            id: propertyValue
            anchors.left: propertyLabel.right
            anchors.leftMargin: Mui.spacing(1.5)
            anchors.right: parent.right
            anchors.top: parent.top
            horizontalAlignment: Text.AlignRight
            text: summaryLine.value
            role: "body2"
            wrapMode: Text.Wrap
            maximumLineCount: 3
            elide: Text.ElideRight
        }
    }

    component DistributionLine: RowLayout {
        id: distributionLine
        required property string caption
        required property int count
        Layout.fillWidth: true
        spacing: Mui.spacing(1)
        Copy {
            Layout.fillWidth: true
            text: distributionLine.caption
            secondary: true
            role: "body2"
            wrapMode: Text.Wrap
        }
        Copy { text: screen.formatNumber(distributionLine.count); role: "body2" }
    }

    component WizardGroup: ExpressiveSurface {
        id: group
        required property string title
        required property int symbol
        default property alias controls: groupContent.data
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignTop
        role: "nested"
        followOpacity: false
        radius: Theme.dashboardInnerRadius
        bottomRightRadius: AppShape.extraLarge
        implicitHeight: groupContent.implicitHeight + 24

        ColumnLayout {
            id: groupContent
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 12
            spacing: 8
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                ExpressiveIcon { symbol: group.symbol; ink: screen.accent; variant: "heading"; alignmentTarget: groupLabel; alignmentContext: "heading"; Layout.alignment: Qt.AlignVCenter }
                ExpressiveText { id: groupLabel; role: "label"; text: group.title }
            }
        }
    }

    component ReviewLine: Rectangle {
        id: reviewLine
        required property string title
        required property string detail
        required property int destination
        Layout.fillWidth: true
        color: screen.fillField
        radius: Theme.dashboardInnerRadius
        implicitHeight: reviewRow.implicitHeight + 22
        RowLayout {
            id: reviewRow
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 11
            spacing: 12
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                Copy { text: reviewLine.title; font.weight: Font.DemiBold }
                Dim { Layout.fillWidth: true; text: reviewLine.detail; wrapMode: Text.Wrap }
            }
            OutlinedPillButton {
                text: "Edit " + reviewLine.title.toLowerCase()
                label: "Edit"
                symbol: 13
                onClicked: screen.switchStep(reviewLine.destination)
            }
        }
    }

    ExpressiveDialog {
        id: discardDialog
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(410, screen.width - 32)
        title: "Discard unsaved changes?"
        modal: true
        focus: true
        body: Copy {
            text: "Your changes to this draft set will be lost."
            wrapMode: Text.WordWrap
        }
        footer: ExpressiveActions {
            ExpressiveButton { text: "Keep editing"; onClicked: discardDialog.reject() }
            ExpressiveButton { text: "Discard"; filled: true; destructive: true; onClicked: discardDialog.accept() }
        }
        onAccepted: {
            const action = screen.pendingDiscard
            screen.pendingDiscard = null
            if (action)
                action()
        }
        onRejected: screen.pendingDiscard = null
    }

    ColumnLayout {
        id: wizard
        visible: screen.wizardOpen
        anchors.fill: parent
        anchors.topMargin: screen.wide ? 34 : 13
        anchors.bottomMargin: 15
        anchors.leftMargin: screen.wide ? Math.max(32, screen.width * 0.055) : 14
        anchors.rightMargin: anchors.leftMargin
        spacing: 13

        GridLayout {
            Layout.fillWidth: true
            columns: screen.wide ? 2 : 1
            columnSpacing: 14
            rowSpacing: 2
            RowLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 110
                Layout.preferredWidth: wizard.width * 0.39
                spacing: 14
                ExpressiveIcon { symbol: 1 }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Heading {
                        Layout.fillWidth: true
                        text: builder.editingId ? "Edit Set" : "Create Set"
                        role: "display"
                        font.pixelSize: screen.wide ? Theme.typeSize.display : 29
                    }
                    ExpressiveButton {
                        text: "Back to Sets"
                        symbol: 21
                        quiet: true

                        implicitHeight: 32
                        leftPadding: 0
                        onClicked: screen.leaveWizard()
                    }
                }
            }

            RowLayout {
                id: stepper
                Layout.fillWidth: true
                Layout.preferredWidth: wizard.width * 0.61
                spacing: 5
                Repeater {
                    model: screen.steps
                    delegate: Button {
                        id: stepButton
                        required property int index
                        required property string modelData
                        readonly property bool current: screen.step === index
                        readonly property bool completed: !current && index < screen.reached
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.minimumWidth: 0
                        implicitHeight: implicitContentHeight + 2 * Mui.spacing(1)
                        hoverEnabled: true
                        text: modelData
                        enabled: index <= screen.reached
                        Accessible.description: current ? "Current step" : completed ? "Completed step" : "Upcoming step"
                        onClicked: screen.switchStep(index)
                        background: Rectangle {
                            color: stepButton.hovered ? screen.fillField : "transparent"
                            radius: Theme.dashboardInnerRadius
                            border.width: stepButton.visualFocus ? 2 : 0
                            border.color: screen.accent
                            Behavior on color { ColorAnimation { duration: screen.motion } }
                            Rectangle {
                                visible: stepButton.index + 1 < screen.steps.length
                                x: parent.width / 2 + 23
                                y: 27
                                width: Math.max(0, parent.width + stepper.spacing - 46)
                                height: 2
                                radius: AppShape.extraSmall
                                color: stepButton.index < screen.reached ? screen.accent : screen.subtle
                                Behavior on color { ColorAnimation { duration: screen.motion } }
                            }
                        }
                        contentItem: ColumnLayout {
                            spacing: 4
                            Rectangle {
                                Layout.alignment: Qt.AlignHCenter
                                implicitWidth: 36
                                implicitHeight: 36
                                radius: AppShape.full(width, height)
                                color: stepButton.current ? screen.accent
                                    : stepButton.completed ? Theme.dashboardAccentContainer : screen.fillField
                                Behavior on color { ColorAnimation { duration: screen.motion } }
                                Icon {
                                    anchors.centerIn: parent
                                    visible: stepButton.completed
                                    variant: "status"
                                    destination: 16
                                    ink: screen.accent
                                }
                                Copy {
                                    anchors.centerIn: parent
                                    visible: !stepButton.completed
                                    text: String(stepButton.index + 1)
                                    color: stepButton.current ? Theme.dashboardOnAccent : screen.ink
                                    font.weight: Font.DemiBold
                                }
                            }
                            Copy {
                                Layout.fillWidth: true
                                text: stepButton.modelData
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                color: stepButton.current ? screen.ink : screen.muted
                                font.pixelSize: screen.wide ? 14 : 11
                                font.weight: stepButton.current ? Font.DemiBold : Font.Normal
                            }
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.maximumWidth: 1474
            Layout.alignment: Qt.AlignHCenter
            spacing: 14

            Flickable {
                id: wizardScroll
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: wizardBody.height
                clip: true
                layer.enabled: GraphicsInfo.api === GraphicsInfo.Software
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                Rectangle {
                    parent: wizardScroll
                    anchors.fill: parent
                    visible: wizardScroll.layer.enabled
                    z: -1
                    color: Theme.dashboardBackground
                }

                GridLayout {
                    id: wizardBody
                    width: Math.min(parent.width, 1474)
                    x: (wizardScroll.width - width) / 2
                    height: implicitHeight
                    columns: 1
                    rowSpacing: 10

                    TonalCard {
                        id: pagePanel
                        Layout.row: 0
                        Layout.column: 0
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignTop
                        Layout.preferredWidth: wizardBody.width
                        implicitHeight: pages.implicitHeight + (screen.wide ? 42 : 24)

                        ColumnLayout {
                            id: pages
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: screen.wide ? 21 : 12
                            spacing: 0

                            ColumnLayout {
                                visible: screen.step === 0
                                Layout.fillWidth: true
                                spacing: 13
                                WizardTitle { title: "Basics"; detail: "Name the set, choose its source, and pick a template." }
                                FormRow {
                                    label: "Set name"
                                    Field { id: nameField; Layout.fillWidth: true; placeholderText: "Name your set" }
                                }
                                FormRow {
                                    label: "Question bank"
                                    DropdownField {
                                        id: poolSelect
                                        Layout.fillWidth: true
                                        Accessible.name: "Question bank source"
                                        model: builder.sourceIds.length
                                             ? ["Entire question bank", "Picked questions", "Missed in last attempt", "Saved set questions"]
                                             : ["Entire question bank", "Picked questions", "Missed in last attempt"]
                                        onActivated: builder.clearFilters()
                                    }
                                }
                                Copy { text: "Template"; font.weight: Font.DemiBold }
                                GridLayout {
                                    Layout.fillWidth: true
                                    columns: width >= 660 ? 4 : 2
                                    columnSpacing: 8
                                    rowSpacing: 8
                                    Repeater {
                                        model: screen.templates
                                        TemplateCard {
                                            required property int index
                                            required property var modelData
                                            text: modelData.name
                                            summary: modelData.detail
                                            symbol: modelData.icon
                                            selected: builder.templateIndex === index
                                            onClicked: if (!selected) builder.applyTemplate(index)
                                        }
                                    }
                                }
                            }

                            ColumnLayout {
                                visible: screen.step === 1
                                Layout.fillWidth: true
                                spacing: 10
                                WizardTitle { title: "Question Filters"; detail: "Choose which questions are eligible for this set." }
                                FormRow {
                                    label: "Keywords"
                                    Field {
                                        id: keywordField
                                        Layout.fillWidth: true
                                        placeholderText: "Search questions, domains, modules, and tags"
                                        Accessible.name: "Set keywords"
                                    }
                                }
                                WizardGroup {
                                    title: "Scope"
                                    symbol: 1
                                    FormRow {
                                        label: "Exam"
                                        FilterPicker {
                                            id: examSelect
                                            caption: "Exams"
                                            allLabel: "All exams"
                                            options: builder.optionsWithSaved(Practice.fieldValues(builder.source, "exam"), builder.loadedFilters.exam)
                                            onUserChanged: { sectionSelect.clearFilter(); topicSelect.clearFilter(); tagSelect.clearFilter() }
                                        }
                                    }
                                    FormRow {
                                        label: "Domains"
                                        FilterPicker {
                                            id: sectionSelect
                                            caption: "Domains"
                                            allLabel: "All domains"
                                            multiple: true
                                            options: builder.optionsWithSaved(Practice.fieldValues(builder.examPool, "section"), builder.loadedFilters.sections ?? builder.loadedFilters.section)
                                        }
                                    }
                                    FormRow {
                                        label: "Modules"
                                        FilterPicker {
                                            id: topicSelect
                                            caption: "Modules"
                                            allLabel: "All modules"
                                            multiple: true
                                            options: Classification.moduleKeys(builder.sectionPool)
                                            displayOption: Classification.moduleLabel
                                        }
                                    }
                                }
                                FormRow {
                                    label: "Difficulty"
                                    FilterPicker {
                                        id: difficultySelect
                                        caption: "Difficulty"
                                        allLabel: "Any difficulty"
                                        options: QuestionImport.difficultyLevels
                                    }
                                }
                                FormRow {
                                    label: "Tag"
                                    FilterPicker {
                                        id: tagSelect
                                        caption: "Tags"
                                        allLabel: "Any tag"
                                        options: builder.optionsWithSaved(Practice.tagValues(builder.sectionPool), builder.loadedFilters.tag)
                                    }
                                }
                                FormRow {
                                    label: "Question type"
                                    DropdownField {
                                        id: typeSelect
                                        Layout.fillWidth: true
                                        Accessible.name: "Question type"
                                        model: ["Any question type", "Mix single and multiple answers", "Single answer only", "Multi-select only"]
                                    }
                                }
                                Flow {
                                    Layout.fillWidth: true
                                    spacing: 14
                                    ToggleRow { text: "Skip mastered globally"; checked: screen.skipMastered; onToggled: screen.skipChanged(checked) }
                                    ToggleRow { text: "Skip previously wrong questions"; checked: screen.skipPreviouslyWrong; onToggled: screen.skipWrongChanged(checked) }
                                }
                                RowLayout {
                                    Layout.fillWidth: true
                                    Copy { Layout.fillWidth: true; text: builder.pending ? "Updating eligible questions…" : screen.formatNumber(builder.summary.eligible) + " eligible"; font.weight: Font.DemiBold; wrapMode: Text.WordWrap }
                                    OutlinedPillButton {
                                        text: "Clear All"
                                        enabled: screen.activeFilters.length > 0
                                        onClicked: screen.clearAllWizardFilters()
                                    }
                                }
                                Flow {
                                    Layout.fillWidth: true
                                    spacing: 6
                                    Repeater {
                                        model: screen.activeFilters
                                        OutlinedPillButton {
                                            required property var modelData
                                            width: Math.min(implicitWidth, parent.width)
                                            text: modelData.label + ": " + modelData.value
                                            label: text + "   ×"
                                            Accessible.name: "Remove " + text
                                            onClicked: modelData.remove()
                                        }
                                    }
                                }
                            }

                            ColumnLayout {
                                visible: screen.step === 2
                                Layout.fillWidth: true
                                spacing: 13
                                WizardTitle { title: "Configuration"; detail: "Allocate questions, then set the order and time limit." }

                                WizardGroup {
                                    title: "Question allocation"
                                    symbol: 0
                                    FormRow {
                                        label: "Allocation mode"
                                        labelWidth: 150
                                        DropdownField {
                                            id: countMode
                                            Layout.fillWidth: true
                                            model: Allocation.modes
                                            Accessible.name: "Allocation mode"
                                        }
                                    }
                                    FormRow {
                                        label: "Question count"
                                        labelWidth: 150
                                        visible: builder.mode <= 1
                                        CountInput {
                                            id: countField
                                            from: 1
                                            value: 30
                                            enabled: !builder.useAll
                                            Accessible.name: "Question count"
                                        }
                                        ToggleRow { id: allQuestions; text: "Use All"; visible: builder.mode === 0 }
                                    }
                                    ToggleRow {
                                        id: repeatedAnswers
                                        text: "Allow similar-answer questions"
                                        checked: true
                                        Layout.fillWidth: true
                                        Accessible.description: "Allow questions that test the same concept and have equivalent correct answers"
                                    }
                                    Dim {
                                        Layout.fillWidth: true
                                        text: "Turn this off to keep one question from each group with a similar prompt and equivalent answer. Shared answer text alone does not count."
                                        wrapMode: Text.WordWrap
                                    }
                                    Dim {
                                        Layout.fillWidth: true
                                        visible: builder.summary.classificationReview > 0
                                        color: Theme.dashboardPending
                                        text: screen.formatNumber(builder.summary.classificationReview)
                                            + " questions have domain or module labels to review in the Question Bank."
                                        wrapMode: Text.WordWrap
                                    }
                                    Dim {
                                        Layout.fillWidth: true
                                        text: builder.pending ? "Updating eligible questions…"
                                            : screen.formatNumber(builder.summary.eligible) + " eligible · "
                                              + screen.formatNumber(builder.summary.excluded)
                                              + (builder.summary.excluded === 1 ? " similar question excluded" : " similar questions excluded")
                                        wrapMode: Text.WordWrap
                                    }
                                    Dim {
                                        Layout.fillWidth: true
                                        visible: builder.mode === 1
                                        text: builder.summary.blueprint ? builder.summary.blueprint.code + " · Official exam weights"
                                            : "Supported blueprints  CLF-C02 and SAA-C03"
                                        wrapMode: Text.WordWrap
                                    }
                                    Dim {
                                        Layout.fillWidth: true
                                        visible: builder.mode === 1 && builder.summary.unmatchedBlueprint > 0
                                        text: screen.formatNumber(builder.summary.unmatchedBlueprint) + " questions outside the official domains"
                                        wrapMode: Text.WordWrap
                                    }
                                    OutlinedPillButton {
                                        visible: builder.mode === 1
                                        text: builder.summary.blueprint ? "Open official exam guide" : "Choose exam"
                                        onClicked: {
                                            if (builder.summary.blueprint)
                                                Qt.openUrlExternally(builder.summary.blueprint.guide)
                                            else
                                                screen.switchStep(1)
                                        }
                                    }
                                    Repeater {
                                        model: builder.mode === 1 ? builder.summary.blueprint?.domains || [] : []
                                        RowLayout {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            Copy {
                                                Layout.fillWidth: true
                                                text: parent.modelData.name + " · " + parent.modelData.weight + "%"
                                                wrapMode: Text.Wrap
                                            }
                                            Dim {
                                                text: parent.modelData.requested + " needed · " + parent.modelData.available + " eligible"
                                                color: parent.modelData.requested > parent.modelData.available
                                                    ? Theme.dashboardIncorrect : screen.muted
                                            }
                                        }
                                    }
                                    DistributionScroll {
                                        visible: builder.mode >= 2 && builder.domains.length > 0
                                        maximumHeight: Math.max(155, Math.min(315, screen.height * 0.37))
                                        backing: Theme.expressiveSurface("nested")
                                        Repeater {
                                            model: builder.mode >= 2 ? JSON.parse(builder.domainNames) : []
                                            Disclosure {
                                                id: domainGroup
                                                required property string modelData
                                                readonly property var domain: builder.domainsByName[modelData]
                                                readonly property string name: modelData || "Unassigned domain"
                                                readonly property string moduleNames: JSON.stringify(
                                                    (domain?.modules || []).map(module => module.name))
                                                readonly property var modulesByName: {
                                                    const map = Object.create(null)
                                                    for (const module of domain?.modules || [])
                                                        map[module.name] = module
                                                    return map
                                                }
                                                readonly property int target: builder.mode === 2 ? builder.sectionCounts[modelData] || 0
                                                    : (domain?.modules || []).reduce((sum, module) =>
                                                        sum + (builder.moduleCounts[Allocation.moduleKey(modelData, module.name)] || 0), 0)
                                                title: name + " · " + target + " requested · " + (domain?.available ?? 0) + " eligible"
                                                showChevron: true
                                                expanded: !!builder.expandedDomains[modelData]
                                                onExpansionToggled: expanded => builder.setExpanded(modelData, expanded)

                                                Loader {
                                                    Layout.fillWidth: true
                                                    active: domainGroup.expanded || domainGroup.detailsVisible
                                                    sourceComponent: ColumnLayout {
                                                        AllocationInput {
                                                            visible: builder.mode === 2
                                                            label: domainGroup.name
                                                            available: domainGroup.domain?.available ?? 0
                                                            selected: domainGroup.domain?.selected ?? 0
                                                            target: builder.sectionCounts[domainGroup.modelData] || 0
                                                            onCountChanged: count => builder.setGroupCount(domainGroup.modelData, null, count)
                                                        }
                                                        Repeater {
                                                            model: builder.mode === 3 ? JSON.parse(domainGroup.moduleNames) : []
                                                            AllocationInput {
                                                                required property string modelData
                                                                label: modelData || "Unassigned module"
                                                                accessibleLabel: domainGroup.name + ", " + label
                                                                available: domainGroup.modulesByName[modelData]?.available ?? 0
                                                                selected: domainGroup.modulesByName[modelData]?.selected ?? 0
                                                                target: builder.moduleCounts[Allocation.moduleKey(domainGroup.modelData, modelData)] || 0
                                                                onCountChanged: count => builder.setGroupCount(domainGroup.modelData, modelData, count)
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                    Copy {
                                        Layout.fillWidth: true
                                        text: screen.formatNumber(builder.requestedCount) + " requested"
                                            + (builder.pending ? "" : " · " + screen.formatNumber(builder.summary.selected) + " selected")
                                        font.weight: Font.DemiBold
                                        wrapMode: Text.WordWrap
                                    }
                                    Dim {
                                        Layout.fillWidth: true
                                        visible: !!builder.countError
                                        text: builder.countError
                                        color: Theme.dashboardIncorrect
                                        wrapMode: Text.WordWrap
                                    }
                                }

                                GridLayout {
                                    Layout.fillWidth: true
                                    columns: width >= 660 ? 2 : 1
                                    columnSpacing: 10
                                    rowSpacing: 10
                                    WizardGroup {
                                        title: "Question order"
                                        symbol: 21
                                        Layout.preferredWidth: 1
                                        FormRow {
                                            label: ""
                                            DropdownField {
                                                id: orderSelect
                                                Layout.fillWidth: true
                                                model: Practice.questionOrderLabels
                                                Accessible.name: "Question order"
                                                onActivated: {
                                                    if (currentIndex > 0)
                                                        shuffleChoice.checked = false
                                                }
                                            }
                                        }
                                    }
                                    WizardGroup {
                                        title: "Time limit"
                                        symbol: 10
                                        Layout.preferredWidth: 1
                                        FormRow {
                                            label: ""
                                            Field {
                                                id: minutesField
                                                Layout.preferredWidth: 100
                                                text: "15"
                                                horizontalAlignment: TextInput.AlignHCenter
                                                inputMethodHints: Qt.ImhDigitsOnly
                                                enabled: !builder.untimed
                                                Accessible.name: "Time limit in minutes"
                                            }
                                            ToggleRow { text: "Unlimited"; checked: builder.untimed; onToggled: builder.untimed = checked }
                                        }
                                        Dim {
                                            Layout.fillWidth: true
                                            visible: !builder.untimed && screen.minutes <= 0
                                            text: "Enter a positive time limit or select Unlimited."
                                            wrapMode: Text.WordWrap
                                        }
                                    }
                                    WizardGroup {
                                        title: "Shuffle"
                                        symbol: 6
                                        Layout.preferredWidth: 1
                                        ToggleRow {
                                            id: shuffleChoice
                                            text: "Shuffle questions"
                                            checked: true
                                            enabled: orderSelect.currentIndex === 0
                                            onToggled: builder.preserveLoadedOrder = false
                                        }
                                        Dim { visible: !shuffleChoice.enabled; text: "Shuffle is available with Default order." }
                                    }
                                }

                            }

                            ColumnLayout {
                                visible: screen.step === 3
                                Layout.fillWidth: true
                                spacing: 10
                                WizardTitle { title: "Review and Create"; detail: "Check the set details and preview the selected questions." }
                                ReviewLine {
                                    title: "Basics"
                                    detail: builder.setName + "\n" + poolSelect.currentText + " · " + screen.templates[builder.templateIndex].name
                                    destination: 0
                                }
                                ReviewLine {
                                    title: "Filters"
                                    detail: screen.activeFilters.length
                                        ? screen.activeFilters.map(filter => filter.label + ": " + filter.value).join(" · ")
                                        : "No filters applied"
                                    destination: 1
                                }
                                ReviewLine { title: "Configuration"; detail: screen.configText; destination: 2 }
                                Dim {
                                    Layout.fillWidth: true
                                    visible: !builder.ready
                                    text: !builder.summary.rawEligible ? "No eligible questions remain. Edit Filters to continue."
                                        : builder.countError ? builder.countError
                                        : "Review your question selection and time limit in Configuration."
                                    wrapMode: Text.WordWrap
                                }
                            }
                        }
                    }

                    TonalCard {
                        id: summaryCard
                        readonly property real inset: Mui.spacing(2)
                        parent: screen.wide ? summaryDock.contentItem : wizardBody
                        Layout.row: 1
                        Layout.column: 0
                        Binding on x { when: screen.wide; value: 0; restoreMode: Binding.RestoreNone }
                        Binding on y { when: screen.wide; value: 0; restoreMode: Binding.RestoreNone }
                        Binding on width { when: screen.wide; value: summaryDock.width - 8; restoreMode: Binding.RestoreNone }
                        Binding on height { when: screen.wide; value: summaryCard.implicitHeight; restoreMode: Binding.RestoreNone }
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignTop
                        Layout.preferredWidth: wizardBody.width
                        implicitHeight: summaryPanel.implicitHeight + 2 * inset
                        ColumnLayout {
                            id: summaryPanel
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: summaryCard.inset
                            spacing: Mui.spacing(1)
                            SectionHeader { text: "Set Summary"; symbol: 0 }
                            GridLayout {
                                Layout.fillWidth: true
                                columns: width >= Mui.spacing(26) ? 2 : 1
                                columnSpacing: Mui.spacing(1)
                                rowSpacing: Mui.spacing(1)
                                Repeater {
                                    model: [
                                        {label: "Selected", amount: builder.summary.selected},
                                        {label: "Eligible", amount: builder.summary.eligible}
                                    ].concat(screen.step >= 2 ? [
                                        {label: "Requested", amount: builder.requestedCount},
                                        {label: "Excluded", amount: builder.summary.excluded}
                                    ] : [])
                                    ExpressiveStat {
                                        required property int index
                                        required property var modelData
                                        value: screen.formatNumber(modelData.amount)
                                        caption: modelData.label
                                        valueSize: screen.step >= 2 ? Theme.typeSize.title : Theme.typeSize.headline
                                        color: index === 0 ? Theme.dashboardAccentContainer : screen.fillField
                                    }
                                }
                            }
                            SummaryLine { visible: screen.step < 3; caption: "Set name"; value: builder.setName }
                            SummaryLine { visible: screen.step < 3; caption: "Question bank"; value: poolSelect.currentText }
                            SummaryLine { visible: screen.step === 0; caption: "Template"; value: screen.templates[builder.templateIndex].name }
                            SummaryLine { visible: screen.step === 1; caption: "Active filters"; value: String(screen.activeFilters.length) }
                            SummaryLine { visible: screen.step === 2; caption: "Time limit"; value: screen.timeText }
                            SummaryLine { visible: screen.step >= 2; caption: "Allocation"; value: screen.allocationLabel }
                            SummaryLine { visible: screen.step >= 2; caption: "Similar answers"; value: screen.similarityText }
                            Dim {
                                visible: screen.step >= 2 && builder.pending
                                Layout.fillWidth: true
                                text: "Updating allocation…"
                            }
                            DistributionScroll {
                                visible: screen.step >= 2 && builder.summary.selected > 0
                                maximumHeight: Math.max(90, Math.min(220, wizardScroll.height * 0.27))
                                Repeater {
                                    model: screen.step >= 2 ? builder.domains.filter(domain => domain.selected > 0) : []
                                    Disclosure {
                                        id: summaryDomain
                                        required property var modelData
                                        showChevron: true
                                        title: (modelData.name || "Unassigned domain") + " · " + modelData.selected
                                        Repeater {
                                            model: summaryDomain.expanded ? summaryDomain.modelData.modules.filter(module => module.selected > 0) : []
                                            DistributionLine {
                                                required property var modelData
                                                Layout.leftMargin: Mui.spacing(2)
                                                caption: modelData.name || "Unassigned module"
                                                count: modelData.selected
                                            }
                                        }
                                    }
                                }
                            }
                            Rectangle {
                                id: mixBar
                                visible: screen.step === 3 && builder.summary.selected > 0
                                Layout.fillWidth: true
                                implicitHeight: 8
                                radius: AppShape.extraSmall
                                color: screen.subtle
                                readonly property real singleWidth: width * builder.summary.single / Math.max(1, builder.summary.selected)
                                Rectangle {
                                    width: mixBar.width * (builder.summary.single + builder.summary.multi) / Math.max(1, builder.summary.selected)
                                    height: parent.height
                                    radius: parent.radius
                                    color: Theme.dashboardCorrect
                                }
                                Rectangle {
                                    width: mixBar.singleWidth
                                    height: parent.height
                                    radius: parent.radius
                                    color: screen.accent
                                    Behavior on width { NumberAnimation { duration: screen.motion } }
                                }
                            }
                            SummaryLine { visible: screen.step === 3; caption: "Single-answer"; value: String(builder.summary.single) }
                            SummaryLine { visible: screen.step === 3; caption: "Multiple-answer"; value: String(builder.summary.multi) }
                            SummaryLine { visible: screen.step === 3 && screen.otherCount > 0; caption: "Other response types"; value: String(screen.otherCount) }
                        }
                    }
                }
            }

            Flickable {
                id: summaryDock
                visible: screen.wide
                Layout.preferredWidth: (Math.min(1474, wizard.width) - 14) * 0.28
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: summaryCard.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                clip: true
                layer.enabled: GraphicsInfo.api === GraphicsInfo.Software
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                Rectangle {
                    parent: summaryDock
                    anchors.fill: parent
                    visible: summaryDock.layer.enabled
                    z: -1
                    color: Theme.dashboardBackground
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            ExpressiveButton {
                text: "Back"
                visible: screen.step > 0
                symbol: 21
                onClicked: screen.switchStep(screen.step - 1)
            }
            Flow {
                Layout.fillWidth: true
                visible: screen.step === 3
                spacing: 5
                ExpressiveButton { text: "Preview"; symbol: 0; label: screen.width < 650 ? "" : text; enabled: !builder.pending && builder.picks.length > 0; onClicked: screen.requestedPreview() }
                ExpressiveButton {
                    text: "Shuffle Again"
                    label: screen.width < 650 ? "" : text
                    symbol: 6
                    enabled: builder.shuffle && builder.picks.length > 1
                    onClicked: {
                        builder.preserveLoadedOrder = false
                        builder.seed = Math.floor(Math.random() * 2147483647)
                    }
                }
                ExpressiveButton {
                    text: "Try Draft"
                    label: screen.width < 650 ? "" : text
                    symbol: 14
                    enabled: builder.ready && !screen.controller.active && !screen.controller.pendingAttempt
                    onClicked: screen.controller.playSet(builder.snapshot(), builder.untimed)
                }
            }
            Item { Layout.fillWidth: true; visible: screen.step < 3 }
            ExpressiveButton {
                text: screen.step < 3 ? "Continue" : builder.editingId ? "Save Set" : "Make Set"
                implicitWidth: Math.max(140, implicitContentWidth + leftPadding + rightPadding)
                filled: true
                symbol: screen.step < 3 ? 22 : 12
                implicitHeight: 50
                enabled: screen.step === 0 || (screen.step === 1 ? !builder.pending && builder.summary.rawEligible > 0 : builder.ready)
                onClicked: screen.step < 3 ? screen.switchStep(screen.step + 1) : builder.save()
            }
        }
    }
}
