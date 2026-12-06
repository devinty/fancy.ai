# JSON import reference

Question files can be up to 32 MiB. Use separate files for larger banks. Backup and answer-history reads allow up to 256 MiB.

Import accepts one question object, an array of questions, a nested bank such as `{"questions":[...]}`, or JSON Lines with one object per line. The parser walks nested arrays and objects, so collection keys such as `questions`, `sections`, and `bank` can be used to organize a file. Parent `exam`, `section`, and `scenario` values carry down to questions unless a child supplies its own value. Other metadata belongs on individual questions.

Field names are case-insensitive and punctuation-insensitive. For example, `questionId`, `question_id`, and `Question ID` are equivalent. Unknown question fields are ignored. Fields described as text accept strings, numbers, booleans, or an object wrapping the value in `text`, `value`, `label`, `title`, `answer`, `content`, or `html`. Use a nonempty `prompt` for each question.

| Field | Aliases | Value |
| --- | --- | --- |
| `prompt` | `question`, `questionText`, `questionBody`, `stem`, `statement`, `text` | Question text |
| `type` | `questionType` | Response type described below. Defaults to a choice question |
| `choices` | `options`, `alternatives`, `answers`, `responses`, `answerChoices`, `answerOptions` | Array of choices or an object keyed by option labels |
| `correctIndices` | `correctIndexes`, `answerIndices`, `correctIndex`, `answerIndex`, `correctOptionIndex` | Choice answer key with zero-based numeric indices |
| `correct` | | Answer key. Numeric choice keys are zero-based |
| `answer` | `correctAnswers`, `correctAnswer`, `key`, `correctOption`, `solution` | Choice answer key as option labels, IDs, or text. Numeric, fill-in, and descriptive questions recognize `correct`, `answer`, `correctAnswer`, and `solution` |
| `correctAnswerText` | `correctAnswerTexts` | Choice answer key as option text |
| `tolerance` | | Absolute numeric grading tolerance. Defaults to `0.000001`. Use `0` for exact grading |
| `rubric` | | Descriptive grading guidance. An answer value may also serve as the rubric |
| `sourceId` | `questionId`, `id` | Optional stable ID from the source bank |
| `exam` | `examName`, `testName` | Exam name |
| `section` | `category`, `subject` | Broad category. Defaults to `Imported questions` |
| `scenario` | `passage`, `context`, `caseStudy`, `stimulus` | Shared passage or question context |
| `topic` | | Specific concept |
| `tags` | `tag`, `keywords` | Array or comma- or semicolon-separated string |
| `difficulty` | `difficultyLevel`, `level` | Difficulty label or an object with `level`, `difficulty`, `rating`, `label`, or `value` |
| `hint` | `clue` | Hint text |
| `explanation` | `rationale`, `feedback` | Answer explanation |
| `takeaways` | `keyTakeaways`, `learningPoints` | Learning takeaway text |
| `references` | `sources`, `links` | Array or comma- or semicolon-separated text or URL string |
| `sourceAnswer` | | App-generated recovery data that can round-trip when a choice answer is unresolved |
| `sourceChoiceLabels` | | App-generated labels that can round-trip when an array of choices is incomplete |

## Questions and answer keys

- **Single- and multiple-answer choice.** Supply at least two nonempty choices. `"choices": ["Red", "Blue", "Green"], "correct": [0, 2]` creates a multiple-answer question. One valid index creates a single-answer question. The presence of multiple correct choices determines multi-select behavior.
- **Choice labels and objects.** `"options": {"A": "Red", "B": "Blue"}, "answer": "B"` uses dictionary keys. A choice can also be an object such as `{"id":"blue","text":"Blue","isCorrect":true}`. The parser recognizes `id` or `key`, any text wrapper listed above, and boolean `correct` or `isCorrect`. It uses those flags if no valid answer field resolves.
- **Choice answer syntax.** Use a scalar or an array. The parser prefers an exact match for option text and identifiers, then tries an unambiguous case-insensitive match. Array choices can also use positional letters such as `A` and `B`. A string can use comma, semicolon, pipe, ampersand, plus, or the word `and` as a separator, as in `"answer": "A and C"`. The parser tries the whole string first. If several answer fields are present, it tries the index fields, then `correct`, then `answer` and its aliases, then the answer-text fields. Every value in the chosen field must resolve to a valid choice.
- **True/false.** Set `"type": "true_false"` and omit choices to get `True` and `False` automatically. Use `"answer": true`, `"answer": "False"`, or `"correct": [0]` for True.
- **Numerical.** Use `numerical`, `numeric`, or `number`. Supply a finite number or numeric string, or an array of accepted values. For example, `"type": "numeric", "answer": 3.14, "tolerance": 0.01`.
- **Fill-in.** Use `fill`, `fillblank`, or `fill_in_the_blank`. A string is one accepted answer and an array supplies alternatives. Grading trims whitespace and compares case-insensitively. For example, `"type": "fill", "answer": ["sodium chloride", "NaCl"]`.
- **Descriptive.** Use `descriptive` or `essay`. Add `rubric` or an example answer if useful. Submitted responses are pending manual review.

Use `"tags": ["chemistry", "ionic bonds"]` for multiple tags. Spaces within a tag are preserved. The bank can reuse an existing spelling for tags that differ by case, hyphens, underscores, or spacing. Difficulty values normalize to **Very Easy**, **Easy**, **Medium**, **Hard**, or **Very Hard**. Accepted alternatives are `very basic` and `trivial`, `beginner`, `basic`, and `introductory`, `moderate` and `intermediate`, `difficult` and `advanced`, or `very difficult` and `expert`, respectively. Unsupported difficulty values are left blank.

The importer can keep questions with incomplete choices or missing answer keys in the bank for review. Those questions are excluded from scored sets until they have usable answer keys.
