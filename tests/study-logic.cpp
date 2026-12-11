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
    js.globalObject().setProperty("Practice", script(js, root + "/Practice.js",
        "result, summarize, keyed, answerText, orderQuestions"));
    const auto allocation = js.importModule(root + "/SetAllocation.mjs");
    if (allocation.isError())
        qFatal("%s", qPrintable(allocation.toString()));
    js.globalObject().setProperty("Allocation", allocation);
    js.globalObject().setProperty("SetSelection", js.importModule(root + "/SetSelection.mjs"));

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


        const csv = QuestionImport.normalize("prompt,type,correct,answer\nCapital of France?,fill,,Paris");
        assert(csv.unkeyed === 0 && csv.questions[0].correct[0] === "Paris",
            "An empty CSV cell masked the populated answer field");

        assert(QuestionImport.normalize(JSON.stringify({domain: "Storage", prompt: "Choose a color",
            options: ["A", "B"], correct: 0})).questions[0].section === "Storage",
            "Imported domain did not populate the section field");
    )JS";
    const auto setAllocation = R"JS(
        const nested = QuestionImport.normalize(JSON.stringify({
            domain: "Domain 2", modules: [{module: "Module 10", questions: [
                {prompt: "Keep this wording", choices: ["A", "B"], correct: 1, explanation: "Keep this explanation"}
            ]}]
        })).questions[0];
        assert(nested.section === "Domain 2" && nested.topic === "Module 10" && nested.correct[0] === 1
            && nested.prompt === "Keep this wording" && nested.explanation === "Keep this explanation",
            "Nested module fields were not mapped without changing question content");
        const answer = "Encryption at rest";
        const question = (index, section, topic, prompt, answers = [answer]) => ({
            index, section, topic, prompt, scenario: "", exam: "CLF-C02",
            difficulty: "", answers, choices: [true], correct: [true]
        });
        const pool = [
            question(0, "Cloud Concepts", "Storage", "Which setting encrypts stored database backups?"),
            question(1, "Security and Compliance", "Storage", "What setting encrypts stored database backups?", ["Encrypt data at rest"]),
            question(2, "Security and Compliance", "Storage", "What control protects archived audit logs?", [answer]),
            question(3, "Security and Compliance", "Compute", "Which platform starts an isolated virtual machine?", ["Amazon EC2"]),
            question(4, "Cloud Technology and Services", "Compute", "Which product launches virtual servers?", ["Amazon EC2"]),
            question(5, "Billing, Pricing, and Support", "Cost", "How can a user monitor monthly budget limits?", ["AWS Budgets"])
        ];
        const duplicates = Allocation.similarityKeys(pool);
        assert(duplicates.get(pool[1]) === pool[0], "Paraphrased answers and stems did not match");
        assert(duplicates.get(pool[1]) !== duplicates.get(pool[2]), "Unrelated questions with the same answer were grouped");
        assert(!duplicates.has(pool[4]), "A shared service name alone caused exclusion");
        const directional = [
            question(0, "Network", "Routing", "Which policy permits traffic from subnet alpha to subnet beta?", ["ACL"]),
            question(1, "Network", "Routing", "Which policy permits traffic from subnet beta to subnet alpha?", ["ACL"]),
            question(2, "Network", "Routing", "Which rule permits traffic from subnet alpha to subnet beta?", ["ACL"])
        ];
        const directionKeys = Allocation.similarityKeys(directional);
        assert(!directionKeys.has(directional[1]) && directionKeys.get(directional[2]) === directional[0],
            "Similarity conflated opposite routes or missed an equivalent question");
        const numeric = [
            question(0, "Capacity", "Ratios", "Which control ensures the capacity ratio of 4 to 9?", ["Capacity control"]),
            question(1, "Capacity", "Ratios", "Which control ensures the capacity ratio of 9 to 4?", ["Capacity control"])
        ];
        assert(Allocation.similarityKeys(numeric).size === 0, "Similarity conflated reversed numeric inputs");
        const settings = {mode: 0, exam: "CLF-C02", domainQuotas: {}, moduleQuotas: {}, count: 6,
            useAll: true, mixed: false, seed: 42, bankOrder: true, order: "default", allowSimilar: false};
        const calculate = overrides => Allocation.calculate(pool, Object.assign({}, settings, overrides), duplicates);
        const random = calculate({});
        assert(random.eligible === 5 && random.selected === 5 && random.excluded === 1, "Random eligible count is incorrect");
        assert(calculate({allowSimilar: true}).selected === 6, "Enabled duplicate toggle did not retain all questions");
        const cloudStorage = Allocation.moduleKey("Cloud Concepts", "Storage");
        const secureStorage = Allocation.moduleKey("Security and Compliance", "Storage");
        const modules = calculate({mode: 3, useAll: false, moduleQuotas: {[cloudStorage]: 1, [secureStorage]: 1}});
        assert(modules.indices.join() === "0,2", "Same-name modules did not stay nested under their domains");
        const short = calculate({mode: 3, useAll: false, moduleQuotas: {[cloudStorage]: 1, [secureStorage]: 2}});
        assert(short.selected === 2 && short.requested === 3, "Cross-module duplicates silently broke the quota");
        const domain = calculate({mode: 2, useAll: false,
            domainQuotas: {"Cloud Concepts": 1, "Security and Compliance": 3}});
        assert(domain.selected === 3 && domain.requested === 4, "Infeasible domain quota was accepted");
        const multi = Object.assign({}, pool[5], {choices: [true], correct: [true, true],
            answers: ["AWS Budgets", "Cost Explorer"]});
        const mixedPool = pool.slice(0, 3).concat(multi);
        const mixed = Allocation.calculate(mixedPool, Object.assign({}, settings, {mode: 2, mixed: true,
            useAll: false, domainQuotas: {"Cloud Concepts": 1, "Billing, Pricing, and Support": 1}}),
            Allocation.similarityKeys(mixedPool));
        assert(mixed.single === 1 && mixed.multi === 1 && mixed.selected === 2,
            "Domain quotas did not preserve the mixed-answer requirement");
        const reversed = Object.assign({}, multi, {index: 6, answers: multi.answers.slice().reverse()});
        const multiKeys = Allocation.similarityKeys([multi, reversed]);
        assert(multiKeys.get(reversed) === multi, "Equivalent multi-select answers depended on option order");
        const numberedPool = ["Module 10", "Module 2", "Module 1"].map((topic, index) =>
            question(index, "Domain 1", topic, "Fixture " + index, [String(index)]));
        const numbered = Allocation.calculate(numberedPool, Object.assign({}, settings, {allowSimilar: true}),
            new Map());
        assert(numbered.domains[0].modules.map(module => module.name).join() === "Module 1,Module 2,Module 10",
            "Numbered modules used alphabetical order");
        // Compare the allocator with an exhaustive feasibility check on small,
        // deterministic pools with shared keys across parent groups.
        for (let fixture = 1; fixture <= 96; ++fixture) {
            let state = fixture;
            function next(limit) {
                state = state * 16807 % 2147483647;
                return state % limit;
            }
            const generated = Array.from({length: 8}, (_, index) => Object.assign(
                question(index, "Domain " + next(3), "Shared module", "Fixture " + index),
                {answerKind: next(2) + 1, duplicateKey: next(6)}));
            const keys = new Map(generated.map(item => [item, item.duplicateKey + 1]));
            const quotas = {"Domain 0": next(3), "Domain 1": next(3), "Domain 2": next(3)};
            const count = Object.values(quotas).reduce((a, b) => a + b, 0);
            const mixed = !!next(2);
            const canFill = Array.from({length: 256}, (_, mask) => mask).some(mask => {
                const picks = generated.filter((_, index) => mask & (1 << index));
                return picks.length === count && new Set(picks.map(item => item.duplicateKey)).size === count
                    && Object.keys(quotas).every(domain => picks.filter(item => item.section === domain).length === quotas[domain])
                    && (!mixed || (picks.some(item => item.answerKind === 1) && picks.some(item => item.answerKind === 2)));
            });
            const original = JSON.stringify(generated);
            const result = Allocation.calculate(generated, Object.assign({}, settings, {mode: 2,
                useAll: false, mixed, domainQuotas: quotas, seed: fixture}), keys);
            const selected = result.indices.map(index => generated[index]);
            assert((result.selected === count && (!mixed || (result.single && result.multi)) ? true : false) === canFill,
                "Allocation feasibility disagreed with exhaustive search for fixture " + fixture);
            assert(Object.keys(quotas).every(domain => selected.filter(item => item.section === domain).length <= quotas[domain])
                && JSON.stringify(generated) === original, "Allocation exceeded a quota or mutated the input bank");
        }
        const guide = Allocation.blueprintFor("AWS Certified Cloud Practitioner (CLF-C02)");
        const quotas = Allocation.blueprintQuotas(guide, 11);
        assert(Object.values(quotas).reduce((sum, count) => sum + count, 0) === 11
            && quotas["Cloud Technology and Services"] === 4, "Blueprint rounding did not preserve the total");
        const blueprint = calculate({mode: 1, count: 3, useAll: false});
        assert(blueprint.selected === 3 && blueprint.blueprint.domains.every(domain => domain.selected === domain.requested),
            "Blueprint did not fill each official domain");
        assert(Allocation.blueprintDomain(guide, "Domain 2: Security & Compliance") === "Security and Compliance",
            "Common official domain formatting did not map");
        assert(Allocation.blueprintDomain(guide, "Billing, Pricing, and Support") === "Billing, Pricing, and Support",
            "Punctuation in an official domain name prevented matching");
        assert(Allocation.blueprintDomain(guide, "Domain 2: Unrelated") === "", "Unrelated domain was assigned an official weight");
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
        {"existing", existing}, {"spaced_review", spacedReview}, {"exam_rules", examRules}, {"bulk_edit", bulkEdit},
        {"set_allocation", setAllocation}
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
