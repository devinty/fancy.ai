import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Practice.js" as Practice

Item {
    id: session
    required property var controller
    readonly property var app: controller
    signal submitRequested
    signal notesRequested(var question)

    readonly property bool narrow: width < 850
    readonly property color ink: Theme.dashboardInk
    readonly property color accent: Theme.dashboardAccent
    readonly property color pendingInk: Theme.dashboardPending

    function resetQuestionScroll() {
        if (readerScroll.contentItem)
            readerScroll.contentItem.contentY = 0
        if (questionGrid.count > app.current)
            questionGrid.positionViewAtIndex(app.current, GridView.Contain)
    }

    function toggleMap() {
        app.showQuestionMap = !app.showQuestionMap
        if (app.showQuestionMap && narrow)
            Qt.callLater(() => {
                const top = mapPanel.mapToItem(examLayout, 0, 0).y
                viewport.contentY = Math.max(0, Math.min(top, viewport.contentHeight - viewport.height))
            })
    }

    component SessionButton: ExpressiveButton {
        motion: 0
        implicitHeight: 44
    }

    component ExamText: ExpressiveText { wrapMode: Text.Wrap }

    Flickable {
        id: viewport
        anchors.fill: parent
        anchors.topMargin: session.narrow ? 10 : 17
        anchors.bottomMargin: 12
        contentWidth: width
        contentHeight: examLayout.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        ColumnLayout {
            id: examLayout
            width: Math.min(1210, viewport.width - (session.narrow ? 20 : 48))
            height: Math.max(implicitHeight, Math.min(viewport.height, 744))
            x: (viewport.width - width) / 2
            spacing: session.narrow ? 9 : 15

            RowLayout {
                Layout.fillWidth: true
                spacing: 13
                ExpressiveIcon { symbol: 14; extent: session.narrow ? 44 : 64 }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    ExpressiveText { text: "Simulator"; role: "headline"; font.pixelSize: session.narrow ? 24 : 33 }
                    ExpressiveText {
                        Layout.fillWidth: true
                        role: "caption"
                        text: app.finished ? "Review your submitted answers."
                            : app.untimed ? "Work through your questions at your own pace."
                            : "Take a timed practice test from your sets."
                        elide: Text.ElideRight
                    }
                }
            }

            ExpressiveSurface {
                Layout.fillWidth: true
                implicitHeight: sessionBar.implicitHeight + 22
                radius: 25
                bottomRightRadius: 19
                GridLayout {
                    id: sessionBar
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 11
                    columns: width < 650 && app.active ? 1 : 2
                    rowSpacing: 9
                    columnSpacing: 12

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        spacing: 9
                        ExpressiveIcon { symbol: 1; extent: session.narrow ? 42 : 56 }
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            spacing: 4
                            ExpressiveText {
                                Layout.fillWidth: true
                                role: "title"
                                text: app.finished ? app.score + " / " + (app.displayedResult?.gradable ?? app.questions.length) + " correct" : app.examTitle
                                elide: Text.ElideRight
                            }
                            ExpressiveText {
                                Layout.fillWidth: true
                                role: "caption"
                                text: app.finished && app.displayedResult
                                    ? app.displayedResult.wrong + " incorrect · " + app.displayedResult.blank + " unanswered"
                                      + (app.displayedResult.pending ? " · " + app.displayedResult.pending + " pending review" : "")
                                      + (app.displayedResult.points !== undefined ? " · " + Number(app.displayedResult.points.toFixed(2)) + " points" : "")
                                    : app.questions.length + " questions · " + app.sections + (app.sections === 1 ? " section" : " sections")
                                      + (app.untimed ? " · Untimed" : " · Timed · " + Math.round(app.duration / 60) + " min")
                                elide: Text.ElideRight
                            }
                        }
                    }

                    RowLayout {
                        visible: app.active
                        Layout.alignment: Qt.AlignRight
                        spacing: 8
                        ExpressiveSurface {
                            role: "raised"
                            followOpacity: false
                            radius: height / 2
                            implicitWidth: clockRow.implicitWidth + 23
                            implicitHeight: 45
                            color: !app.untimed && app.remaining <= 60 ? app.dangerSurface : tone
                            RowLayout {
                                id: clockRow
                                anchors.centerIn: parent
                                spacing: 7
                                DockIcon { destination: 10; ink: Theme.dashboardAccent; Layout.preferredWidth: 23; Layout.preferredHeight: 23 }
                                ExpressiveText {
                                    role: "title"
                                    color: !app.untimed && app.remaining <= 60 ? app.danger : session.ink
                                    text: app.untimed ? app.elapsedText : app.timeText
                                    Accessible.name: (app.untimed ? "Elapsed " : "Time remaining ") + text
                                }
                            }
                        }
                        SessionButton {
                            text: "Pause test"
                            implicitWidth: 47
                            label: ""
                            symbol: 50
                            filled: true
                            onClicked: app.pauseAttempt()
                        }
                        SessionButton {
                            text: "Submit"
                            filled: true
                            implicitWidth: 105
                            onClicked: session.submitRequested()
                        }
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                columns: session.narrow ? 1 : 2
                columnSpacing: 10
                rowSpacing: 10

                ExpressiveSurface {
                    id: reader
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    Layout.minimumHeight: session.narrow ? 465 : 405
                    radius: 27

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: session.narrow ? 13 : 23
                        spacing: 11
                        RowLayout {
                            Layout.fillWidth: true
                            ExpressiveText {
                                Layout.fillWidth: true
                                role: "label"
                                text: app.question.section
                                color: session.accent
                                elide: Text.ElideRight
                            }
                            ExpressiveText { role: "caption"; text: "Question " + (app.current + 1) + " / " + app.questions.length }
                        }

                        ScrollView {
                            id: readerScroll
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            contentWidth: availableWidth
                            clip: true
                            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

                            ColumnLayout {
                                width: Math.max(0, readerScroll.availableWidth - 3)
                                spacing: 9
                                ExamText {
                                    visible: !!text
                                    Layout.fillWidth: true
                                    text: app.question.scenario || ""
                                    color: Theme.dashboardMuted
                                    lineHeight: 1.20
                                }
                                ExamText {
                                    Layout.fillWidth: true
                                    text: app.question.prompt
                                    role: "headline"
                                    font.pixelSize: session.narrow ? 19 : 23
                                    lineHeight: 1.18
                                }
                                ExpressiveText {
                                    visible: app.active && !app.answerChecked && app.question.correct.length > 1 && app.question.choices.length > 0
                                    role: "caption"
                                    text: "Select all that apply · " + app.selection.length + " selected"
                                }

                                ExpressiveField {
                                    Layout.fillWidth: true
                                    visible: app.active && !app.question.choices.length && app.question.type !== "descriptive"
                                    text: visible ? app.selection[0] || "" : ""
                                    readOnly: app.answerChecked
                                    placeholderText: app.question.type === "numerical" ? "Enter a number" : "Enter your answer"
                                    color: session.ink
                                    font.family: Theme.dashboardFont
                                    font.pixelSize: 16
                                    padding: 12
                                    background: Rectangle {
                                        color: Theme.dashboardContainerLow
                                        radius: Theme.dashboardInnerRadius
                                        border.width: parent.activeFocus ? 2 : 0
                                        border.color: session.accent
                                    }
                                    onTextEdited: app.writeResponse(text)
                                }
                                ScrollView {
                                    id: essayInput
                                    visible: app.active && app.question.type === "descriptive"
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 145
                                    contentWidth: availableWidth
                                    clip: true
                                    ExpressiveEditor {
                                        text: essayInput.visible ? app.selection[0] || "" : ""
                                        readOnly: app.answerChecked
                                        placeholderText: "Enter your response"
                                        Accessible.name: "Descriptive answer"
                                        color: session.ink
                                        font.family: Theme.dashboardFont
                                        font.pixelSize: 16
                                        padding: 12
                                        wrapMode: TextEdit.Wrap
                                        background: Rectangle {
                                            color: Theme.dashboardContainerLow
                                            radius: Theme.dashboardInnerRadius
                                            border.width: parent.activeFocus ? 2 : 0
                                            border.color: session.accent
                                        }
                                        onTextChanged: if (essayInput.visible && activeFocus && text !== (app.selection[0] || ""))
                                            app.writeResponse(text)
                                    }
                                }
                                Repeater {
                                    model: app.question.choices
                                    delegate: ItemDelegate {
                                        id: choice
                                        required property int index
                                        required property string modelData
                                        readonly property bool selected: app.selection.includes(index)
                                        readonly property bool multiple: app.question.correct.length > 1
                                        readonly property bool correct: app.revealCurrentAnswer && app.question.correct.includes(index)
                                        readonly property bool wrong: app.revealCurrentAnswer && selected && !correct && app.question.correct.length > 0
                                        readonly property color stateInk: correct ? Theme.dashboardCorrect : wrong ? Theme.dashboardIncorrect
                                            : selected ? session.accent : Theme.dashboardMuted
                                        Layout.fillWidth: true
                                        implicitHeight: Math.max(48, implicitContentHeight + 18)
                                        leftPadding: 15; rightPadding: 15; topPadding: 9; bottomPadding: 9
                                        enabled: app.active && !app.answerChecked
                                        hoverEnabled: enabled
                                        text: (index < 26 ? String.fromCharCode(65 + index) : String(index + 1)) + ". " + modelData
                                        Accessible.name: text
                                        Accessible.description: correct ? "Correct answer" : wrong ? "Incorrect selection" : ""
                                        Accessible.role: multiple ? Accessible.CheckBox : Accessible.RadioButton
                                        Accessible.checkable: true
                                        Accessible.checked: selected
                                        onClicked: app.selectAnswer(index)

                                        background: Rectangle {
                                            radius: choice.down ? 14 : 24
                                            color: choice.correct || choice.wrong
                                                ? Theme.mix(Theme.dashboardContainerLow, choice.stateInk, 0.17)
                                                : choice.selected ? Theme.dashboardAccentContainer
                                                : choice.hovered ? Theme.dashboardContainerHigh : Theme.dashboardContainerLow
                                            border.width: choice.visualFocus ? 2 : 0
                                            border.color: choice.stateInk
                                        }
                                        contentItem: RowLayout {
                                            spacing: 11
                                            Rectangle {
                                                implicitWidth: 20
                                                implicitHeight: 20
                                                radius: choice.multiple ? 4 : 10
                                                color: choice.multiple && choice.selected ? choice.stateInk : "transparent"
                                                border.color: choice.stateInk
                                                border.width: 2
                                                Rectangle {
                                                    visible: !choice.multiple && (choice.selected || choice.correct)
                                                    anchors.centerIn: parent
                                                    width: 8
                                                    height: 8
                                                    radius: 4
                                                    color: choice.stateInk
                                                }
                                                ExpressiveText {
                                                    visible: choice.multiple && choice.selected
                                                    anchors.centerIn: parent
                                                    text: "✓"
                                                    color: Theme.dashboardOnAccent
                                                }
                                            }
                                            ExpressiveText {
                                                text: (choice.index < 26 ? String.fromCharCode(65 + choice.index) : String(choice.index + 1)) + "."
                                                color: choice.stateInk
                                                role: "label"
                                            }
                                            ExamText { Layout.fillWidth: true; text: choice.modelData; font.pixelSize: 17 }
                                            ExpressiveText {
                                                visible: choice.correct || choice.wrong
                                                text: choice.correct ? "✓" : "×"
                                                color: choice.stateInk
                                                font.pixelSize: 20
                                            }
                                        }
                                    }
                                }

                                ExamText {
                                    Layout.fillWidth: true
                                    visible: app.showHint && app.active && !app.answerChecked && !!app.question.hint
                                    text: app.question.hint || ""
                                    padding: 10
                                    background: Rectangle { radius: 14; color: Theme.dashboardContainerHigh }
                                }

                                ExamText {
                                    visible: app.revealCurrentAnswer
                                    Layout.fillWidth: true
                                    text: (app.answerChecked ? (app.selection.length
                                        ? {correct: "Checked · Correct", wrong: "Checked · Incorrect", pending: "Checked · Pending review"}[
                                            Practice.result(app.question, app.selection, app.displayedReview?.grades?.[app.current], true)] + "\n"
                                        : "Checked before answering · Counted as incorrect\n") : "")
                                        + (app.selection.length ? "Your answer: " + Practice.answerText(app.question, app.selection) : "Unanswered")
                                        + (app.question.type === "descriptive" ? (app.selection.length
                                            ? "\n" + ({correct: "Marked correct", wrong: "Marked incorrect", pending: "Pending review"})[
                                                Practice.result(app.question, app.selection, app.displayedReview?.grades?.[app.current])]
                                            : "") + (app.question.rubric ? " · Reference: " + app.question.rubric : "")
                                            : "\nCorrect: " + Practice.answerText(app.question, app.question.correct))
                                        + (app.question.explanation ? "\n\n" + app.question.explanation : "")
                                }

                                Flow {
                                    Layout.fillWidth: true
                                    visible: app.finished && app.question.type === "descriptive" && app.selection.length > 0 && !!app.reviewSessionId
                                    spacing: 6
                                    SessionButton {
                                        text: "Mark correct"
                                        enabled: app.displayedReview?.grades?.[app.current] !== "correct"
                                        onClicked: app.gradeResponse("correct")
                                    }
                                    SessionButton {
                                        text: "Mark incorrect"
                                        enabled: app.displayedReview?.grades?.[app.current] !== "wrong"
                                        onClicked: app.gradeResponse("wrong")
                                    }
                                }
                            }
                        }

                        Flow {
                            Layout.fillWidth: true
                            spacing: 5
                            SessionButton { text: app.showQuestionMap ? "Hide map" : "Show map"; symbol: 4; onClicked: session.toggleMap() }
                            SessionButton { visible: app.canCheckAnswer; text: "Check answer"; symbol: 16; onClicked: app.checkCurrentAnswer() }
                            SessionButton {
                                visible: app.active
                                text: app.flags[app.current] ? "Unflag" : "Flag"
                                symbol: 20
                                filled: !!app.flags[app.current]
                                onClicked: app.toggleFlag()
                            }
                            SessionButton {
                                visible: app.active && !!app.question.uid
                                symbol: 49
                                text: app.annotations[app.question.uid]?.suspectedDuplicate
                                    ? "Remove duplicate mark" : "Mark suspected duplicate"
                                onClicked: app.toggleBankAnnotation(app.question.uid, "suspectedDuplicate")
                            }
                            SessionButton { visible: app.active && !app.answerChecked && !!app.question.hint; text: app.showHint ? "Hide hint" : "Hint"; onClicked: app.showHint = !app.showHint }
                            SessionButton { visible: app.active && !app.answerChecked && app.selection.length > 0; text: "Clear answer"; onClicked: app.selectAnswer(-1) }
                            SessionButton { visible: app.finished; text: "Score summary"; onClicked: app.showScoreSummary = true }
                            SessionButton { visible: app.finished; text: "Notes and flashcard"; symbol: 13; onClicked: session.notesRequested(app.question) }
                            SessionButton { visible: app.finished; text: "View analytics"; symbol: 3; onClicked: app.mode = 3 }
                            SessionButton { visible: app.finished; text: "Back to sets"; symbol: 1; onClicked: app.mode = 1 }
                            SessionButton { visible: app.finished; text: "Exit review"; onClicked: app.returnToSimulatorStart() }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            SessionButton {
                                symbol: 21
                                text: "Previous"
                                enabled: app.current > 0
                                onClicked: --app.current
                            }
                            Item { Layout.fillWidth: true }
                            SessionButton {
                                filled: true
                                symbol: app.current === app.questions.length - 1 && !app.finished ? 16 : 22
                                text: app.current === app.questions.length - 1 && !app.finished ? "Finish" : "Next"
                                enabled: !app.finished || app.current < app.questions.length - 1
                                onClicked: {
                                    if (app.current < app.questions.length - 1)
                                        ++app.current
                                    else
                                        session.submitRequested()
                                }
                            }
                        }
                    }
                }

                ExpressiveSurface {
                    id: mapPanel
                    visible: app.showQuestionMap
                    Layout.fillWidth: session.narrow
                    Layout.fillHeight: !session.narrow
                    Layout.preferredWidth: session.narrow ? 1 : 305
                    Layout.minimumWidth: session.narrow ? 0 : 265
                    implicitHeight: session.narrow ? 320 : 370
                    radius: 26
                    bottomLeftRadius: 15
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 17
                        spacing: 11
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 7
                            ExpressiveIcon { symbol: 3; extent: 37 }
                            ExpressiveText { text: app.finished ? "Answer review" : "Test progress"; role: "title" }
                        }
                        ExpressiveText { text: app.answered + " of " + app.questions.length + " answered"; role: "body" }
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 8
                            radius: 4
                            color: Theme.dashboardContainerHighest
                            Rectangle {
                                width: parent.width * app.answered / Math.max(1, app.questions.length)
                                height: parent.height
                                radius: parent.radius
                                color: session.accent
                            }
                        }
                        GridView {
                            id: questionGrid
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.minimumHeight: 95
                            Layout.maximumHeight: Math.max(95, Math.ceil(count / 4) * cellHeight)
                            clip: true
                            cellWidth: Math.floor(width / 4)
                            cellHeight: 45
                            model: app.questions.length
                            ScrollBar.vertical: ScrollBar {}
                            onVisibleChanged: if (visible) Qt.callLater(session.resetQuestionScroll)
                            delegate: SessionButton {
                                id: jump
                                required property int index
                                readonly property bool currentQuestion: app.current === index
                                readonly property bool answeredQuestion: !!(app.answerChecks[index] || (app.answers[index] || []).length)
                                width: questionGrid.cellWidth - 5
                                height: questionGrid.cellHeight - 5
                                topPadding: 2; bottomPadding: 2; leftPadding: 3; rightPadding: 3
                                text: String(index + 1)
                                filled: currentQuestion
                                Accessible.name: "Question " + text + (answeredQuestion ? ", answered" : ", unanswered")
                                    + (app.answerChecks[index] ? ", answer checked" : "")
                                    + (app.flags[index] ? ", flagged" : "")
                                Accessible.selected: currentQuestion
                                onClicked: {
                                    app.current = index
                                    if (session.narrow)
                                        viewport.contentY = 0
                                }
                                background: Rectangle {
                                    radius: jump.down ? 9 : 14
                                    color: jump.currentQuestion ? session.accent
                                        : jump.answeredQuestion ? Theme.dashboardAccentContainer
                                        : jump.hovered ? Theme.dashboardContainerHighest : Theme.dashboardContainerLow
                                    border.width: jump.visualFocus ? 2 : 0
                                    border.color: jump.currentQuestion ? Theme.dashboardOnAccent : session.accent
                                    Rectangle {
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        anchors.margins: 4
                                        width: 7; height: 7; radius: 4
                                        visible: !!app.flags[jump.index]
                                        color: session.pendingInk
                                        border.width: jump.currentQuestion ? 1 : 0
                                        border.color: Theme.dashboardOnAccent
                                    }
                                }
                            }
                        }
                        Flow {
                            Layout.fillWidth: true
                            spacing: 7
                            Repeater {
                                model: [
                                    {label: "Answered", tone: Theme.dashboardAccentContainer},
                                    {label: "Unanswered", tone: Theme.dashboardContainerHighest},
                                    {label: "Flagged", tone: session.pendingInk}
                                ]
                                Row {
                                    required property var modelData
                                    spacing: 4
                                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 9; height: 9; radius: 4; color: modelData.tone }
                                    ExpressiveText { text: modelData.label; role: "caption"; font.pixelSize: 11 }
                                }
                            }
                        }
                        ExpressiveText {
                            visible: app.active
                            role: "caption"
                            text: app.flags.filter(flag => flag).length + " flagged for review"
                        }
                        Item { Layout.fillHeight: true }
                    }
                }
            }
        }
    }
}
