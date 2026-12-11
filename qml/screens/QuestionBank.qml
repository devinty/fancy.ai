import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Practice.js" as Practice
import "Classification.mjs" as Classification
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
    signal bulkEditRequested(var selected)
    signal bulkLogRequested
    property bool bulkSelecting: false
    property var bulkIds: new Set()
    property int bulkCount: 0

    function setBulkSelection(ids) {
        bulkIds = new Set(ids)
        bulkCount = bulkIds.size
    }

    function selectAllMatches() {
        setBulkSelection(Array.from(matches, index => resultSnapshot.questions[index].uid))
    }

    function toggleBulk(uid) {
        const next = new Set(bulkIds)
        if (next.has(uid))
            next.delete(uid)
        else
            next.add(uid)
        setBulkSelection(next)
    }

    onPreviewChanged: {
        bulkSelecting = false
        setBulkSelection([])
    }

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
    readonly property bool wide: width >= Mui.breakpoint.lg
    readonly property bool narrow: width < Mui.breakpoint.md
    readonly property var sample: core.bankSample()
    readonly property var questions: preview ? sample.rows : controller.bank
    readonly property var mastered: preview ? [] : controller.masteredUids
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
    readonly property var modulePair: topicFilter.currentIndex > 0 && topicFilter.model[topicFilter.currentIndex]?.key
        ? JSON.parse(topicFilter.model[topicFilter.currentIndex].key) : []
    readonly property var classificationQuestions: examFilter.value
        ? questions.filter(question => question.exam === examFilter.value) : questions
    readonly property var filters: ({
        query: search.text, key: keyFilter.currentIndex, section: sectionFilter.value, topic: modulePair[1] || "", moduleDomain: modulePair[0], hasModule: modulePair.length === 2,
        difficulty: difficultyFilter.value, type: types[typeFilter.currentIndex] || "", exam: examFilter.value,
        tag: tagFilter.value, scope, limitSource: setScope, sourceIds: sourceSet?.ids || []
    })
    property var resultSnapshot: ({
        questions: [], matches: [], saved: 0, favorites: 0, recent: 0, suspectedDuplicates: 0
    })
    property bool sourceDirty: true
    property int searchRevision: 0
    property int submittedRevision: -1
    property string revealUid: ""
    readonly property var filterAnnotations: preview ? {} : controller.annotations
    readonly property var orderRanks: {
        if (!orderSelect.currentIndex)
            return null
        const ordered = Practice.orderQuestions(resultSnapshot.questions, Practice.questionOrderKeys[orderSelect.currentIndex])
        return new Map(ordered.map((question, index) => [question.uid, index]))
    }
    readonly property var matches: orderRanks
        ? Array.from(resultSnapshot.matches).sort((a, b) => orderRanks.get(resultSnapshot.questions[a].uid) - orderRanks.get(resultSnapshot.questions[b].uid))
        : resultSnapshot.matches
    readonly property int pageCount: Math.max(1, Math.ceil(matches.length / 50))
    readonly property var pageRows: matches.slice(pageIndex * 50, pageIndex * 50 + 50)
        .map(index => resultSnapshot.questions[index])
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

    function queueSearch() {
        searchRevision++
        if (visible)
            Qt.callLater(runSearch)
    }

    function runSearch() {
        if (!visible || submittedRevision === searchRevision)
            return
        if (sourceDirty) {
            // The worker never needs choices, explanations, references or notes.
            core.setBankSearchSource(questions.map(question => ({
                uid: question.uid,
                addedAt: question.addedAt ?? 0,
                keyed: (question.correct?.length ?? 0) > 0,
                type: question.choices?.length
                    ? ((question.correct?.length ?? 0) > 1 ? "multi" : "single") : question.type,
                prompt: question.prompt, scenario: question.scenario,
                topic: question.topic, section: question.section, exam: question.exam,
                sourceId: question.sourceId, difficulty: question.difficulty, tags: question.tags || []
            })))
            sourceDirty = false
        }
        submittedRevision = searchRevision
        core.searchBank(searchRevision, filterAnnotations, mastered, filters)
    }

    onQuestionsChanged: {
        sourceDirty = true
        queueSearch()
    }
    Timer {
        interval: 60000
        repeat: true
        running: screen.visible && (screen.scope === 3 || screen.resultSnapshot.recent > 0)
        onTriggered: screen.queueSearch()
    }

    onFiltersChanged: queueSearch()
    onMasteredChanged: queueSearch()
    onFilterAnnotationsChanged: queueSearch()
    Component.onCompleted: queueSearch()

    Connections {
        target: screen.core
        function onBankSearchFinished(revision, result) {
            if (revision !== screen.searchRevision)
                return
            // Keep the QML source array out of the QVariantMap returned by the worker.
            screen.resultSnapshot = {
                questions: screen.questions,
                matches: Array.from(result.matches),
                saved: result.saved,
                favorites: result.favorites,
                recent: result.recent,
                suspectedDuplicates: result.suspectedDuplicates
            }
            if (screen.revealUid) {
                const uid = screen.revealUid
                screen.revealUid = ""
                screen.selectMatchUid(uid)
            }
        }
    }

    onVisibleChanged: {
        if (visible) {
            if (sourceDirty || scope === 3 || resultSnapshot.recent > 0)
                queueSearch()
            else
                Qt.callLater(runSearch)
        } else {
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
        revealUid = ""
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
        revealUid = question.uid
        queueSearch()
    }

    function selectMatchUid(uid) {
        const index = matches.findIndex(row => resultSnapshot.questions[row]?.uid === uid)
        if (index >= 0) {
            pageIndex = Math.floor(index / 50)
            selectedId = uid
            list.positionViewAtIndex(index % 50, ListView.Contain)
        }
    }

    function moveSelection(offset) {
        const current = pageRows.findIndex(question => question.uid === entry?.uid)
        const target = pageIndex * 50 + current + offset
        if (target < 0 || target >= matches.length)
            return
        pageIndex = Math.floor(target / 50)
        selectedId = resultSnapshot.questions[matches[target]].uid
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
        ExpressiveIcon { symbol: parent.icon; alignmentTarget: sectionTitleText; alignmentContext: "heading"; ink: screen.violet; Layout.alignment: Qt.AlignVCenter }
        Heading { id: sectionTitleText; Layout.fillWidth: true; text: parent.title }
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
        Accessible.name: title
        onActivated: screen.filterChanged()
    }
    component Badge: Rectangle {
        id: badge
        required property string label
        property color hue: screen.violet
        implicitWidth: badgeText.implicitWidth + 14
        implicitHeight: 24
        radius: AppShape.medium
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
                columns: 1
                rowSpacing: 10
                ExpressiveHeading {
                    symbol: 31

                    title: "Question Bank"
                    titleSize: screen.wide ? 34 : 27
                    description: "Browse, search, and practice questions from your bank."
                }
                GridLayout {
                    Layout.fillWidth: true
                    columns: IconContext.metricColumns(width, 5, columnSpacing)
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

                            valueSize: 25
                            radius: AppShape.extraLarge
                            bottomRightRadius: AppShape.medium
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
                    radius: AppShape.container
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
                                leadingSymbol: 17
                                Accessible.name: "Search questions"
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
                        Flow {
                            Layout.fillWidth: true
                            visible: !screen.preview
                            spacing: 8
                            Pill {
                                text: screen.bulkSelecting ? "Done selecting" : "Select questions"
                                filled: screen.bulkSelecting
                                onClicked: {
                                    screen.bulkSelecting = !screen.bulkSelecting
                                    if (!screen.bulkSelecting)
                                        screen.setBulkSelection([])
                                }
                            }
                            Pill { text: "Bulk edit log"; onClicked: screen.bulkLogRequested() }
                        }
                        Flow {
                            Layout.fillWidth: true
                            visible: screen.bulkSelecting
                            spacing: 8
                            Pill {
                                text: "Select all matches"
                                enabled: screen.matches.length > 0
                                onClicked: screen.selectAllMatches()
                            }
                            Pill {
                                text: "Clear"
                                enabled: screen.bulkCount > 0
                                onClicked: screen.setBulkSelection([])
                            }
                            Pill {
                                text: "Edit (" + screen.bulkCount + ")"
                                enabled: screen.bulkCount > 0
                                filled: true
                                onClicked: screen.bulkEditRequested(Array.from(screen.bulkIds))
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
                            reuseItems: true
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
                                radius: AppShape.large
                                readonly property bool selected: modelData.uid === screen.entry?.uid
                                color: selected ? Theme.dashboardAccentContainer : hovered.hovered ? screen.field : "transparent"
                                Behavior on color { ColorAnimation { duration: screen.motion } }
                                HoverHandler { id: hovered }
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 11
                                    anchors.rightMargin: 5
                                    spacing: 5
                                    ExpressiveCheck {
                                        visible: screen.bulkSelecting
                                        Layout.preferredWidth: 36
                                        checked: screen.bulkIds.has(row.modelData.uid)
                                        Accessible.name: "Select " + row.modelData.prompt
                                        onToggled: screen.toggleBulk(row.modelData.uid)
                                    }
                                    ItemDelegate {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        leftPadding: 0; rightPadding: 0
                                        text: row.modelData.prompt
                                        Accessible.name: text
                                        Accessible.selected: row.selected
                                        onClicked: {
                                            if (screen.bulkSelecting) {
                                                screen.toggleBulk(row.modelData.uid)
                                                return
                                            }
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
                    radius: AppShape.expressive
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: screen.wide ? 18 : 12
                        spacing: 11
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 7
                            Icon { destination: 1; variant: "status"; ink: screen.violet; alignmentTarget: breadcrumbLabel; alignmentContext: "breadcrumb"; Layout.alignment: Qt.AlignVCenter }
                            Muted {
                                id: breadcrumbLabel
                                Layout.fillWidth: true
                                wrapMode: Text.Wrap
                                text: screen.entry ? [screen.entry.exam, screen.entry.section || "Unassigned domain",
                                                       screen.entry.topic || "Unassigned module"].filter(Boolean).join("  ›  ") : ""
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
                        Muted {
                            Layout.fillWidth: true
                            visible: !!screen.entry && Classification.needsReview(screen.entry.section, screen.entry.topic)
                            text: "Review classification. The saved domain or module label may be in the wrong field."
                            color: Theme.dashboardPending
                            wrapMode: Text.Wrap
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
                                            lineHeightRatio: 1.22
                                            color: screen.muted
                                        }
                                        Heading {
                                            Layout.fillWidth: true
                                            text: screen.entry?.prompt || ""
                                            font.pixelSize: reader.width > 650 ? 22 : 19
                                            lineHeightRatio: 1.24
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
                                            radius: option.down ? AppShape.medium : AppShape.extraLarge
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
                                            ExpressiveChoiceIndicator {
                                                checked: option.selected || option.correct
                                                multiple: screen.answerKey.length > 1
                                                ink: option.stateInk
                                            }
                                            Copy { text: screen.letter(option.index) + "."; color: option.stateInk; font.weight: Font.DemiBold }
                                            Copy { Layout.fillWidth: true; text: option.modelData; wrapMode: Text.Wrap; font.pixelSize: 17 }
                                            Icon {
                                                visible: option.correct || option.incorrect
                                                variant: "status"
                                                Layout.alignment: Qt.AlignVCenter
                                                destination: option.correct ? 16 : 58
                                                ink: option.stateInk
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
                                    RowLayout {
                                        visible: screen.checkedAnswer
                                        readonly property bool correct: screen.entry && Practice.matches(screen.selectedOptions, screen.entry)
                                        readonly property color stateInk: correct ? screen.success : Theme.dashboardIncorrect
                                        spacing: Mui.spacing(0.5)
                                        Icon { variant: "status"; destination: parent.correct ? 16 : 58; ink: parent.stateInk }
                                        Copy { text: parent.correct ? "Correct" : "Incorrect"; color: parent.stateInk }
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
                                        Icon { destination: 31; ink: screen.violet; variant: "action"; alignmentTarget: explanationLabel; alignmentContext: "button label"; Layout.alignment: Qt.AlignVCenter }
                                        ExpressiveText { id: explanationLabel; Layout.fillWidth: true; role: "label"; text: "Explanation" }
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
                                            lineHeightRatio: 1.22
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
                ExpressiveButton { text: "Close details"; label: ""; symbol: 58; onClicked: detailsDrawer.close() }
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
                                displaced: MotionReflow {}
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
                                        radius: AppShape.extraSmall
                                        color: screen.field
                                        Rectangle {
                                            width: parent.width * Math.max(0, line.share) / 100
                                            height: parent.height
                                            radius: AppShape.extraSmall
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
        BankMenuItem { text: "Question details"; opensOverlay: true; enabled: !!screen.entry; onTriggered: detailsDrawer.open() }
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
        BankMenuItem { text: "Fill missing fields by exam"; opensOverlay: true; enabled: screen.aiAvailable && !screen.preview; onTriggered: screen.batchMetadata() }
    }

    ExpressivePopover {
        id: advanced
        anchorItem: moreFilters
        modal: false
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        width: Math.min(560, screen.width - 26)
        height: Math.min(availableAnchorHeight, filterContent.implicitHeight + 2 * padding)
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
                    Filter {
                        id: examFilter
                        title: "Exam"
                        model: ["All exams"].concat(Practice.fieldValues(screen.questions, "exam"))
                        onActivated: { sectionFilter.currentIndex = 0; topicFilter.currentIndex = 0 }
                    }
                    Filter {
                        id: sectionFilter
                        title: "Domain"
                        model: ["All domains"].concat(Practice.fieldValues(screen.classificationQuestions, "section"))
                        onActivated: topicFilter.currentIndex = 0
                    }
                    Filter {
                        id: topicFilter
                        title: "Module"
                        textRole: "label"
                        model: [{label: "All modules", key: ""}].concat(Classification.moduleKeys(
                            sectionFilter.value ? screen.classificationQuestions.filter(question => question.section === sectionFilter.value)
                                : screen.classificationQuestions).map(key => ({label: Classification.moduleLabel(key), key})))
                    }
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
                            {label: "Saved", icon: 44, count: screen.preview ? 3 : screen.resultSnapshot.saved},
                            {label: "Favorites", icon: 51, count: screen.preview ? 12 : screen.resultSnapshot.favorites},
                            {label: "Recently added", icon: 34, count: screen.preview ? 24 : screen.resultSnapshot.recent},
                            {label: "Suspected duplicates", icon: 49, count: screen.resultSnapshot.suspectedDuplicates}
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
