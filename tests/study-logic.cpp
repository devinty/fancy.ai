#include <QCoreApplication>
#include <QFile>
#include <QJSEngine>
#include <QHash>
#include <QRegularExpression>
#include <cstdio>

namespace {
QJSValue script(QJSEngine &engine, const QString &path, const QString &exports)
{
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly))
        qFatal("Could not load JavaScript test source.");

    auto source = QString::fromUtf8(file.readAll());
    source.remove(QRegularExpression(QStringLiteral("^\\.(?:pragma|import) .*$"),
                                     QRegularExpression::MultilineOption));
    const auto result = engine.evaluate("(function () {\n" + source + "\nreturn {" + exports + "};\n})()", path);
    if (result.isError())
        qFatal("%s", qPrintable(result.toString()));
    return result;
}
}

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    if (argc != 2 && argc != 3)
        return 1;
    const QString root = QString::fromLocal8Bit(argv[1]);
    QJSEngine js;
    js.globalObject().setProperty("QuestionImport", script(js, root + "/Import.js", "normalize, fillMissing, tagList, tagKey, reuseTags, existingTagIndex, difficultyName"));
    js.globalObject().setProperty("Practice", script(js, root + "/Practice.js", "result, summarize, keyed, answerText"));

    js.globalObject().setProperty("AnswerHistory", script(js, root + "/AnswerHistory.js", "migrate"));
    js.globalObject().setProperty("SpacedReview", script(js, root + "/SpacedReview.js", "schedule"));
    js.globalObject().setProperty("SectionTiming", script(js, root + "/SectionTiming.js", "plan, start, advance, permits, validState"));
    js.globalObject().setProperty("Import", js.globalObject().property("QuestionImport"));
    js.globalObject().setProperty("BulkEdit", script(js, root + "/BulkEdit.js", "preview"));
    const auto shared = R"JS(
        function assert(condition, message) {
            if (!condition) throw new Error(message);
        }
        const choice = { type: "choice", section: "Sample", choices: ["A", "B", "C"], correct: [0, 2] };
        const descriptive = { type: "descriptive", section: "Sample" };
    )JS";
    const auto spacedReview = R"JS(
        const now = new Date(2026, 0, 1, 12).getTime();
        const base = { ease: 2.5, repetitions: 0, interval: 0 };
        const expectedEase = { Again: 2.18, Hard: 2.36, Good: 2.5, Easy: 2.6 };
        for (const [rating, ease] of Object.entries(expectedEase)) {
            const next = SpacedReview.schedule(base, rating, now);
            assert(Math.abs(next.ease - ease) < 0.00001, "Unexpected ease for " + rating);
            assert(next.repetitions === (rating === "Again" ? 0 : 1), "Unexpected repetitions");
            assert(next.interval === (rating === "Again" ? 0 : 1) && next.due > now, "Unexpected next due");
        }
        const good = SpacedReview.schedule(base, "Good", now);
        const second = SpacedReview.schedule(good, "Good", now);
        assert(second.interval === 6 && SpacedReview.schedule(second, "Good", now).interval === 15,
            "SM-2 intervals did not grow");
        const lapse = SpacedReview.schedule({ease: 1.31, repetitions: 9, interval: 42}, "Again", now);
        assert(lapse.ease === 1.3 && lapse.interval === 0 && lapse.repetitions === 0, "Lapse or floor failed");

    )JS";
    const auto examRules = R"JS(
        const penalized = Object.assign({}, choice, {negativeMark: 0.5});
        const rules = {correct: 2, wrong: 1, blank: 0};
        const score = (question, answers, checked) =>
            Practice.summarize([question], [answers], 0, "Fixture", rules, {}, [checked]);
        assert(score(penalized, [0, 2], false).points === 2, "Correct answer received a deduction");
        assert(score(penalized, [0], false).points === -0.5, "Wrong answer missed override");
        assert(score(penalized, [], false).points === 0, "Skipped question was penalized");
        assert(score(penalized, [], true).penalty === 0.5, "Checked blank was not penalized");
        assert(score(choice, [0], false).penalty === 1, "Legacy set deduction changed");
        assert(score(Object.assign({}, choice, {negativeMark: 0}), [0], false).penalty === 0,
            "Explicit zero did not override set deduction");
        const timeline = SectionTiming.plan([{section: "A"}, {section: "B"}, {section: "A"}], {A: 1, B: 2});
        const start = SectionTiming.start(timeline.sections);
        assert(start.expires === 60000 && SectionTiming.advance(timeline.sections, start, 59999) === start,
            "Section ended early");
        const next = SectionTiming.advance(timeline.sections, start, 60000);
        assert(next.index === 1 && next.expires === 180000 && timeline.sections[1].start === 2
            && !SectionTiming.permits(timeline.sections[1], 1), "Expired section was not locked");
        assert(SectionTiming.advance(timeline.sections, start, 180000).index === 2, "Overdue session did not finish");
        assert(SectionTiming.advance(timeline.sections, start, 10000, true).expires === 130000, "Early advance kept old deadline");
        const partial = SectionTiming.plan([{section: "A"}, {section: "B"}], {A: 1});
        assert(SectionTiming.advance(partial.sections, SectionTiming.start(partial.sections), 70000).expires === 0,
            "Untimed section received a deadline");
        assert(SectionTiming.start(SectionTiming.plan([choice], null).sections) === null, "Legacy timer changed");

    )JS";
    const auto bulkEdit = R"JS(
        const fixture = [
            {uid: "a", topic: "Shapes", difficulty: "Easy", section: "Intro", tags: ["Red", "Blue"]},
            {uid: "b", topic: "Colors", difficulty: "Medium", section: "Intro", tags: ["Blue"]},
            {uid: "c", topic: "Colors", difficulty: "Hard", section: "Other", tags: ["Green"]}
        ];
        const edit = (operation, value) => BulkEdit.preview(fixture, ["a", "b"], operation, value);
        assert(edit("topic", "Shapes").changes.length === 1, "Preview counted an unchanged question");
        assert(edit("section", "Advanced").changes.length === 2 && !edit("section", "Advanced").updates.has("c"),
            "Section edit did not respect selection");
        assert(edit("difficulty", "hard").updates.get("a").difficulty === "Hard", "Difficulty was not normalized");
        assert(edit("addTags", "red, green").updates.get("a").tags.join() === "Red,Blue,Green",
            "Adding tags did not reuse existing names or remove duplicates");
        assert(edit("removeTags", "blue").updates.get("b").tags.length === 0 && fixture[1].tags.length === 1,
            "Removing tags mutated the source or failed to match canonically");

    )JS";
    const auto existing = R"JS(
        const summary = Practice.summarize([choice, choice, choice, descriptive],
            [[2, 0], [], [], ["Response"]], 40, "Demo", { correct: 2, wrong: 1, blank: 0 },
            {}, [false, true, false, false]);
        assert(summary.correct === 1 && summary.wrong === 1 && summary.blank === 1
            && summary.pending === 1 && summary.gradable === 3 && summary.points === 1
            && summary.seconds === 40, "Unexpected quiz summary");
        assert(Practice.result(choice, [0]) === "wrong", "Partial selection earned credit");
        assert(Practice.result(choice, [0, 2], undefined, true) === "correct", "Checking changed an existing result");

        const imported = QuestionImport.normalize(JSON.stringify({ questions: [{
            question: "Select the even numbers.",
            options: { A: "2", B: "3", C: "4" },
            correct_answer: ["A", "C"]
        }] }));
        assert(imported.questions.length === 1 && imported.questions[0].correct.join(",") === "0,2",
            "The documented import format did not normalize correctly");
        assert(QuestionImport.normalize(null).error && QuestionImport.normalize("test\u0000").error,
            "Invalid source text was accepted");
        let nested = {prompt: "Synthetic", choices: ["Yes", "No"], correct: [0]};
        for (let index = 0; index < 130; ++index) nested = [nested];
        assert(QuestionImport.normalize(JSON.stringify(nested)).error.includes("nested"),
            "Excessively nested input was accepted");
        const literal = QuestionImport.normalize(JSON.stringify({prompt: "<b>π & 漢字</b>", choices: ["a", "b"], correct: [0]}));
        assert(literal.questions[0]?.prompt === "<b>π & 漢字</b>", "Unicode or literal markup was altered");

        const normalize = value => QuestionImport.normalize(JSON.stringify(value));
        const sample = { prompt: "Pick a color", choices: ["Red", "Blue"], uid: "color", type: "choice" };
        assert(!normalize(Object.assign({}, sample, {choices: ["Red", "Red"], answer: "Red"})).questions[0].correct.length,
            "Duplicate option text was accepted as an answer key");
        assert(!normalize(Object.assign({}, sample, {choices: {X: "Red", Y: "Blue"}, answer: "A"})).questions[0].correct.length,
            "Unknown dictionary answer was accepted as a positional key");
        assert(!normalize(Object.assign({}, sample, {correctAnswerText: "B"})).questions[0].correct.length,
            "An answer-text field was treated as a positional key");
        assert(QuestionImport.normalize("prompt,prompt,type,answer\nfirst,second,fill,right").error,
            "Duplicate CSV fields overwrote values");
        const csv = QuestionImport.normalize('prompt,alternatives,correct\nTest,"[""A"",""B""]",0');
        assert(csv.questions[0]?.correct[0] === 0, "CSV aliases did not reach normalization");
        assert(normalize({ questions: [sample], metadata: {prompt: "Side metadata"} }).questions.length === 1,
            "Metadata was imported as a question");
        const filled = QuestionImport.fillMissing(Object.assign({}, sample, {correct: [9]}), {answer: ["Blue"]});
        assert(filled.question.correct[0] === 1, "Invalid nonempty key was not repaired");
        const archive = AnswerHistory.migrate([sample], null, "", [], [{sessionId:"a"}], {},
            item => item.uid, item => item.uid, () => 0,
            {a:{questions:[Object.assign({}, sample, {correct:[0]})], answers:[[]], answerChecks:[true]}});
        assert(archive.wrong.color?.attempts.length === 1, "Checked blank was dropped during history recovery");
    )JS";
    const QString group = argc == 3 ? QString::fromLocal8Bit(argv[2]) : "existing";
    const QHash<QString, const char *> groups{
        {"existing", existing}, {"spaced_review", spacedReview}, {"exam_rules", examRules}, {"bulk_edit", bulkEdit}
    };
    if (!groups.contains(group))
        return 1;
    const auto result = js.evaluate(QString::fromUtf8(shared) + QString::fromUtf8(groups.value(group)), group);
    if (result.isError()) {
        std::fprintf(stderr, "%s\n%s\n", qPrintable(result.toString()), qPrintable(result.property("stack").toString()));
        return 1;
    }
    return 0;
}
