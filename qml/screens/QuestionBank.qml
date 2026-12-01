import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Practice.js" as Practice
import "Import.js" as Import

Item {
    id: screen
    required property var controller
    required property var core
    required property bool dark
    required property bool reducedMotion
    required property bool preview
    required property bool aiAvailable
    required property var selectedFillFields
    signal configureFill
    signal fillEntireBank

    signal navigate(int mode)
    signal edit(var question)
    signal notes(var question)
    signal key(var question)
    signal duplicate(var question)
    signal buildPicked
    signal batchMetadata
    signal requestMetadata(var question)
    signal useLiveBank
    signal showPreview

    readonly property color ink: Theme.dashboardInk
    readonly property color muted: Theme.dashboardMuted
    readonly property color edge: Theme.dashboardContainerHighest
    readonly property color panel: Theme.dashboardContainer
    readonly property color field: Theme.dashboardContainerLow
    readonly property color violet: Theme.dashboardAccent
    readonly property color success: Theme.dashboardCorrect
    readonly property int motion: reducedMotion ? 0 : Theme.duration
    readonly property bool wide: width >= 1140
    readonly property bool narrow: width < 900
    readonly property var sample: core.bankSample()
    readonly property var questions: preview ? sample.rows : controller.bank
    readonly property var mastered: preview ? [] : questions.filter(question => controller.isMastered(question)).map(question => question.uid)
    readonly property var stats: preview ? sample.stats : [
        questions.length, controller.keyedCount, controller.bankScore.correct, controller.bankScore.percent,
        core.setsDashboard(controller.history, [], [], [], false).streak
    ]
    function statText(index) {
        if (index === 2 && !preview)
            return number(stats[index]) + " / " + number(controller.bankScore.answered)
        if (index === 3)
            return stats[index] === null ? "—" : number(stats[index]) + "%"
        return number(stats[index])
    }

    property int pageIndex: 0
    property string selectedId: ""
    property int scope: 0
    property bool setScope: false
    property bool listOpen: !narrow
    property int explanationTab: 0
    property bool explanationOpen: false
    property bool practicing: false
    property bool checkedAnswer: false
    property var selectedOptions: []
    readonly property var types: ["", "single", "multi", "fill", "numerical", "descriptive"]
    readonly property var sourceSet: controller.savedSets[setPicker.currentIndex]
    readonly property var filters: ({
        query: search.text, key: keyFilter.currentIndex, section: sectionFilter.value, topic: topicFilter.value,
        difficulty: difficultyFilter.value, type: types[typeFilter.currentIndex] || "", exam: examFilter.value,
        tag: tagFilter.value, scope, limitSource: setScope, sourceIds: sourceSet?.ids || []
    })
    readonly property var filtered: core.bankFilter(questions, preview ? {} : controller.annotations, mastered, filters)
    readonly property var matches: Practice.orderQuestions(filtered.matches, Practice.questionOrderKeys[orderSelect.currentIndex])
    readonly property int pageCount: Math.max(1, Math.ceil(matches.length / 50))
    readonly property var pageRows: matches.slice(pageIndex * 50, pageIndex * 50 + 50)
    readonly property var entry: pageRows.find(question => question.uid === selectedId) || pageRows[0] || null
    readonly property var choices: entry?.choices || []
    readonly property var answerKey: entry?.correct || []
    readonly property bool revealAnswers: !practicing || checkedAnswer
    readonly property var shares: preview && entry?.uid === sample.rows[0].uid ? sample.shares
        : entry ? core.optionShares(controller.history, entry.uid, choices, controller.masteryRevision(entry) === 0) : []
    readonly property bool metadataBusy: !!entry && controller.bankMetadataRequest?.item.uid === entry.uid
    readonly property bool canRequestMetadata: !preview && !!entry && aiAvailable && Import.missingFields(entry).some(field => selectedFillFields.includes(field))
    readonly property bool canPick: !preview && !!entry && Practice.eligible(entry)
    readonly property bool canPractice: !!entry && (preview
        ? choices.length > 0 && answerKey.length > 0
        : canPick && controller.keepForPractice(entry)
            && (choices.length > 0 || !controller.active && !controller.pendingAttempt))

    onVisibleChanged: {
        if (!visible) {
            advanced.close()
            detailsDrawer.close()
            actions.close()
        }
    }
    onPageCountChanged: pageIndex = Math.min(pageIndex, pageCount - 1)
    onEntryChanged: {
        if (entry?.uid === selectionUid)
            return
        selectionUid = entry?.uid || ""
        practicing = false
        checkedAnswer = false
        selectedOptions = []
        explanationTab = 0
        explanationOpen = false
        if (detailScroll.contentItem)
            detailScroll.contentItem.contentY = 0
    }
    property string selectionUid: ""

    function focusSearch() {
        if (narrow)
            listOpen = true
        search.forceActiveFocus()
    }

    function filterChanged() {
        pageIndex = 0
        selectedId = ""
        list.positionViewAtBeginning()
    }

    function clearFilters(resetOrder = true) {
        if (resetOrder)
            orderSelect.currentIndex = 0
        keyFilter.currentIndex = sectionFilter.currentIndex = topicFilter.currentIndex = 0
        difficultyFilter.currentIndex = typeFilter.currentIndex = examFilter.currentIndex = tagFilter.currentIndex = 0
        scope = 0
        filterChanged()
    }

    function reveal(question) {
        if (preview)
            useLiveBank()
        search.text = ""
        clearFilters(false)
        setScope = false
        const index = matches.findIndex(item => item.uid === question.uid)
        if (index >= 0) {
            pageIndex = Math.floor(index / 50)
            selectedId = question.uid
            list.positionViewAtIndex(index % 50, ListView.Contain)
        }
    }

    function moveSelection(offset) {
        const current = pageRows.findIndex(question => question.uid === entry?.uid)
        const target = pageIndex * 50 + current + offset
        if (target < 0 || target >= matches.length)
            return
        pageIndex = Math.floor(target / 50)
        selectedId = matches[target].uid
        list.positionViewAtIndex(target % 50, ListView.Contain)
    }

    function turnPage(offset) {
        pageIndex += offset
        selectedId = ""
        list.positionViewAtBeginning()
    }

    function number(value) {
        return Number(value).toLocaleString(Qt.locale("en_US"), "f", 0)
    }

    function letter(index) {
        return index < 26 ? String.fromCharCode(65 + index) : String(index + 1)
    }

    function questionType() {
        if (!entry)
            return "—"
        if (choices.length)
            return answerKey.length > 1 ? "Multiple select" : "Single choice"
        return entry.type === "descriptive" ? "Descriptive" : entry.type === "numerical" ? "Numerical"
            : entry.type === "fill" ? "Fill in the blank" : "—"
    }

    function pickOption(index) {
        if (checkedAnswer)
            return
        if (answerKey.length > 1)
            selectedOptions = selectedOptions.includes(index) ? selectedOptions.filter(option => option !== index) : selectedOptions.concat(index)
        else
            selectedOptions = [index]
    }

    function startPractice() {
        if (!canPractice)
            return
        if (choices.length && answerKey.length) {
            practicing = true
            checkedAnswer = false
            selectedOptions = []
            explanationTab = 0
            explanationOpen = false
        } else if (canPick && !controller.active && !controller.pendingAttempt) {
            controller.begin([entry], "Question practice", 15, true)
        }
    }

    component Copy: ExpressiveText {}
    component Muted: ExpressiveText { role: "caption" }
    component Heading: ExpressiveText { role: "title" }
    component Pill: PixelPill {
        dark: screen.dark
        expressive: true
        motion: screen.motion
        font.pixelSize: 12
        implicitHeight: 29
    }
    component Card: ExpressiveSurface {}
    component Header: RowLayout {
        required property string title
        required property int icon
        Layout.fillWidth: true
        spacing: 8
        DockIcon { destination: parent.icon; ink: screen.violet; width: 22; height: width }
        Heading { Layout.fillWidth: true; text: parent.title }
    }
    component Field: ExpressiveField {
        Layout.fillWidth: true
        implicitHeight: Theme.buttonHeight
        fill: screen.field
    }
    component Filter: SurfaceSelect {
        id: control
        expressive: true
        required property string title
        readonly property string value: currentIndex > 0 ? currentText : ""
        Layout.fillWidth: true
        implicitHeight: 38
        font.family: Theme.dashboardFont
        font.pixelSize: 12
        Accessible.name: title
        leftPadding: 11
        rightPadding: 28
        background: Rectangle { color: screen.field; radius: 14; border.width: control.visualFocus ? 2 : 0; border.color: screen.violet }
        contentItem: Copy { text: control.displayText; elide: Text.ElideRight; verticalAlignment: Text.AlignVCenter }
        indicator: Muted { x: control.width - 23; anchors.verticalCenter: parent.verticalCenter; text: "⌄" }
        onActivated: screen.filterChanged()
    }
    component Badge: Rectangle {
        id: badge
        required property string label
        property color hue: screen.violet
        implicitWidth: badgeText.implicitWidth + 14
        implicitHeight: 24
        radius: 12
        color: screen.field
        Copy { id: badgeText; anchors.centerIn: parent; text: badge.label; color: badge.hue; font.pixelSize: 11 }
    }

    component BankMenuItem: SurfaceMenuItem { expressive: true }

    readonly property int currentMatch: entry ? pageIndex * 50 + pageRows.findIndex(question => question.uid === entry.uid) : -1
    readonly property int filterCount: [orderSelect.currentIndex, keyFilter.currentIndex, sectionFilter.currentIndex,
        topicFilter.currentIndex, difficultyFilter.currentIndex, typeFilter.currentIndex, examFilter.currentIndex,
        tagFilter.currentIndex, scope].filter(index => index > 0).length

    Flickable {
        id: viewport
        anchors.fill: parent
        anchors.topMargin: screen.wide ? 29 : 10
        anchors.bottomMargin: 12
        contentWidth: width
        contentHeight: workspace.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        ColumnLayout {
            id: workspace
            width: Math.min(1480, viewport.width - (screen.wide ? viewport.width * 0.118 : 25))
            height: Math.max(viewport.height, implicitHeight)
            x: (viewport.width - width) / 2
            spacing: screen.wide ? 22 : 13

            GridLayout {
                Layout.fillWidth: true
                columns: screen.wide ? 2 : 1
                columnSpacing: 14
                rowSpacing: 10
                ExpressiveHeading {
                    Layout.preferredWidth: screen.wide ? workspace.width * 0.33 : 1
                    symbol: 31
                    iconExtent: screen.wide ? 76 : 54
                    title: "Question Bank"
                    titleSize: screen.wide ? 34 : 27
                    description: "Browse, search, and practice questions from your bank."
                }
                GridLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: screen.wide ? workspace.width * 0.67 : 1
                    columns: width < 670 ? 3 : 5
                    columnSpacing: 9
                    rowSpacing: 6
                    Repeater {
                        model: [
                            {label: "Questions", icon: 1, tint: screen.violet},
                            {label: "With answers", icon: 35, tint: screen.success},
                            {label: screen.preview ? "Correct" : "Correct / answered", icon: 26, tint: screen.violet},
                            {label: "Accuracy", icon: 3, tint: Theme.dashboardSkipped},
                            {label: "Day streak", icon: 45, tint: Theme.dashboardPending}
                        ]
                        delegate: ExpressiveStat {
                            required property int index
                            required property var modelData
                            value: screen.statText(index)
                            caption: modelData.label
                            symbol: modelData.icon
                            iconColor: modelData.tint
                            implicitHeight: screen.wide ? 69 : 50
                            inset: screen.wide ? 9 : 5
                            iconExtent: screen.wide ? 39 : 29
                            valueSize: screen.wide ? 22 : 16
                            radius: 21
                            bottomRightRadius: 14
                        }
                    }
                }
            }

            GridLayout {
                id: studyLayout
                Layout.fillWidth: true
                Layout.fillHeight: true
                columns: screen.narrow ? 1 : 2
                columnSpacing: 14
                rowSpacing: 12

                Card {
                    id: browser
                    Layout.fillWidth: true
                    Layout.fillHeight: !screen.narrow
                    Layout.preferredWidth: screen.narrow ? 1 : Math.max(250, workspace.width * 0.26)
                    Layout.minimumWidth: screen.narrow ? 0 : 250
                    Layout.preferredHeight: screen.narrow ? browserControls.implicitHeight + 28 + (screen.listOpen ? 245 : 0) : 1
                    Layout.minimumHeight: screen.narrow ? Layout.preferredHeight : 460
                    radius: 28
                    ColumnLayout {
                        id: browserControls
                        // The list fills the flexible space and keeps the pagination fixed.
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 10
                        ExpressiveSegments {
                            Layout.fillWidth: true
                            options: [{label: "Questions", icon: 47}, {label: "Sets", icon: 1, enabled: !screen.preview}]
                            currentIndex: screen.setScope ? 1 : 0
                            onActivated: index => { screen.setScope = index === 1; screen.filterChanged() }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 7
                            Field {
                                id: search
                                placeholderText: "Search questions…"
                                leftPadding: 37
                                Accessible.name: "Search questions"
                                DockIcon {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 17; height: width
                                    destination: 17
                                    ink: screen.muted
                                }
                                onTextChanged: screen.filterChanged()
                                onTextEdited: if (screen.narrow && text.length) screen.listOpen = true
                            }
                            ExpressiveButton {
                                id: moreFilters
                                text: "More filters"
                                label: screen.filterCount ? String(screen.filterCount) : ""
                                symbol: 46
                                filled: screen.filterCount > 0
                                onClicked: advanced.open()
                            }
                        }
                        Filter {
                            id: setPicker
                            visible: screen.setScope
                            title: "Saved set"
                            model: controller.savedSets.map(set => set.name)
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Heading { Layout.fillWidth: true; text: "Questions"; font.pixelSize: 17 }
                            Muted { text: screen.number(screen.matches.length) }
                            ExpressiveButton {
                                visible: screen.narrow
                                text: screen.listOpen ? "Hide list" : "Show list"
                                symbol: screen.listOpen ? 19 : 18
                                quiet: true
                                implicitHeight: 35
                                onClicked: screen.listOpen = !screen.listOpen
                            }
                        }
                        ExpressiveEmpty {
                            Layout.fillWidth: true
                            visible: (!screen.narrow || screen.listOpen) && !screen.pageRows.length
                            text: "No matching questions."
                            wrapMode: Text.WordWrap
                        }
                        ListView {
                            id: list
                            visible: !screen.narrow || screen.listOpen
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.minimumHeight: 35
                            clip: true
                            spacing: 3
                            model: screen.pageRows
                            Accessible.name: "Question list"
                            Keys.onUpPressed: screen.moveSelection(-1)
                            Keys.onDownPressed: screen.moveSelection(1)
                            ScrollBar.vertical: ScrollBar {}
                            delegate: Rectangle {
                                id: row
                                required property var modelData
                                width: ListView.view.width - 3
                                height: 57
                                clip: true
                                radius: 15
                                readonly property bool selected: modelData.uid === screen.entry?.uid
                                color: selected ? Theme.dashboardAccentContainer : hovered.hovered ? screen.field : "transparent"
                                Behavior on color { ColorAnimation { duration: screen.motion } }
                                HoverHandler { id: hovered }
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 11
                                    anchors.rightMargin: 5
                                    spacing: 5
                                    ItemDelegate {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        leftPadding: 0; rightPadding: 0
                                        text: row.modelData.prompt
                                        Accessible.name: text
                                        Accessible.selected: row.selected
                                        onClicked: {
                                            screen.selectedId = row.modelData.uid
                                            if (screen.narrow)
                                                screen.listOpen = false
                                            else
                                                list.forceActiveFocus()
                                        }
                                        background: Item {}
                                        topPadding: 5
                                        bottomPadding: 5
                                        contentItem: ColumnLayout {
                                            spacing: 2
                                            Copy {
                                                Layout.fillWidth: true
                                                text: String(row.modelData.prompt || "").replace(/\s+/g, " ").trim()
                                                maximumLineCount: 1
                                                wrapMode: Text.NoWrap
                                                elide: Text.ElideRight
                                                font.pixelSize: 14
                                            }
                                            Muted {
                                                Layout.fillWidth: true
                                                text: String(row.modelData.topic || row.modelData.section || "Uncategorized").replace(/\s+/g, " ").trim()
                                                maximumLineCount: 1
                                                wrapMode: Text.NoWrap
                                                elide: Text.ElideRight
                                                font.pixelSize: 12
                                            }
                                        }
                                    }
                                    Pill {
                                        text: controller.annotations[row.modelData.uid]?.bookmarked ? "Remove bookmark" : "Bookmark question"
                                        label: ""; symbol: 44; bare: true
                                        implicitWidth: 28
                                        filled: !!controller.annotations[row.modelData.uid]?.bookmarked
                                        enabled: !screen.preview
                                        onClicked: controller.toggleBankAnnotation(row.modelData.uid, "bookmarked")
                                    }
                                }
                            }
                        }
                        RowLayout {
                            visible: !screen.narrow || screen.listOpen
                            Layout.fillWidth: true
                            ExpressiveButton { text: "Previous page"; label: ""; symbol: 21; enabled: screen.pageIndex > 0; onClicked: screen.turnPage(-1) }
                            Muted {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: "Page " + (screen.pageIndex + 1) + " / "
                                    + (screen.preview && screen.matches.length === screen.questions.length ? screen.sample.pages : screen.pageCount)
                            }
                            ExpressiveButton { text: "Next page"; label: ""; symbol: 22; enabled: screen.pageIndex + 1 < screen.pageCount; onClicked: screen.turnPage(1) }
                        }
                    }
                }

                Card {
                    id: reader
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: screen.narrow ? 1 : workspace.width * 0.74
                    Layout.minimumHeight: screen.narrow ? 500 : 460
                    radius: 30
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: screen.wide ? 18 : 12
                        spacing: 11
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 7
                            DockIcon { destination: 1; ink: screen.violet }
                            Muted {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: [screen.entry?.exam, screen.entry?.section, screen.entry?.topic].filter(Boolean).join("  ›  ")
                            }
                            Badge {
                                visible: !!screen.entry && reader.width > 510
                                label: "#" + (screen.entry?.sourceId || screen.entry?.uid?.slice(0, 6) || "")
                            }
                            ExpressiveButton {
                                text: controller.annotations[screen.entry?.uid]?.bookmarked ? "Remove bookmark" : "Bookmark question"
                                symbol: 44
                                label: ""
                                quiet: true
                                filled: !!controller.annotations[screen.entry?.uid]?.bookmarked
                                enabled: !!screen.entry && !screen.preview
                                onClicked: controller.toggleBankAnnotation(screen.entry.uid, "bookmarked")
                            }
                            ExpressiveButton {
                                text: "Question details"
                                symbol: 52
                                label: ""
                                quiet: true
                                enabled: !!screen.entry
                                onClicked: detailsDrawer.open()
                            }
                            ExpressiveButton {
                                id: questionActions
                                text: "Question actions"
                                symbol: 29
                                label: ""
                                onClicked: actions.open()
                            }
                        }
                        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: screen.edge; opacity: 0.5 }

                        ScrollView {
                            id: detailScroll
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            contentWidth: availableWidth
                            clip: true
                            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                            ColumnLayout {
                                width: detailScroll.availableWidth - 4
                                spacing: 11

                                RowLayout {
                                    Layout.fillWidth: true
                                    Layout.bottomMargin: 4
                                    visible: !!screen.entry
                                    spacing: 13
                                    ExpressiveSurface {
                                        Layout.alignment: Qt.AlignTop
                                        role: "accent"
                                        followOpacity: false
                                        implicitWidth: reader.width > 580 ? 55 : 36
                                        implicitHeight: implicitWidth
                                        radius: width * 0.36
                                        topLeftRadius: width * 0.48
                                        bottomRightRadius: width * 0.46
                                        Heading { anchors.centerIn: parent; text: "?"; color: screen.violet }
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        Layout.alignment: Qt.AlignTop
                                        spacing: 6
                                        Copy {
                                            Layout.fillWidth: true
                                            visible: !!text
                                            text: screen.entry?.scenario || ""
                                            wrapMode: Text.Wrap
                                            lineHeight: 1.22
                                            color: screen.muted
                                        }
                                        Heading {
                                            Layout.fillWidth: true
                                            text: screen.entry?.prompt || ""
                                            font.pixelSize: reader.width > 650 ? 22 : 19
                                            lineHeight: 1.24
                                            wrapMode: Text.Wrap
                                        }
                                    }
                                }
                                Copy { visible: !screen.entry; text: "No matching questions"; Layout.fillWidth: true }
                                Repeater {
                                    model: screen.choices
                                    ItemDelegate {
                                        id: option
                                        required property int index
                                        required property string modelData
                                        readonly property bool selected: screen.selectedOptions.includes(index)
                                        readonly property bool correct: screen.revealAnswers && screen.answerKey.includes(index)
                                        readonly property bool incorrect: screen.revealAnswers && selected && !correct && screen.answerKey.length > 0
                                        readonly property color stateInk: correct ? screen.success
                                            : incorrect ? Theme.dashboardIncorrect : selected ? screen.violet : screen.muted
                                        Layout.fillWidth: true
                                        implicitHeight: Math.max(48, implicitContentHeight + 18)
                                        leftPadding: 15; rightPadding: 15; topPadding: 9; bottomPadding: 9
                                        hoverEnabled: true
                                        text: screen.letter(index) + ". " + modelData
                                        Accessible.name: text
                                        Accessible.description: correct ? "Correct answer" : incorrect ? "Incorrect selection" : ""
                                        Accessible.role: screen.answerKey.length > 1 ? Accessible.CheckBox : Accessible.RadioButton
                                        Accessible.checkable: true
                                        Accessible.checked: selected || correct
                                        onClicked: screen.pickOption(index)
                                        background: Rectangle {
                                            radius: option.down ? 14 : 23
                                            color: option.correct || option.incorrect
                                                ? Theme.mix(screen.field, option.stateInk, option.hovered ? 0.24 : 0.15)
                                                : option.selected ? Theme.dashboardAccentContainer
                                                : option.hovered ? Theme.dashboardContainerHigh : screen.field
                                            border.width: option.visualFocus ? 2 : 0
                                            border.color: option.stateInk
                                            Behavior on color { ColorAnimation { duration: screen.motion } }
                                            Behavior on radius { NumberAnimation { duration: screen.motion } }
                                        }
                                        contentItem: RowLayout {
                                            spacing: 11
                                            Rectangle {
                                                implicitWidth: 20; implicitHeight: 20
                                                radius: screen.answerKey.length > 1 ? 5 : 10
                                                color: "transparent"
                                                border.width: 2
                                                border.color: option.stateInk
                                                Rectangle {
                                                    anchors.centerIn: parent
                                                    visible: option.selected || option.correct
                                                    width: 8; height: 8
                                                    radius: screen.answerKey.length > 1 ? 2 : 4
                                                    color: option.stateInk
                                                }
                                            }
                                            Copy { text: screen.letter(option.index) + "."; color: option.stateInk; font.weight: Font.DemiBold }
                                            Copy { Layout.fillWidth: true; text: option.modelData; wrapMode: Text.Wrap; font.pixelSize: 17 }
                                            Copy {
                                                visible: option.correct || option.incorrect
                                                text: option.correct ? "✓" : "×"
                                                color: option.stateInk
                                                font.pixelSize: 20
                                            }
                                        }
                                    }
                                }
                                Flow {
                                    Layout.fillWidth: true
                                    visible: screen.practicing
                                    spacing: 7
                                    ExpressiveButton {
                                        text: "Check answer"; symbol: 16; filled: true
                                        enabled: screen.selectedOptions.length > 0 && !screen.checkedAnswer
                                        onClicked: {
                                            screen.checkedAnswer = true
                                            screen.explanationOpen = true
                                            if (!screen.preview)
                                                controller.recordBankPractice(screen.entry, screen.selectedOptions)
                                        }
                                    }
                                    ExpressiveButton {
                                        text: "Return to review"; symbol: 0
                                        onClicked: { screen.practicing = false; screen.checkedAnswer = false; screen.selectedOptions = [] }
                                    }
                                    Copy {
                                        visible: screen.checkedAnswer
                                        readonly property bool correct: screen.entry && Practice.matches(screen.selectedOptions, screen.entry)
                                        text: correct ? "✓ Correct" : "× Incorrect"
                                        color: correct ? screen.success : Theme.dashboardIncorrect
                                    }
                                }

                                ExpressiveButton {
                                    Layout.fillWidth: true
                                    visible: !!screen.entry && screen.revealAnswers
                                    text: "Explanation"
                                    symbol: 31
                                    Accessible.description: screen.explanationOpen ? "Expanded" : "Collapsed"
                                    contentItem: RowLayout {
                                        spacing: 9
                                        DockIcon { destination: 31; ink: screen.violet; Layout.preferredWidth: 22; Layout.preferredHeight: 22 }
                                        ExpressiveText { Layout.fillWidth: true; role: "label"; text: "Explanation" }
                                        Copy { text: screen.explanationOpen ? "−" : "+"; color: screen.muted }
                                    }
                                    onClicked: screen.explanationOpen = !screen.explanationOpen
                                }

                                Item {
                                    Layout.fillWidth: true
                                    implicitHeight: screen.explanationOpen && screen.revealAnswers && screen.entry ? explanation.implicitHeight + 10 : 0
                                    visible: implicitHeight > 0
                                    clip: true
                                    Behavior on implicitHeight { NumberAnimation { duration: screen.motion; easing.type: Easing.OutCubic } }
                                    ColumnLayout {
                                        id: explanation
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.margins: 5
                                        spacing: 8
                                        ExpressiveSegments {
                                            Layout.fillWidth: true
                                            options: [{label: "Explanation", icon: 31}, {label: "Key Takeaways", icon: 8}, {label: "References", icon: 54}]
                                            showIcons: reader.width >= 530
                                            currentIndex: screen.explanationTab
                                            onActivated: index => screen.explanationTab = index
                                        }
                                        Copy {
                                            Layout.fillWidth: true
                                            visible: screen.explanationTab === 0 && screen.answerKey.length > 0
                                            text: "✓ Correct answer · " + (screen.choices.length ? screen.answerKey.map(index =>
                                                "Option " + screen.letter(index) + ". " + screen.choices[index]).join(" · ") : screen.answerKey.join(" · "))
                                            color: screen.success
                                            wrapMode: Text.Wrap
                                        }
                                        Copy {
                                            Layout.fillWidth: true
                                            wrapMode: Text.Wrap
                                            lineHeight: 1.22
                                            text: {
                                                const item = screen.entry
                                                if (!item) return ""
                                                if (screen.explanationTab === 1)
                                                    return item.takeaways || "No key takeaways available."
                                                if (screen.explanationTab === 2)
                                                    return item.references?.length ? item.references.join("\n") : "No references available."
                                                return item.explanation || item.rubric || (screen.answerKey.length ? "No explanation available." : "No answer key available.")
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        GridLayout {
                            Layout.fillWidth: true
                            columns: width < 720 ? 1 : 2
                            columnSpacing: 10
                            rowSpacing: 6
                            RowLayout {
                                Layout.alignment: Qt.AlignLeft
                                ExpressiveButton {
                                    text: "Previous question"; label: ""; symbol: 21
                                    enabled: screen.currentMatch > 0
                                    onClicked: screen.moveSelection(-1)
                                }
                                Copy { text: (screen.currentMatch + 1) + " / " + screen.number(screen.matches.length) }
                                ExpressiveButton {
                                    text: "Next question"; label: ""; symbol: 22
                                    enabled: screen.currentMatch >= 0 && screen.currentMatch + 1 < screen.matches.length
                                    onClicked: screen.moveSelection(1)
                                }
                            }
                            Flow {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignRight
                                layoutDirection: Qt.RightToLeft
                                spacing: 5
                                ExpressiveButton {
                                    filled: !!controller.annotations[screen.entry?.uid]?.favorite
                                    text: filled ? "Favorited" : "Favorite"; symbol: 51
                                    enabled: !!screen.entry && !screen.preview
                                    onClicked: controller.toggleBankAnnotation(screen.entry.uid, "favorite")
                                }
                                ExpressiveButton { text: "Notes"; symbol: 0; enabled: !!screen.entry && !screen.preview; onClicked: screen.notes(screen.entry) }
                                ExpressiveButton { text: "Edit question"; label: "Edit"; symbol: 13; enabled: !!screen.entry && !screen.preview; onClicked: screen.edit(screen.entry) }
                                ExpressiveButton {
                                    text: "Add answer key"; symbol: 11
                                    visible: !screen.preview && screen.choices.length > 0 && !screen.answerKey.length
                                    onClicked: screen.key(screen.entry)
                                }
                                ExpressiveButton {
                                    visible: !screen.preview && !!controller.annotations[screen.entry?.uid]?.suspectedDuplicate
                                    text: "Remove duplicate mark"; symbol: 49
                                    onClicked: controller.toggleBankAnnotation(screen.entry.uid, "suspectedDuplicate")
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    ExpressivePopover {
        id: detailsDrawer
        parent: Overlay.overlay
        width: Math.min(420, screen.width - 24)
        height: Math.max(0, Math.min(screen.height - 20, parent.height - y - Theme.overlayGap))
        x: parent.width - width - 10
        y: Math.max(66, screen.mapToItem(parent, 0, 0).y + 10)
        modal: false
        dim: false
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        padding: 14
        contentItem: ColumnLayout {
            spacing: 10
            RowLayout {
                Layout.fillWidth: true
                Heading { text: "Question details"; Layout.fillWidth: true }
                ExpressiveButton { text: "Close details"; label: "×"; onClicked: detailsDrawer.close() }
            }
            ScrollView {
                id: drawerScroll
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: availableWidth
                clip: true
                ColumnLayout {
                    width: drawerScroll.availableWidth
                    spacing: 9
                    ExpressiveSurface {
                        Layout.fillWidth: true
                        role: "nested"
                        followOpacity: false
                        radius: Theme.dashboardInnerRadius
                        Layout.alignment: Qt.AlignTop
                        implicitHeight: info.implicitHeight + 24
                        ColumnLayout {
                            id: info
                            x: 12; y: 12
                            width: parent.width - 24
                            spacing: 8
                            Header { title: "Question info"; icon: 52 }
                            Repeater {
                                model: [
                                    ["Exam", screen.entry?.exam || "—"], ["Section", screen.entry?.section || "—"], ["Topic", screen.entry?.topic || "—"],
                                    ["Difficulty", screen.entry?.difficulty || "—"], ["Type", screen.questionType()]
                                ]
                                RowLayout {
                                    id: infoRow
                                    required property var modelData
                                    required property int index
                                    Layout.fillWidth: true
                                    Muted { text: infoRow.modelData[0] }
                                    Copy {
                                        Layout.fillWidth: true
                                        visible: infoRow.index !== 3
                                        horizontalAlignment: Text.AlignRight
                                        text: infoRow.modelData[1]; elide: Text.ElideRight; font.pixelSize: 12
                                    }
                                    Item { Layout.fillWidth: true; visible: infoRow.index === 3 }
                                    Badge { visible: infoRow.index === 3; label: infoRow.modelData[1]; implicitHeight: 22 }
                                }
                            }
                        }
                    }

                    ExpressiveSurface {
                        Layout.fillWidth: true
                        role: "nested"
                        followOpacity: false
                        radius: Theme.dashboardInnerRadius
                        Layout.alignment: Qt.AlignTop
                        implicitHeight: Math.min(338, analysisHeight)
                        readonly property int analysisHeight: 83 + Math.max(1, screen.choices.length) * 38
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 6
                            Header { title: "Option analysis"; icon: 3 }
                            Muted {
                                visible: !screen.choices.length || (screen.shares[0] ?? -1) < 0
                                Layout.fillWidth: true
                                text: screen.choices.length ? "No recorded selections" : "No choice options"
                                wrapMode: Text.Wrap
                            }
                            ListView {
                                id: analysisList
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                spacing: 5
                                model: screen.choices
                                ScrollBar.vertical: ScrollBar {}
                                delegate: RowLayout {
                                    id: line
                                    required property int index
                                    required property string modelData
                                    readonly property int share: screen.shares[index] ?? -1
                                    readonly property bool strong: screen.revealAnswers && share > 0 && share === Math.max(...screen.shares) && screen.answerKey.includes(index)
                                    width: analysisList.width - 6
                                    height: 33
                                    spacing: 6
                                    Badge { label: screen.letter(line.index); hue: line.strong ? screen.success : screen.violet; implicitHeight: 23 }
                                    Copy { Layout.fillWidth: true; text: line.modelData; elide: Text.ElideRight; font.pixelSize: 11 }
                                    Rectangle {
                                        Layout.preferredWidth: screen.wide ? 65 : 44
                                        implicitHeight: 8
                                        radius: 4
                                        color: screen.field
                                        Rectangle {
                                            width: parent.width * Math.max(0, line.share) / 100
                                            height: parent.height
                                            radius: 4
                                            color: line.strong ? screen.success : screen.violet
                                            Behavior on width { NumberAnimation { duration: screen.motion } }
                                        }
                                    }
                                    Copy { Layout.preferredWidth: 36; horizontalAlignment: Text.AlignRight; text: line.share < 0 ? "—" : line.share + "%"; font.pixelSize: 11 }
                                }
                            }
                        }
                    }
                    Muted {
                        Layout.fillWidth: true
                        visible: !!screen.entry
                        text: "ID: #" + (screen.entry?.sourceId || screen.entry?.uid?.slice(0, 6) || "")
                        wrapMode: Text.Wrap
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 6
                        Repeater {
                            model: screen.entry?.tags || []
                            Badge { required property string modelData; label: modelData }
                        }
                    }
                }
            }
        }
    }
    SurfaceMenu {
        id: actions
        anchorItem: questionActions
        BankMenuItem { text: "Question details"; enabled: !!screen.entry; onTriggered: detailsDrawer.open() }
        BankMenuItem { text: "Practice"; enabled: screen.canPractice; onTriggered: screen.startPractice() }
        BankMenuItem {
            text: controller.selectedForSet[screen.entry?.uid] ? "Remove from set draft" : "Add to set draft"
            enabled: screen.canPick
            onTriggered: controller.togglePicked(screen.entry.uid)
        }
        BankMenuItem { text: "Duplicate"; enabled: !!screen.entry && !screen.preview; onTriggered: screen.duplicate(screen.entry) }
        BankMenuItem {
            text: "Share"
            enabled: !!screen.entry
            onTriggered: {
                core.copyText([screen.entry.scenario, screen.entry.prompt]
                    .filter(Boolean).concat(screen.choices.map((choice, index) => screen.letter(index) + ". " + choice)).join("\n"))
                controller.notice = "Question copied to clipboard."
            }
        }
        BankMenuItem { text: "Show reference preview"; visible: !screen.preview; onTriggered: screen.showPreview() }
        BankMenuItem { text: "Open live question bank"; visible: screen.preview; onTriggered: screen.useLiveBank() }
        BankMenuItem { text: "Add question"; onTriggered: { if (screen.preview) screen.useLiveBank(); screen.edit(null) } }
        BankMenuItem { text: "Build set from draft"; enabled: Object.keys(controller.selectedForSet).length > 0; onTriggered: screen.buildPicked() }
        BankMenuItem { text: "Fields to fill"; onTriggered: screen.configureFill() }
        BankMenuItem {
            text: screen.metadataBusy ? "Checking this question…" : "Fill fields for this question"
            enabled: screen.canRequestMetadata
            onTriggered: screen.requestMetadata(screen.entry)
        }
        BankMenuItem {
            text: "Fill missing fields"
            Accessible.description: "Scan the entire question bank"
            enabled: screen.aiAvailable && !screen.preview && controller.hasMissingBankMetadata
            onTriggered: screen.fillEntireBank()
        }
        BankMenuItem { text: "Fill missing fields by exam"; enabled: screen.aiAvailable && !screen.preview; onTriggered: screen.batchMetadata() }
    }

    ExpressivePopover {
        id: advanced
        parent: Overlay.overlay
        anchors.centerIn: parent
        modal: true
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        width: Math.min(560, screen.width - 26)
        height: Math.min(screen.height - 18, filterContent.implicitHeight + 28)
        padding: 14
        contentItem: ScrollView {
            id: filterScroll
            contentWidth: availableWidth
            clip: true
            ColumnLayout {
                id: filterContent
                width: filterScroll.availableWidth
                spacing: 8
                Heading { text: "Question filters"; role: "headline" }
                GridLayout {
                    Layout.fillWidth: true
                    columns: width < 420 ? 1 : 2
                    columnSpacing: 9
                    rowSpacing: 8
                    Filter { id: orderSelect; title: "Question order"; model: Practice.questionOrderLabels }
                    Filter { id: keyFilter; title: "Answer status"; model: ["All questions", "With answer keys", "Missing answer keys", "Mastered"] }
                    Filter { id: examFilter; title: "Exam"; model: ["All exams"].concat(Practice.fieldValues(screen.questions, "exam")) }
                    Filter { id: sectionFilter; title: "Section"; model: ["All sections"].concat(Practice.fieldValues(screen.questions, "section")) }
                    Filter { id: topicFilter; title: "Topic"; model: ["All topics"].concat(Practice.fieldValues(screen.questions, "topic")) }
                    Filter { id: difficultyFilter; title: "Difficulty"; model: ["All difficulties"].concat(Practice.fieldValues(screen.questions, "difficulty")) }
                    Filter { id: typeFilter; title: "Question type"; model: ["Any question type", "Single choice", "Multiple select", "Fill in the blank", "Numerical", "Descriptive"] }
                    Filter { id: tagFilter; title: "Tag"; model: ["All tags"].concat(Practice.tagValues(screen.questions)) }
                }
                Heading { text: "Collections"; font.pixelSize: 17 }
                Flow {
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: [
                            {label: "Saved", icon: 44, count: screen.preview ? 3 : screen.filtered.saved},
                            {label: "Favorites", icon: 51, count: screen.preview ? 12 : screen.filtered.favorites},
                            {label: "Recently added", icon: 34, count: screen.preview ? 24 : screen.filtered.recent},
                            {label: "Suspected duplicates", icon: 49, count: screen.filtered.suspectedDuplicates}
                        ]
                        ExpressiveButton {
                            required property int index
                            required property var modelData
                            text: modelData.label + " · " + modelData.count
                            symbol: modelData.icon
                            filled: screen.scope === index + 1
                            enabled: !screen.preview
                            onClicked: { screen.scope = filled ? 0 : index + 1; screen.filterChanged() }
                        }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    ExpressiveButton { text: "Clear filters"; enabled: screen.filterCount > 0; onClicked: screen.clearFilters() }
                    Item { Layout.fillWidth: true }
                    ExpressiveButton { text: "Done"; symbol: 16; filled: true; onClicked: advanced.close() }
                }
            }
        }
    }
}
