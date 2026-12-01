#include <QCoreApplication>
#include <QFile>
#include <QJSEngine>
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
    if (argc != 2)
        return 1;
    const QString root = QString::fromLocal8Bit(argv[1]);
    QJSEngine js;
    js.globalObject().setProperty("QuestionImport", script(js, root + "/Import.js", "normalize"));
    js.globalObject().setProperty("Practice", script(js, root + "/Practice.js", "result, summarize"));

    const auto result = js.evaluate(R"JS(
        function assert(condition, message) {
            if (!condition) throw new Error(message);
        }
        const choice = { type: "choice", section: "Sample", choices: ["A", "B", "C"], correct: [0, 2] };
        const descriptive = { type: "descriptive", section: "Sample" };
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
    )JS", "study-logic");
    if (result.isError()) {
        std::fprintf(stderr, "%s\n%s\n", qPrintable(result.toString()), qPrintable(result.property("stack").toString()));
        return 1;
    }
    return 0;
}
