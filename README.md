# OnDevice AI Studio

**OnDevice AI Studio** is a native macOS SwiftUI showcase demonstrating Apple's on-device AI frameworks running **100% locally on Apple Silicon**—with zero cloud APIs, zero API keys, and zero network traffic.

Built with **FoundationModels**, **Vision**, **NaturalLanguage**, **PDFKit**, and **SwiftUI**, it provides six interactive sandboxes illustrating practical ways macOS apps can combine Apple's on-device language models, computer vision, and vector embeddings.

---

## Features & Interactive Demos

### 1. Overview & Live Model Telemetry
- Inspects live availability for `SystemLanguageModel.default` (e.g., `AFM 3 Core`, `8,192`-token context window, supported locales) and `SystemLanguageModel(useCase: .contentTagging)`.
- Reports `NLEmbedding` sentence/word vector availability and host Apple Silicon hardware specs (`ProcessInfo`).
- Supports one-click model weight prewarming (`LanguageModelSession.prewarm()`) to reduce first-token latency.

### 2. Streaming Chat & Autonomous Swift Tool Calling
- Streams multi-turn responses via `LanguageModelSession.streamResponse(to:options:)` with live input, cached, and output token counts plus tokens/sec throughput.
- Attaches toggleable native Swift `Tool` implementations that the on-device LLM autonomously invokes when needed:
  - `MacSystemInfoTool` (`getMacSystemInfo`): reads live CPU core count, unified memory, macOS version, thermal state, low-power mode, and free disk space.
  - `CurrentDateTimeTool` (`getCurrentDateTime`): resolves exact local date, time, timezone, and day offsets.
  - `LocalMathTool` (`evaluateMath`): safely evaluates arithmetic expressions (`+`, `-`, `*`, `/`, `^`, parentheses, `sqrt(...)`) via a recursive-descent parser.

### 3. Structured `@Generable` Output
- Uses Apple's `@Generable` and `@Guide` macros for constrained decoding directly into strongly-typed Swift structs—no fragile JSON string parsing or regexes.
- Streams partial snapshots (`PartiallyGenerated`) into native SwiftUI cards alongside a live raw JSON inspector across three schemas:
  - **Meeting Action Plan** (`MeetingActionPlan`: title, executive summary, key decisions, action items with owners & `UrgencyLevel` enum).
  - **Review Sentiment** (`ReviewInsights`: subject, `SentimentLabel` enum, clamped `1...5` rating, pros, cons, tags).
  - **Recipe Card** (`StructuredRecipe`: dish name, prep minutes, servings, ingredients, sequential steps).

### 4. Content Tagging & NaturalLanguage Analysis
- Compares two complementary on-device NLP engines side-by-side:
  - **NaturalLanguage framework**: instant language identification + confidence (`NLLanguageRecognizer`), word/sentence counts (`NLTokenizer`), and Named Entity Recognition (`NLTagger` for People, Places, and Organizations).
  - **FoundationModels ContentTagging**: invokes `SystemLanguageModel(useCase: .contentTagging)` to extract primary category, tone, semantic tags, and key entities.

### 5. Vision OCR + Document Analyzer
- Drag-and-drop any image (PNG, JPEG, HEIC, TIFF) or PDF—or generate a built-in sample receipt or whiteboard image in one click.
- Extracts text lines and per-line confidence scores on the Neural Engine using `VNRecognizeTextRequest` (`.accurate` recognition level with language correction).
- Pipes the OCR text directly into `FoundationModels` for structured `DocumentAnalysis` and interactive follow-up Q&A grounded in the scanned document.

### 6. Semantic Search & Offline RAG
- Embeds a local knowledge base of notes using `NLEmbedding.sentenceEmbedding(for: .english)` and ranks results in real time via cosine similarity.
- Supports adding custom notes at runtime and clicking **Answer with Offline RAG** to synthesize a cited answer from the top 3 matching local notes using `LanguageModelSession`.

---

## Project Structure

```text
OnDeviceAIShowcase/
├── Package.swift                                      # Swift Package Manager manifest (macOS 26.0+)
├── build_mac_app.sh                                   # Standalone CLI build, icon, & codesign script
├── Scripts/
│   └── make_icon.swift                                # Programmatic CoreGraphics .icns generator
├── Sources/
│   └── OnDeviceAIStudio/
│       ├── App/
│       │   └── OnDeviceAIStudioApp.swift              # App entry point & NSApplicationDelegate
│       ├── Models/
│       │   └── ShowcaseModels.swift                   # @Generable schemas & UI state models
│       ├── Services/
│       │   ├── AppleTools.swift                       # FoundationModels Tool conformance & math parser
│       │   ├── OnDeviceAIService.swift                # Core coordinator for LLM, Vision, & NLP
│       │   └── SampleContent.swift                    # Built-in prompts, notes, & offscreen sample images
│       └── Views/
│           ├── ContentView.swift                      # NavigationSplitView & sidebar status
│           ├── OverviewView.swift                     # Model telemetry & demo launcher
│           ├── AgentChatView.swift                    # Streaming chat & tool-call trace UI
│           ├── StructuredOutputView.swift             # @Generable cards & live JSON inspector
│           ├── TaggingNLPView.swift                   # NaturalLanguage + ContentTagging comparison
│           ├── VisionLLMView.swift                    # Vision OCR dropzone + DocumentAnalysis Q&A
│           └── SemanticSearchView.swift               # NLEmbedding vector search & offline RAG
├── .gitignore
└── README.md
```

---

## Requirements

- **Hardware:** Apple Silicon Mac (M1 or newer)
- **OS:** macOS 26.0 (Tahoe) or newer with **Apple Intelligence** enabled in System Settings
- **Toolchain:** Xcode 26+ / Swift 6.2+ (tested on macOS 27.2.1 with Swift 6.4.2)

---

## Building & Running

### Option 1: Standalone `.app` Bundle via Terminal
```bash
chmod +x build_mac_app.sh
./build_mac_app.sh
open OnDeviceAIStudio.app
```
This script generates `OnDeviceAIStudio.icns`, compiles all Swift sources into an optimized release binary, writes `Info.plist` and `PkgInfo`, and ad-hoc signs `OnDeviceAIStudio.app`.

### Option 2: Open in Xcode
Open `Package.swift` directly in Xcode and run the `OnDeviceAIStudio` scheme targeting **My Mac**.

---

## Privacy

All inference, embeddings, OCR, and tool execution run locally on-device using Apple system frameworks (`FoundationModels`, `Vision`, `NaturalLanguage`). No prompts, documents, or telemetry leave your Mac.
