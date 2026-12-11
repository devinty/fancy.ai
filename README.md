<div align="center">

  <img src="assets/icons/fancy.ai-logo.png" width="120" alt="fancy.ai logo" />

  # fancy.ai

  **Study smarter. Practice with purpose.**

  An offline-first desktop study workspace and mock exam simulator.<br />
  Your questions, your practice sets, your progress — all in one place.

  [![Release](https://img.shields.io/github/v/release/devinty/fancy.ai?style=flat-square&color=c5a7f2&label=release)](https://github.com/devinty/fancy.ai/releases/latest)
  [![Build](https://img.shields.io/github/actions/workflow/status/devinty/fancy.ai/packages.yml?style=flat-square&label=build)](https://github.com/devinty/fancy.ai/actions/workflows/packages.yml)
  [![License](https://img.shields.io/github/license/devinty/fancy.ai?style=flat-square&color=c5a7f2)](LICENSE)
  [![Qt](https://img.shields.io/badge/Qt-6.7%2B-41cd52?style=flat-square&logo=qt&logoColor=white)](https://www.qt.io/)
  [![Downloads](https://img.shields.io/github/downloads/devinty/fancy.ai/total?style=flat-square&color=c5a7f2)](https://github.com/devinty/fancy.ai/releases)

  **Linux · macOS · Windows**

  [**Download fancy.ai**](https://github.com/devinty/fancy.ai/releases/latest) · [Features](#features) · [Getting started](#getting-started) · [Build from source](#build-from-source)

</div>

<br />

![fancy.ai dashboard — study activity, performance metrics and progress in a rounded dark desktop interface](docs/screenshots/dashboard.webp)

<div align="center">
  <sub>Material 3 Expressive-inspired design, native Qt Quick interface, and a dedicated space for focused learning.</sub>
</div>

---

## Why fancy.ai?

Studying should be about understanding the material, not managing a collection of disconnected question files, spreadsheets and mock tests.

**fancy.ai brings the entire practice cycle into one desktop workspace.** Import your own questions, decide exactly what you want to practice, simulate an exam, review your mistakes and track how your understanding changes over time.

Built with Qt and C++, fancy.ai puts local study data and native desktop interactions first. AI is available when you want it, not a requirement when you don't.

| Bring your own questions | Practice your way | Learn from every attempt |
| :--- | :--- | :--- |
| Import and organize reusable question banks. | Build targeted sets with precise question quotas and exam rules. | Review answers, revisit mistakes and monitor progress. |
| **Offline-first** | **Customizable** | **Progress-focused** |

## Features

### 01 · Question Bank

Your study material, organized and ready to use.

- Import questions from JSON, JSON Lines and CSV without an AI account.
- Search and filter by exam, domain, module, difficulty and tags.
- Organize questions with notes, favorites and suspected duplicate markers.
- Review explanations, hints and available question metadata.
- Make bulk metadata edits with an audit history.
- Keep modules scoped to their parent domains, including modules with identical names.

![Question Bank with filters, a sample question and answer review](docs/screenshots/question-bank.webp)

### 02 · Create the exact practice set you need

A four-step set builder gives you control over the content, length, order and timing of your practice sessions.

| Allocation mode | How it works |
| :--- | :--- |
| **Random** | Select from the eligible question pool. |
| **Exam Blueprint** | Allocate questions using supported exam domain weightings. |
| **Custom by Domain** | Specify the number of questions for each domain. |
| **Custom by Module** | Specify question quotas for modules within their parent domains. |

See requested, eligible, selected and excluded counts before saving a set. Expand the domain groups, adjust quotas and identify shortfalls without guessing. Allocation respects active filters and history settings, meeting exact custom quotas when a valid selection exists.

**Question diversity:** turn off *Allow similar-answer questions* to avoid redundant questions with equivalent answers and similar concepts. Unrelated questions that happen to share an answer remain eligible. Similarity detection is heuristic and may not identify every paraphrase.

> [!NOTE]
> Built-in exam blueprint presets currently cover AWS CLF-C02 and SAA-C03 in the source. For other exams, use custom domain or module allocations.

### 03 · Exam Simulator

Practice in a focused environment that adapts to your study session.

- Timed or untimed sessions, configurable section timing and marking rules.
- Single-answer and multiple-answer questions, true/false, numerical, fill-in and descriptive responses.
- Pause and resume, question flags and a question navigation map.
- Answer checking and suspected-duplicate marking during practice.
- Scrollable long answers and responsive navigation controls.

### 04 · Results, Analytics & Spaced Review

Turn each attempt into a better-informed study session.

- Review correct, incorrect and unanswered questions.
- Retry missed questions and revisit answer explanations.
- Explore score trends, activity and study progress.
- Review flashcards and missed questions using SM-2 spaced repetition scheduling.
- Export answer histories and back up your study workspace.

![Exam results with score and answer breakdown](docs/screenshots/results.webp)

### 05 · AI, when you want it

Use optional AI assistance to draft questions, explain concepts, suggest grading and fill missing metadata. Generated questions are validated before they can enter your question bank.

| Provider | Connection |
| :--- | :--- |
| **Ollama** | Local OpenAI-compatible endpoint |
| **LM Studio** | Local OpenAI-compatible endpoint |
| **OpenAI** | Provider API |
| **Gemini** | Provider preset |
| **Custom** | OpenAI-compatible API endpoint |

No AI subscription is needed for the core question bank, set builder, simulator or results workflow.

---

## Downloads

<div align="center">

### Choose your platform

[![Latest release](https://img.shields.io/badge/Download-Latest%20release-c5a7f2?style=for-the-badge&logo=github&logoColor=white)](https://github.com/devinty/fancy.ai/releases/latest)

</div>

The published **[v0.2.1 release](https://github.com/devinty/fancy.ai/releases/tag/v0.2.1)** includes these installers:

| Platform | Architecture | Download |
| :--- | :--- | :--- |
| **Linux** | x86-64 | [AppImage](https://github.com/devinty/fancy.ai/releases/download/v0.2.1/fancy.ai-x86_64.AppImage) |
| **Linux** | ARM64 | [AppImage](https://github.com/devinty/fancy.ai/releases/download/v0.2.1/fancy.ai-aarch64.AppImage) |
| **macOS** | Universal 2 · Intel & Apple Silicon | [DMG](https://github.com/devinty/fancy.ai/releases/download/v0.2.1/fancy.ai-macos-universal.dmg) |
| **Windows** | x64 | [MSI](https://github.com/devinty/fancy.ai/releases/download/v0.2.1/fancy.ai-windows-x64.msi) |
| **Windows** | ARM64 | [MSI](https://github.com/devinty/fancy.ai/releases/download/v0.2.1/fancy.ai-windows-arm64.msi) |

[SHA-256 checksums](https://github.com/devinty/fancy.ai/releases/download/v0.2.1/SHA256SUMS) · [All releases](https://github.com/devinty/fancy.ai/releases) · [Binary distribution notes](docs/BINARY-DISTRIBUTION.md)

<details>
<summary><b>Linux installation</b></summary>

<br />

Download the AppImage for your architecture, make it executable and launch it:

```bash
chmod +x fancy.ai-x86_64.AppImage
./fancy.ai-x86_64.AppImage
```

For ARM64, substitute `fancy.ai-aarch64.AppImage`. These bundled AppImages include Qt and require glibc 2.41 or newer. If FUSE is unavailable:

```bash
./fancy.ai-x86_64.AppImage --appimage-extract-and-run
```

Verify the downloaded file against the release checksum in the download folder:

```bash
sha256sum --ignore-missing --check SHA256SUMS
```

</details>

<details>
<summary><b>macOS installation</b></summary>

<br />

Open the Universal 2 DMG and drag **fancy.ai** into Applications. The same package contains Intel and Apple Silicon binaries.

The current CI build is ad hoc signed and not notarized. macOS Gatekeeper may restrict opening it. See the distribution notes for public signing and notarization requirements.

</details>

<details>
<summary><b>Windows installation</b></summary>

<br />

Download and open the MSI for your CPU architecture. The installer deploys the application and adds a Start menu shortcut.

Current CI installers are unsigned; Windows may display a security warning. Verify the installer checksum before installation.

</details>

## Getting started

| Step | Action |
| :---: | :--- |
| **1** | **Choose a workspace.** Use the default local database folder or browse to an existing workspace. |
| **2** | **Import questions.** Bring your own question bank or try the bundled synthetic practice examples. |
| **3** | **Create a set.** Choose filters, allocation, question order, timing and marking rules. |
| **4** | **Start practicing.** Open the Simulator and work through your set. |
| **5** | **Review and improve.** Explore results, retry missed questions and track your progress. |

<details>
<summary><b>Example question bank — JSON</b></summary>

<br />

Save this original example as `questions.json` and import it into fancy.ai:

```json
{
  "exam": "Computer Science Practice",
  "questions": [
    {
      "id": "cs-001",
      "section": "Data Structures",
      "topic": "Queues",
      "prompt": "Which principle describes the ordering of a queue?",
      "choices": ["LIFO", "FIFO", "Random order", "Priority only"],
      "correct": [1],
      "difficulty": "Easy",
      "tags": ["data structures"],
      "explanation": "A standard queue follows first-in, first-out ordering."
    }
  ]
}
```

Choice indices start at zero. For multiple correct choices, supply multiple indices. `section` represents the domain, while `topic` represents its module. Question files support up to 32 MiB; split larger banks into separate imports.

For accepted aliases, response types, nested banks and answer-key formats, see the [complete import reference](docs/import.md).

</details>

## Your data, your control

Core study features run offline. Question banks, notes, sets and attempt histories stay in your selected local database folder.

- Exam review data is stored locally in `reviews.sqlite3` and loaded on demand.
- Use the full backup export to move your library or preserve your progress.
- Switch workspace folders with `--choose-database`.
- Find storage paths and diagnostic information in **Support & reference**.

AI is opt-in. When using AI features, the supplied content is sent to the provider you configure. Local providers can keep this workflow on your machine; remote providers have their own data policies. API keys are held in memory for the current session. Remote custom endpoints require HTTPS; plain HTTP is restricted to loopback addresses.

<details>
<summary><b>Configure an AI provider</b></summary>

<br />

Open **AI** in the toolbar, select your provider, enter the model identifier, and run **Test model**.

| Provider | API base URL / configuration |
| :--- | :--- |
| Ollama | `http://localhost:11434/v1` |
| LM Studio | `http://localhost:1234/v1` |
| OpenAI / Gemini | Select the preset and supply your API key and model identifier. |
| Custom | Enter your OpenAI-compatible endpoint, model and key if required. |

Start your local model server before connecting. For material you do not want sent to an AI provider, use the offline import workflow.

</details>

---

## Built with care

<div align="center">

[![C++](https://img.shields.io/badge/C%2B%2B-00599C?style=flat-square&logo=cplusplus&logoColor=white)](https://isocpp.org/)
[![Qt](https://img.shields.io/badge/Qt%20Quick%20%2F%20QML-41cd52?style=flat-square&logo=qt&logoColor=white)](https://www.qt.io/)
[![JavaScript](https://img.shields.io/badge/JavaScript-f7df1e?style=flat-square&logo=javascript&logoColor=black)](https://developer.mozilla.org/en-US/docs/Web/JavaScript)
[![SQLite](https://img.shields.io/badge/SQLite-003b57?style=flat-square&logo=sqlite&logoColor=white)](https://sqlite.org/)
[![CMake](https://img.shields.io/badge/CMake-064f8c?style=flat-square&logo=cmake&logoColor=white)](https://cmake.org/)

</div>

fancy.ai combines native Qt Quick components with a custom Material 3 Expressive-inspired visual language: rounded surfaces, a floating navigation island, coordinated motion and reusable design tokens. MUI informs component structure and interaction conventions; the application itself is not a React or Electron app.

### Project structure

```text
fancy.ai/
├── assets/             # Icons, fonts and visual assets
├── docs/               # Documentation and screenshots
├── packaging/          # Desktop installation recipes
├── qml/
│   ├── expressive/     # Shared UI components
│   ├── logic/          # Practice, allocation and import logic
│   └── screens/        # Application workspaces
├── scripts/            # Build, packaging and smoke-test scripts
├── src/                # C++ backend and storage
├── tests/              # Regression tests
└── CMakeLists.txt
```

## Build from source

**Requirements:** Qt 6.7 or newer (Quick, Quick Controls, Quick Dialogs, Network and platform plugins), a C++ compiler, SQLite, CMake 3.21 or newer and Ninja.

<details open>
<summary><b>Linux · Arch Linux example</b></summary>

<br />

```bash
sudo pacman -S --needed base-devel cmake ninja sqlite \
  qt6-declarative qt6-imageformats qt6-wayland

git clone https://github.com/devinty/fancy.ai.git
cd fancy.ai

cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build build
ctest --test-dir build --output-on-failure

./build/fancy.ai
```

To install into your local user prefix:

```bash
cmake --install build --prefix ~/.local
```

</details>

See the [desktop packaging workflow](.github/workflows/packages.yml) and [distribution documentation](docs/BINARY-DISTRIBUTION.md) for platform-specific builds and packaging.

### Quality and verification

The regression suite covers startup, the component gallery, study logic, spaced review, exam rules, bulk editing, set allocation and review storage.

The v0.2.1 release completed all eight tests on each of its five platform build jobs, with packaged application smoke checks. See the [release build results](https://github.com/devinty/fancy.ai/actions/runs/48835714590) for details. The live build badge above reflects ongoing workflow status, which may differ from the published release.

| Technical documentation | Description |
| :--- | :--- |
| [Import reference](docs/import.md) | File formats, metadata and question types |
| [Design compliance](docs/MUI-COMPLIANCE.md) | Component conventions and intentional design adaptations |
| [Memory audit](docs/MEMORY-AUDIT.md) | Resource usage and optimization notes |
| [Performance audit](docs/PERFORMANCE-AUDIT.md) | Runtime performance investigation |
| [Binary distribution](docs/BINARY-DISTRIBUTION.md) | Packaging, requirements and distribution considerations |

## Contributing

Suggestions, bug reports and focused pull requests are welcome.

- [Report a bug or request a feature](https://github.com/devinty/fancy.ai/issues/new)
- Include your platform, application version, reproduction steps and screenshots for visual issues.
- Run the tests before submitting code changes.
- Use original synthetic examples, and keep API keys, personal databases, exports and third-party question banks out of commits.

## License

The original application source and bundled demo content are available under the [MIT License](LICENSE). Cascadia Mono and Pixelify Sans retain their respective SIL Open Font Licenses ([Cascadia Mono](assets/fonts/CascadiaMono-OFL.txt) · [Pixelify Sans](assets/fonts/PixelifySans-OFL.txt)). Qt and other dependencies retain their own licenses.

---

<div align="center">

  <img src="assets/icons/fancy.ai-logo.png" width="54" alt="fancy.ai" />

  **Make every practice session count.**

  If fancy.ai helps you study, consider [starring the project](https://github.com/devinty/fancy.ai).

  [Download](https://github.com/devinty/fancy.ai/releases/latest) · [Source](https://github.com/devinty/fancy.ai) · [Issues](https://github.com/devinty/fancy.ai/issues)

</div>
