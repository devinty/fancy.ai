import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Practice.js" as Practice
import "Import.js" as QuestionImport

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
    readonly property bool wide: width >= 1040
    readonly property var overview: core.setsDashboard(controller.history, controller.bank,
        controller.bank.filter(question => controller.isMastered(question)).map(question => question.uid),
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
            destination = builder.pool.length ? 2 : 1
        step = destination
        reached = Math.max(reached, destination)
        wizardScroll.contentY = 0
    }

    function startWizard() {
        wizardOpen = true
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
        property alias expanded: disclosureButton.checked
        default property alias fields: details.data
        Layout.fillWidth: true
        spacing: 5

        OutlinedPillButton {
            id: disclosureButton
            Layout.fillWidth: true
            implicitHeight: 38
            text: disclosure.title
            symbol: disclosure.symbol
            checkable: true
            rightPadding: 14
            contentItem: RowLayout {
                Copy { Layout.fillWidth: true; text: disclosure.title; font: disclosureButton.font }
                Copy { text: disclosureButton.checked ? "−" : "+"; color: screen.muted; font.pixelSize: 16 }
            }
            corners: Theme.dashboardInnerRadius
            Accessible.description: checked ? "Expanded" : "Collapsed"
        }

        Item {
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
        property int size: 43
        extent: size
    }

    component SectionHeader: RowLayout {
        id: heading
        required property string text
        required property int symbol
        property string link: ""
        signal opened
        Layout.fillWidth: true
        spacing: 8
        DockIcon { destination: heading.symbol; ink: screen.accent; width: 21; height: width }
        Heading { Layout.fillWidth: true; text: heading.text; elide: Text.ElideRight }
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

    component DropdownField: SurfaceSelect {
        id: dropdown
        expressive: true
        implicitHeight: 35
        leftPadding: 10
        rightPadding: 26
        topPadding: 3
        bottomPadding: 3
        font.family: Theme.dashboardFont
        font.pixelSize: 12
        contentItem: Copy {
            text: dropdown.displayText
            font: dropdown.font
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
        }
        indicator: Copy {
            text: "⌄"
            x: dropdown.width - width - 9
            anchors.verticalCenter: parent.verticalCenter
            color: screen.accent
        }
        background: Rectangle {
            radius: Theme.dashboardInnerRadius
            color: screen.fillField
            border.width: dropdown.visualFocus ? 2 : 0
            border.color: screen.accent
        }
    }

    component SetMenu: SurfaceMenu {}

    component SetMenuItem: SurfaceMenuItem { expressive: true }

    component FilterPicker: OutlinedPillButton {
        id: picker
        required property string caption
        required property string allLabel
        required property var options
        property bool multiple: false
        property var selected: []
        readonly property var choices: selected.filter(value => options.includes(value))
        readonly property string choice: choices[0] || ""
        signal userChanged
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        text: choices.length > 1 ? choices.length + " selected" : choice || allLabel
        Accessible.name: caption + ", " + text
        Accessible.description: choices.join(", ")
        symbol: 17
        rightPadding: 13
        contentItem: RowLayout {
            Copy { Layout.fillWidth: true; text: picker.text; elide: Text.ElideRight }
            Dim { text: "⌄" }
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
            onPicked: value => picker.toggle(value)
            onCleared: { picker.clearFilter(); picker.userChanged() }
        }
    }

    component FormRow: RowLayout {
        required property string label
        default property alias controls: fieldArea.data
        Layout.fillWidth: true
        spacing: 8
        Copy { visible: !!parent.label; text: parent.label; Layout.preferredWidth: 110; Layout.minimumWidth: 104 }
        RowLayout { id: fieldArea; Layout.fillWidth: true; spacing: 4 }
    }

    component ToggleRow: ExpressiveSwitch {
        font.pixelSize: Theme.typeSize.caption
        padding: 0
        trackWidth: 34
        trackHeight: 20
    }

    component Meter: Rectangle {
        required property real amount
        property color paintColor: screen.accent
        implicitHeight: 7
        radius: height / 2
        color: screen.subtle
        Rectangle {
            width: parent.width * Math.max(0, Math.min(100, parent.amount)) / 100
            height: parent.height
            radius: parent.radius
            color: parent.paintColor
            Behavior on width { NumberAnimation { duration: screen.motion } }
        }
    }

    component StatTile: Item {
        id: stat
        required property var entry
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 62
        RowLayout {
            anchors.fill: parent
            anchors.margins: 7
            spacing: 6
            DockIcon { destination: stat.entry.icon; ink: stat.entry.color || screen.accent; width: 31; height: width }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Copy { Layout.fillWidth: true; text: stat.entry.value; role: "metric"; font.pixelSize: 25; elide: Text.ElideRight }
                Dim { Layout.fillWidth: true; text: stat.entry.label; elide: Text.ElideRight }
            }
        }
    }

    component TemplateCard: OutlinedPillButton {
        id: template
        property bool selected: false
        filled: selected
        Accessible.selected: selected
        required property string summary
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 75
        corners: Theme.dashboardInnerRadius
        leftPadding: 8
        rightPadding: 8
        topPadding: 8
        bottomPadding: 8
        contentItem: ColumnLayout {
            spacing: 4
            DockIcon { destination: template.symbol; ink: template.selected ? Theme.dashboardOnAccent : screen.accent; width: 23; height: width }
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
                    iconExtent: screen.wide ? 72 : 53
                    title: "Sets"
                    titleSize: screen.wide ? Theme.typeSize.display : Theme.typeSize.headline
                    description: "Create, manage and practice question sets."
                }
                ExpressiveButton { text: "Create set"; filled: true; symbol: 11; implicitHeight: 56; onClicked: screen.newDraft() }
            }

            TonalCard {
                Layout.fillWidth: true
                implicitHeight: summaryGrid.implicitHeight + 14
                radius: 23
                GridLayout {
                    id: summaryGrid
                    anchors.fill: parent
                    anchors.margins: 7
                    columns: width < 490 ? 2 : width < 850 ? 3 : 6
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
                                    leftPadding: 36
                                    DockIcon { x: 11; anchors.verticalCenter: parent.verticalCenter; destination: 17; width: 18; height: width; ink: screen.muted }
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
                            visible: screen.catalogPage === 0
                            Layout.fillWidth: true
                            readonly property int columnCount: !screen.tileView ? 1 : width >= 1000 ? 3 : width >= 500 ? 2 : 1
                            Layout.preferredHeight: Math.min(2, Math.ceil(count / columnCount)) * cellHeight
                            clip: true
                            cellWidth: width / columnCount
                            cellHeight: screen.tileView ? 136 : 79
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
                                    IconTile { visible: setItem.width >= 235; symbol: 1; size: 35 }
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
                            columns: width < 620 ? 2 : 4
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
                                    IconTile { symbol: modelData.name.endsWith(".json") ? 48 : 0; size: 34 }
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
                                        background: Rectangle { radius: 10; color: screen.fillField }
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
                        columns: width < 620 ? 1 : 2
                        columnSpacing: 10
                        rowSpacing: 8
                        Item {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 0.63
                            implicitHeight: 165
                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 9
                                spacing: 6
                                SectionHeader { text: "Topic distribution"; symbol: 26 }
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
                                            Dim { Layout.alignment: Qt.AlignHCenter; text: "Questions"; font.pixelSize: 9 }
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
                                                Rectangle { width: 8; height: 8; radius: 2; color: Theme.dashboardChartSegments[index % Theme.dashboardChartSegments.length] }
                                                Dim { Layout.fillWidth: true; text: modelData.label; elide: Text.ElideRight; font.pixelSize: 9 }
                                                Dim { text: screen.percent(modelData.percent); font.pixelSize: 9 }
                                            }
                                        }
                                        Dim { visible: !screen.overview.topics.length; text: "No topics yet." }
                                    }
                                }
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 0.37
                            implicitHeight: 165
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
                                        Dim { text: modelData.label; font.pixelSize: 10 }
                                        Meter {
                                            Layout.fillWidth: true
                                            amount: modelData.percent
                                            paintColor: Theme.dashboardChartSegments[index % Theme.dashboardChartSegments.length]
                                        }
                                        Dim { text: screen.percent(modelData.percent); font.pixelSize: 10 }
                                    }
                                }
                            }
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: width < 620 ? 1 : 2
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
                                        IconTile { symbol: modelData.icon; size: 24; ink: modelData.icon === 28 ? Theme.dashboardCorrect : screen.accent }
                                        Dim { Layout.fillWidth: true; text: modelData.label; elide: Text.ElideRight; font.pixelSize: 10 }
                                        Dim { text: modelData.detail; font.pixelSize: 10 }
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
        property bool untimed: false
        readonly property string difficulty: difficultySelect.choice.toLowerCase()
        property var loadedFilters: ({})
        property bool preserveLoadedOrder: false

        function optionsWithSaved(values, saved) {
            return Array.from(new Set(values.concat(screen.filterSelections(saved)))).sort()
        }

        readonly property var source: {
            if (poolSelect.currentIndex === 3)
                return screen.controller.questionsForIds(sourceIds)
            const picked = poolSelect.currentIndex === 1 ? screen.controller.selectedForSet : null
            const missed = poolSelect.currentIndex === 2 ? new Set(screen.controller.lastMissed) : null
            return screen.controller.bank.filter(item => (!picked || picked[item.uid]) && (!missed || missed.has(item.uid)))
        }
        readonly property var examPool: source.filter(item => !examSelect.choice || item.exam === examSelect.choice)
        readonly property var sectionPool: examPool.filter(item => !sectionSelect.choices.length || sectionSelect.choices.includes(item.section))
        readonly property string keywords: keywordField.text.trim()
        readonly property var eligiblePool: sectionPool.filter(item => {
            const choice = typeSelect.currentIndex
            const match = choice === 0 || (item.choices.length && (choice === 1
                || (choice === 2 ? item.correct.length === 1 : item.correct.length > 1)))
            const tag = tagSelect.choice.toLowerCase()
            return Practice.eligible(item) && match && !excluded[item.uid]
                && (editingId || poolSelect.currentIndex === 3 || screen.controller.keepForPractice(item))
                && (!topicSelect.choices.length || topicSelect.choices.includes(item.topic))
                && (!difficulty || (item.difficulty || "").toLowerCase() === difficulty)
                && (!tag || (item.tags || []).some(value => value.toLowerCase() === tag))
        })
        // Keep eligibility and search data independent of what is being typed.
        readonly property var searchableQuestions: eligiblePool.map(item => ({
            uid: item.uid, prompt: item.prompt, scenario: item.scenario,
            section: item.section, topic: item.topic, tags: item.tags || []
        }))
        readonly property var pool: {
            if (!keywords)
                return eligiblePool
            const ids = new Set(screen.core.setKeywordMatches(searchableQuestions, keywords))
            return eligiblePool.filter(item => ids.has(item.uid))
        }
        readonly property var picks: {
            const selected = Practice.previewSet(pool, allQuestions.checked ? pool.length : countField.value,
                typeSelect.currentIndex === 1, shuffle && !preserveLoadedOrder ? seed : null)
            return Practice.orderQuestions(selected, Practice.questionOrderKeys[orderSelect.currentIndex])
        }
        readonly property bool shuffle: orderSelect.currentIndex <= 0 && shuffleChoice.checked
        readonly property string setName: nameField.text.trim() || keywords || "Practice set " + (screen.controller.savedSets.length + 1)
        readonly property bool validCount: allQuestions.checked || countField.value <= pool.length
        readonly property bool ready: validCount && picks.length > 0 && (untimed || screen.minutes > 0)
        readonly property string draftSignature: JSON.stringify([
            nameField.text, poolSelect.currentIndex, templateIndex, keywordField.text, examSelect.selected,
            sectionSelect.selected, topicSelect.selected, tagSelect.selected, difficulty, typeSelect.currentIndex,
            orderSelect.currentIndex, countField.value, allQuestions.checked, minutesField.text, untimed, shuffleChoice.checked,
            excluded, seed
        ])
        readonly property var summary: screen.core.setsDraftSummary(pool.length, picks)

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
            minutesField.text = "15"
            typeSelect.currentIndex = 0
            shuffleChoice.checked = true
            orderSelect.currentIndex = 0
            allQuestions.checked = false
            marking = screen.controller.defaultMarking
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
            marking = set.marking || screen.controller.defaultMarking
            untimed = !!set.untimed
            examSelect.restore(loadedFilters.exam)
            sectionSelect.restore(loadedFilters.sections ?? loadedFilters.section)
            topicSelect.restore(loadedFilters.topics ?? loadedFilters.topic)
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
                mixedChoice: typeSelect.currentIndex === 1, marking, untimed,
                filters: { source: poolSelect.currentIndex === 3 && loadedFilters.source ? loadedFilters.source : poolSelect.currentText,
                           exam: examSelect.choice, keywords: keywordField.text.trim(),
                           sections: sectionSelect.choices, topics: topicSelect.choices, difficulty,
                           tag: tagSelect.choice, type: typeSelect.currentIndex,
                           count: countField.value, all: allQuestions.checked, shuffle, template: templateIndex,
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
            filters.push({label: "Section", value: section, remove: () => sectionSelect.remove(section)})
        for (const topic of topicSelect.choices)
            filters.push({label: "Topic", value: topic, remove: () => topicSelect.remove(topic)})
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

    readonly property string countText: allQuestions.checked ? "All eligible questions" : countField.value + " questions"
    readonly property string timeText: builder.untimed ? "Unlimited" : screen.minutes > 0 ? screen.minutes + " min" : "Not set"
    readonly property string configText: countText + " · " + timeText + "\n" + orderSelect.currentText
        + " · Shuffle " + (builder.shuffle ? "on" : "off")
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

    component SummaryLine: RowLayout {
        required property string caption
        required property string value
        Layout.fillWidth: true
        spacing: 10
        Dim { text: parent.caption }
        Copy {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            horizontalAlignment: Text.AlignRight
            text: parent.value
            wrapMode: Text.Wrap
        }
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
        bottomRightRadius: 23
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
                DockIcon { destination: group.symbol; ink: screen.accent; Layout.preferredWidth: 23; Layout.preferredHeight: 23 }
                ExpressiveText { role: "label"; text: group.title }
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
                IconTile { symbol: 1; size: screen.wide ? 72 : 43 }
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
                        iconSize: 16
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
                        implicitHeight: 75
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
                                radius: 1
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
                                radius: height / 2
                                color: stepButton.current ? screen.accent
                                    : stepButton.completed ? Theme.dashboardAccentContainer : screen.fillField
                                Behavior on color { ColorAnimation { duration: screen.motion } }
                                Copy {
                                    anchors.centerIn: parent
                                    text: stepButton.completed ? "✓" : String(stepButton.index + 1)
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

        Flickable {
            id: wizardScroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: wizardBody.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            GridLayout {
                id: wizardBody
                width: Math.min(parent.width, 1474)
                x: (wizardScroll.width - width) / 2
                height: implicitHeight
                columns: screen.wide ? 2 : 1
                columnSpacing: 14
                rowSpacing: 10

                TonalCard {
                    id: pagePanel
                    Layout.row: screen.wide ? 0 : 1
                    Layout.column: 0
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignTop
                    Layout.preferredWidth: screen.wide ? wizardBody.width * 0.72 : wizardBody.width
                    implicitHeight: pages.implicitHeight + (screen.wide ? 42 : 24)

                    Connections {
                        target: screen
                        function onStepChanged() { pageMotion.restart() }
                    }
                    NumberAnimation on opacity {
                        id: pageMotion
                        from: screen.motion ? 0.76 : 1
                        to: 1
                        duration: screen.motion
                        easing.type: Easing.OutCubic
                    }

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
                                    placeholderText: "Search question text, topics, sections, and tags"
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
                                    label: "Sections"
                                    FilterPicker {
                                        id: sectionSelect
                                        caption: "Sections"
                                        allLabel: "All sections"
                                        multiple: true
                                        options: builder.optionsWithSaved(Practice.fieldValues(builder.examPool, "section"), builder.loadedFilters.sections ?? builder.loadedFilters.section)
                                    }
                                }
                                FormRow {
                                    label: "Topics"
                                    FilterPicker {
                                        id: topicSelect
                                        caption: "Topics"
                                        allLabel: "All topics"
                                        multiple: true
                                        options: builder.optionsWithSaved(Practice.fieldValues(builder.sectionPool, "topic"), builder.loadedFilters.topics ?? builder.loadedFilters.topic)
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
                                Copy { Layout.fillWidth: true; text: screen.formatNumber(builder.summary.eligible) + " eligible"; font.weight: Font.DemiBold }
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
                            WizardTitle { title: "Configuration"; detail: "Choose the set size, delivery order, and time limit." }
                            GridLayout {
                                Layout.fillWidth: true
                                columns: width >= 660 ? 2 : 1
                                columnSpacing: 10
                                rowSpacing: 10
                                WizardGroup {
                                    title: "Question count"
                                    symbol: 0
                                    Layout.preferredWidth: 1
                                    FormRow {
                                        label: ""
                                        SpinBox {
                                            id: countField
                                            from: 1
                                            to: 1000000
                                            value: 30
                                            editable: true
                                            enabled: !allQuestions.checked
                                            Accessible.name: "Question count"
                                            implicitWidth: 110
                                            implicitHeight: 36
                                            font.family: Theme.dashboardFont
                                            palette.button: screen.fillField
                                            palette.buttonText: screen.ink
                                            palette.text: screen.ink
                                            background: Rectangle { color: screen.fillField; radius: Theme.dashboardInnerRadius }
                                        }
                                        ToggleRow { id: allQuestions; text: "Use All" }
                                    }
                                    Dim {
                                        Layout.fillWidth: true
                                        visible: !builder.validCount
                                        text: "Choose at most " + screen.formatNumber(builder.pool.length) + " questions, or select Use All."
                                        wrapMode: Text.WordWrap
                                    }
                                }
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
                            Dim {
                                Layout.fillWidth: true
                                visible: builder.validCount && builder.pool.length > 0 && !builder.picks.length
                                text: "A mixed set needs at least two questions, with one of each answer type."
                                wrapMode: Text.WordWrap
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
                                text: !builder.pool.length ? "No eligible questions remain. Edit Filters to continue."
                                    : !builder.validCount ? "Fewer questions are eligible. Edit Configuration to lower the count or use all."
                                    : "Review your question selection and time limit in Configuration."
                                wrapMode: Text.WordWrap
                            }
                        }
                    }
                }

                TonalCard {
                    Layout.row: 0
                    Layout.column: screen.wide ? 1 : 0
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignTop
                    Layout.preferredWidth: screen.wide ? wizardBody.width * 0.28 : wizardBody.width
                    implicitHeight: summaryPanel.implicitHeight + 2 * (screen.wide ? 14 : Theme.spaceSmall)
                    ColumnLayout {
                        id: summaryPanel
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: screen.wide ? 14 : Theme.spaceSmall
                        spacing: 8
                        SectionHeader { visible: screen.wide; text: "Set Summary"; symbol: 0 }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Repeater {
                                model: [{label: "Selected", amount: builder.summary.selected}, {label: "Eligible", amount: builder.summary.eligible}]
                                Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 1
                                    implicitHeight: screen.wide ? 61 : Theme.buttonHeight
                                    color: modelData.label === "Selected" ? Theme.dashboardAccentContainer : screen.fillField
                                    radius: Theme.dashboardInnerRadius
                                    GridLayout {
                                        anchors.fill: parent
                                        anchors.margins: Theme.spaceSmall
                                        columns: screen.wide ? 1 : 2
                                        rowSpacing: 2
                                        columnSpacing: Theme.spaceSmall
                                        Heading { text: screen.formatNumber(modelData.amount); font.pixelSize: 23 }
                                        Dim { Layout.fillWidth: true; text: modelData.label; elide: Text.ElideRight }
                                    }
                                }
                            }
                        }
                        SummaryLine { visible: screen.wide && screen.step < 3; caption: "Set name"; value: builder.setName }
                        SummaryLine { visible: screen.wide && screen.step < 3; caption: "Question bank"; value: poolSelect.currentText }
                        SummaryLine { visible: screen.wide && screen.step === 0; caption: "Template"; value: screen.templates[builder.templateIndex].name }
                        SummaryLine { visible: screen.wide && screen.step === 1; caption: "Active filters"; value: String(screen.activeFilters.length) }
                        SummaryLine { visible: screen.wide && screen.step === 2; caption: "Requested"; value: screen.countText }
                        SummaryLine { visible: screen.wide && screen.step === 2; caption: "Time limit"; value: screen.timeText }
                        Rectangle {
                            id: mixBar
                            visible: screen.step === 3 && builder.summary.selected > 0
                            Layout.fillWidth: true
                            implicitHeight: 8
                            radius: 4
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
                ExpressiveButton { text: "Preview"; symbol: 0; label: screen.width < 650 ? "" : text; enabled: builder.picks.length > 0; onClicked: screen.requestedPreview() }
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
                enabled: screen.step === 0 || (screen.step === 1 ? builder.pool.length > 0 : builder.ready)
                onClicked: screen.step < 3 ? screen.switchStep(screen.step + 1) : builder.save()
            }
        }
    }
}
