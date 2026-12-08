import AppKit
import Foundation
import FoundationModels
import NaturalLanguage
import Observation
import PDFKit
import Vision

@Observable
@MainActor
final class OnDeviceAIService {
    // MARK: - Model & Hardware Status
    var defaultModelStatus: String = "Checking..."
    var isDefaultModelAvailable: Bool = false
    var taggingModelStatus: String = "Checking..."
    var isTaggingModelAvailable: Bool = false
    var modelVariantName: String = "Unknown"
    var contextWindowSize: Int = 4096
    var supportedLanguageCount: Int = 0
    var sentenceEmbeddingAvailable: Bool = false
    var wordEmbeddingAvailable: Bool = false
    var prewarmState: String = "Not prewarmed yet"
    var lastError: String?

    // MARK: - Chat & Tool Calling State
    var chatMessages: [ChatMessage] = [
        ChatMessage(
            role: .systemNotice,
            text: "Running 100% locally via Apple FoundationModels. Enable Swift tools below and ask about your Mac, dates, math, or general topics."
        )
    ]
    var isChatGenerating: Bool = false
    var enableMacInfoTool: Bool = true
    var enableDateTimeTool: Bool = true
    var enableMathTool: Bool = true
    var chatTemperature: Double = 0.6
    var activeToolLogs: [ToolCallLogEntry] = []

    private var chatSession: LanguageModelSession?
    private let toolRecorder = ToolCallRecorder()

    // MARK: - Structured Output State
    var selectedPreset: StructuredPresetKind = .meeting
    var structuredInputText: String = SampleContent.meetingSample
    var isStructuredGenerating: Bool = false
    var partialMeetingPlan: MeetingActionPlan.PartiallyGenerated?
    var partialReviewInsights: ReviewInsights.PartiallyGenerated?
    var partialRecipe: StructuredRecipe.PartiallyGenerated?
    var structuredRawJSON: String = ""
    var structuredLatencyText: String = ""

    // MARK: - Content Tagging & NLP State
    var nlpInputText: String = SampleContent.nlpSamples[0].text
    var isAnalyzingNLP: Bool = false
    var detectedLanguageName: String = ""
    var languageConfidence: Double = 0
    var wordCount: Int = 0
    var sentenceCount: Int = 0
    var nlEntities: [NLPEntityItem] = []
    var taggingResult: ContentTaggingResult.PartiallyGenerated?
    var taggingRawJSON: String = ""

    // MARK: - Vision OCR + LLM State
    var selectedImage: NSImage?
    var ocrLines: [OCRLineItem] = []
    var ocrFullText: String = ""
    var isRunningVisionOCR: Bool = false
    var isAnalyzingDocument: Bool = false
    var documentAnalysis: DocumentAnalysis.PartiallyGenerated?
    var documentQuestion: String = ""
    var documentAnswer: String = ""
    var isAnsweringDocumentQA: Bool = false

    // MARK: - Semantic Search & Offline RAG State
    var knowledgeNotes: [KnowledgeNote] = SampleContent.defaultKnowledgeNotes
    var searchQuery: String = "How does this app keep my data private offline?"
    var searchMatches: [SemanticSearchMatch] = []
    var ragAnswer: String = ""
    var isRunningRAG: Bool = false

    init() {
        toolRecorder.onEntry = { [weak self] entry in
            Task { @MainActor [weak self] in
                self?.activeToolLogs.append(entry)
            }
        }
        refreshAvailability()
        runSemanticSearch()
    }

    // MARK: - Availability & Prewarm

    func refreshAvailability() {
        let model = SystemLanguageModel.default
        switch model.availability {
        case .available:
            isDefaultModelAvailable = true
            defaultModelStatus = "Available (On-Device)"
        case .unavailable(let reason):
            isDefaultModelAvailable = false
            defaultModelStatus = Self.describeUnavailableReason(reason)
        }

        contextWindowSize = model.contextSize
        if #available(macOS 27.0, *) {
            modelVariantName = model.variant.displayName
        } else {
            modelVariantName = "Apple Foundation Model"
        }
        supportedLanguageCount = model.supportedLanguages.count

        let taggingModel = SystemLanguageModel(useCase: .contentTagging)
        switch taggingModel.availability {
        case .available:
            isTaggingModelAvailable = true
            taggingModelStatus = "Available (ContentTagging)"
        case .unavailable(let reason):
            isTaggingModelAvailable = false
            taggingModelStatus = Self.describeUnavailableReason(reason)
        }

        sentenceEmbeddingAvailable = NLEmbedding.sentenceEmbedding(for: .english) != nil
        wordEmbeddingAvailable = NLEmbedding.wordEmbedding(for: .english) != nil
    }

    func prewarmDefaultModel() {
        guard isDefaultModelAvailable else {
            prewarmState = "Model unavailable: \(defaultModelStatus)"
            return
        }
        let session = buildChatSession()
        session.prewarm()
        chatSession = session
        prewarmState = "Prewarmed \(modelVariantName) (\(contextWindowSize) token ctx)"
    }

    private static func describeUnavailableReason(_ reason: SystemLanguageModel.Availability.UnavailableReason) -> String {
        switch reason {
        case .deviceNotEligible:
            return "Device not eligible for Apple Intelligence"
        case .appleIntelligenceNotEnabled:
            return "Apple Intelligence is disabled in System Settings"
        case .modelNotReady:
            return "Model assets still downloading / preparing"
        @unknown default:
            return "Unavailable"
        }
    }

    // MARK: - Chat & Tool Calling

    private func currentEnabledTools() -> [any Tool] {
        var tools: [any Tool] = []
        if enableMacInfoTool { tools.append(MacSystemInfoTool(recorder: toolRecorder)) }
        if enableDateTimeTool { tools.append(CurrentDateTimeTool(recorder: toolRecorder)) }
        if enableMathTool { tools.append(LocalMathTool(recorder: toolRecorder)) }
        return tools
    }

    private func buildChatSession() -> LanguageModelSession {
        let tools = currentEnabledTools()
        let toolHint = tools.isEmpty
            ? "No tools are currently attached."
            : "Use the attached tools whenever the user asks for live Mac hardware/disk info, current or relative dates, or arithmetic calculations."
        return LanguageModelSession(
            model: .default,
            tools: tools,
            instructions: """
            You are OnDevice AI Studio, a concise, accurate, helpful macOS assistant running 100% locally on Apple Silicon via Apple FoundationModels.
            \(toolHint)
            Keep formatting clean and easy to scan.
            """
        )
    }

    func resetChatSession() {
        chatSession = nil
        activeToolLogs.removeAll()
        chatMessages = [
            ChatMessage(
                role: .systemNotice,
                text: "Started a fresh on-device session. Tool configuration changes take effect immediately."
            )
        ]
    }

    func rebuildSessionForToolChange() {
        // Rebuilding ensures updated tool list is bound to the active session.
        chatSession = buildChatSession()
    }

    func sendChatMessage(_ promptText: String) async {
        let trimmed = promptText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isChatGenerating else { return }
        guard isDefaultModelAvailable else {
            chatMessages.append(ChatMessage(role: .systemNotice, text: "Cannot generate: \(defaultModelStatus)"))
            return
        }

        lastError = nil
        isChatGenerating = true
        _ = toolRecorder.drain()
        activeToolLogs.removeAll()

        chatMessages.append(ChatMessage(role: .user, text: trimmed))
        let assistantID = UUID()
        chatMessages.append(ChatMessage(id: assistantID, role: .assistant, text: ""))

        let session = chatSession ?? buildChatSession()
        chatSession = session

        let options = GenerationOptions(temperature: chatTemperature)
        let startedAt = ContinuousClock.now

        do {
            let stream = session.streamResponse(to: trimmed, options: options)
            var inputTokens = 0
            var cachedTokens = 0
            var outputTokens = 0
            var hasUsage = false
            for try await snapshot in stream {
                if #available(macOS 27.0, *) {
                    inputTokens = snapshot.usage.input.totalTokenCount
                    cachedTokens = snapshot.usage.input.cachedTokenCount
                    outputTokens = snapshot.usage.output.totalTokenCount
                    hasUsage = true
                }
                if let idx = chatMessages.firstIndex(where: { $0.id == assistantID }) {
                    chatMessages[idx].text = snapshot.content
                    chatMessages[idx].toolCalls = activeToolLogs
                }
            }
            let elapsed = ContinuousClock.now - startedAt
            let seconds = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18

            if let idx = chatMessages.firstIndex(where: { $0.id == assistantID }) {
                chatMessages[idx].toolCalls = activeToolLogs
                chatMessages[idx].durationSeconds = seconds
                if hasUsage {
                    let rate = seconds > 0.05 ? Double(outputTokens) / seconds : 0
                    chatMessages[idx].tokenSummary = String(
                        format: "In: %d (cached %d) • Out: %d tok • %.1f tok/s",
                        inputTokens,
                        cachedTokens,
                        outputTokens,
                        rate
                    )
                }
            }
        } catch {
            if let idx = chatMessages.firstIndex(where: { $0.id == assistantID }) {
                if chatMessages[idx].text.isEmpty {
                    chatMessages[idx].text = "Error: \(error.localizedDescription)"
                } else {
                    chatMessages[idx].text += "\n\n[Interrupted: \(error.localizedDescription)]"
                }
            }
            lastError = error.localizedDescription
        }

        isChatGenerating = false
    }

    // MARK: - Structured @Generable Output

    func selectStructuredPreset(_ preset: StructuredPresetKind) {
        selectedPreset = preset
        partialMeetingPlan = nil
        partialReviewInsights = nil
        partialRecipe = nil
        structuredRawJSON = ""
        structuredLatencyText = ""

        switch preset {
        case .meeting: structuredInputText = SampleContent.meetingSample
        case .review: structuredInputText = SampleContent.reviewSample
        case .recipe: structuredInputText = SampleContent.recipeSample
        }
    }

    func generateStructuredOutput() async {
        let input = structuredInputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty, !isStructuredGenerating else { return }
        guard isDefaultModelAvailable else {
            lastError = defaultModelStatus
            return
        }

        lastError = nil
        isStructuredGenerating = true
        partialMeetingPlan = nil
        partialReviewInsights = nil
        partialRecipe = nil
        structuredRawJSON = ""
        structuredLatencyText = "Streaming..."

        let session = LanguageModelSession(
            model: .default,
            instructions: "Extract clean, accurate structured information strictly grounded in the user's text."
        )
        let startedAt = ContinuousClock.now

        do {
            switch selectedPreset {
            case .meeting:
                let stream = session.streamResponse(
                    to: "Extract a structured meeting action plan from these notes:\n\n\(input)",
                    generating: MeetingActionPlan.self
                )
                for try await snapshot in stream {
                    partialMeetingPlan = snapshot.content
                    structuredRawJSON = snapshot.rawContent.jsonString
                }

            case .review:
                let stream = session.streamResponse(
                    to: "Analyze this review into structured sentiment, rating, pros, cons, and tags:\n\n\(input)",
                    generating: ReviewInsights.self
                )
                for try await snapshot in stream {
                    partialReviewInsights = snapshot.content
                    structuredRawJSON = snapshot.rawContent.jsonString
                }

            case .recipe:
                let stream = session.streamResponse(
                    to: "Convert this text into a clean structured recipe card:\n\n\(input)",
                    generating: StructuredRecipe.self
                )
                for try await snapshot in stream {
                    partialRecipe = snapshot.content
                    structuredRawJSON = snapshot.rawContent.jsonString
                }
            }

            let elapsed = ContinuousClock.now - startedAt
            let seconds = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18
            structuredLatencyText = String(format: "Completed in %.2fs (on-device)", seconds)
        } catch {
            structuredLatencyText = "Failed: \(error.localizedDescription)"
            lastError = error.localizedDescription
        }

        isStructuredGenerating = false
    }

    // MARK: - Content Tagging & NaturalLanguage Analysis

    func analyzeContentAndNLP() async {
        let text = nlpInputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isAnalyzingNLP else { return }

        lastError = nil
        isAnalyzingNLP = true
        taggingResult = nil
        taggingRawJSON = ""

        // 1. Instant local NaturalLanguage framework pass (microseconds!)
        runNaturalLanguagePass(on: text)

        // 2. Specialized Apple ContentTagging model pass
        guard isTaggingModelAvailable else {
            taggingRawJSON = "ContentTagging model unavailable: \(taggingModelStatus)"
            isAnalyzingNLP = false
            return
        }

        let taggingModel = SystemLanguageModel(useCase: .contentTagging)
        let session = LanguageModelSession(
            model: taggingModel,
            instructions: "Classify the text's category, topics, tone, and key named entities."
        )

        do {
            let stream = session.streamResponse(
                to: text,
                generating: ContentTaggingResult.self
            )
            for try await snapshot in stream {
                taggingResult = snapshot.content
                taggingRawJSON = snapshot.rawContent.jsonString
            }
        } catch {
            taggingRawJSON = "Error: \(error.localizedDescription)"
            lastError = error.localizedDescription
        }

        isAnalyzingNLP = false
    }

    private func runNaturalLanguagePass(on text: String) {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        if let dominant = recognizer.dominantLanguage {
            let hypotheses = recognizer.languageHypotheses(withMaximum: 1)
            languageConfidence = hypotheses[dominant] ?? 0
            detectedLanguageName = Locale.current.localizedString(forLanguageCode: dominant.rawValue) ?? dominant.rawValue
        } else {
            detectedLanguageName = "Unknown"
            languageConfidence = 0
        }

        let wordTokenizer = NLTokenizer(unit: .word)
        wordTokenizer.string = text
        var wCount = 0
        wordTokenizer.enumerateTokens(in: text.startIndex..<text.endIndex) { _, _ in
            wCount += 1
            return true
        }
        wordCount = wCount

        let sentenceTokenizer = NLTokenizer(unit: .sentence)
        sentenceTokenizer.string = text
        var sCount = 0
        sentenceTokenizer.enumerateTokens(in: text.startIndex..<text.endIndex) { _, _ in
            sCount += 1
            return true
        }
        sentenceCount = sCount

        let tagger = NLTagger(tagSchemes: [.nameType])
        tagger.string = text
        let options: NLTagger.Options = [.omitPunctuation, .omitWhitespace, .joinNames]
        var entities: [NLPEntityItem] = []
        var seen = Set<String>()

        tagger.enumerateTags(in: text.startIndex..<text.endIndex, unit: .word, scheme: .nameType, options: options) { tag, range in
            guard let tag else { return true }
            let category: String? = switch tag {
            case .personalName: "Person"
            case .placeName: "Place"
            case .organizationName: "Organization"
            default: nil
            }
            if let category {
                let token = String(text[range]).trimmingCharacters(in: .whitespacesAndNewlines)
                let key = "\(category):\(token)"
                if !token.isEmpty && !seen.contains(key) {
                    seen.insert(key)
                    entities.append(NLPEntityItem(text: token, category: category))
                }
            }
            return true
        }
        nlEntities = entities
    }

    // MARK: - Vision OCR + FoundationModels Document Analyzer

    func loadImageFromURL(_ url: URL) async {
        lastError = nil
        if url.pathExtension.lowercased() == "pdf" {
            if let pdfDoc = PDFDocument(url: url), let page = pdfDoc.page(at: 0) {
                let pageRect = page.bounds(for: .mediaBox)
                let scale: CGFloat = 2.0
                let width = max(1, Int(pageRect.width * scale))
                let height = max(1, Int(pageRect.height * scale))
                let rep = NSBitmapImageRep(
                    bitmapDataPlanes: nil,
                    pixelsWide: width,
                    pixelsHigh: height,
                    bitsPerSample: 8,
                    samplesPerPixel: 4,
                    hasAlpha: true,
                    isPlanar: false,
                    colorSpaceName: .deviceRGB,
                    bytesPerRow: 0,
                    bitsPerPixel: 0
                )!
                NSGraphicsContext.saveGraphicsState()
                if let nsCtx = NSGraphicsContext(bitmapImageRep: rep) {
                    NSGraphicsContext.current = nsCtx
                    NSColor.white.setFill()
                    NSBezierPath(rect: NSRect(x: 0, y: 0, width: width, height: height)).fill()
                    nsCtx.cgContext.scaleBy(x: scale, y: scale)
                    page.draw(with: .mediaBox, to: nsCtx.cgContext)
                }
                NSGraphicsContext.restoreGraphicsState()
                let image = NSImage(size: NSSize(width: width, height: height))
                image.addRepresentation(rep)
                await processImageWithVisionAndLLM(image)
            } else {
                lastError = "Could not render PDF page."
            }
            return
        }

        if let image = NSImage(contentsOf: url) {
            await processImageWithVisionAndLLM(image)
        } else {
            lastError = "Could not open image file."
        }
    }

    func processImageWithVisionAndLLM(_ image: NSImage) async {
        selectedImage = image
        ocrLines = []
        ocrFullText = ""
        documentAnalysis = nil
        documentAnswer = ""
        isRunningVisionOCR = true

        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            isRunningVisionOCR = false
            lastError = "Failed to extract CGImage for Vision OCR."
            return
        }

        do {
            let lines = try await Self.recognizeText(in: cgImage)
            ocrLines = lines
            ocrFullText = lines.map(\.text).joined(separator: "\n")
            isRunningVisionOCR = false

            if !ocrFullText.isEmpty && isDefaultModelAvailable {
                await analyzeOCRTextWithLLM()
            }
        } catch {
            isRunningVisionOCR = false
            lastError = "Vision OCR error: \(error.localizedDescription)"
        }
    }

    private nonisolated static func recognizeText(in cgImage: CGImage) async throws -> [OCRLineItem] {
        try await Task.detached(priority: .userInitiated) {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            try handler.perform([request])

            let observations = request.results ?? []
            return observations.compactMap { obs in
                guard let candidate = obs.topCandidates(1).first else { return nil }
                return OCRLineItem(text: candidate.string, confidence: candidate.confidence)
            }
        }.value
    }

    func analyzeOCRTextWithLLM() async {
        let text = ocrFullText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isAnalyzingDocument, isDefaultModelAvailable else { return }

        isAnalyzingDocument = true
        documentAnalysis = nil

        let session = LanguageModelSession(
            model: .default,
            instructions: "Analyze OCR-extracted text from an image or document. Be factual and quote exact numbers/dates when present."
        )

        do {
            let stream = session.streamResponse(
                to: "Analyze this OCR-extracted document text:\n\n\(text)",
                generating: DocumentAnalysis.self
            )
            for try await snapshot in stream {
                documentAnalysis = snapshot.content
            }
        } catch {
            lastError = error.localizedDescription
        }

        isAnalyzingDocument = false
    }

    func askAboutDocument() async {
        let question = documentQuestion.trimmingCharacters(in: .whitespacesAndNewlines)
        let text = ocrFullText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !text.isEmpty, !isAnsweringDocumentQA, isDefaultModelAvailable else { return }

        isAnsweringDocumentQA = true
        documentAnswer = ""

        let session = LanguageModelSession(
            model: .default,
            instructions: "Answer the user's question strictly using the provided OCR document text. If the text doesn't contain the answer, say so clearly."
        )

        do {
            let stream = session.streamResponse(
                to: "Document Text:\n\(text)\n\nQuestion: \(question)"
            )
            for try await snapshot in stream {
                documentAnswer = snapshot.content
            }
        } catch {
            documentAnswer = "Error: \(error.localizedDescription)"
        }

        isAnsweringDocumentQA = false
    }

    // MARK: - Semantic Search & Offline RAG

    func runSemanticSearch() {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else {
            searchMatches = knowledgeNotes.map { SemanticSearchMatch(id: $0.id, note: $0, similarity: 0) }
            return
        }

        if let embedding = NLEmbedding.sentenceEmbedding(for: .english),
           let queryVec = embedding.vector(for: query) {
            let ranked = knowledgeNotes.map { note -> SemanticSearchMatch in
                let docText = "\(note.title). \(note.body)"
                let sim: Double
                if let docVec = embedding.vector(for: docText) {
                    sim = max(0, Self.cosineSimilarity(queryVec, docVec))
                } else {
                    sim = 0
                }
                return SemanticSearchMatch(id: note.id, note: note, similarity: sim)
            }
            .sorted { $0.similarity > $1.similarity }
            searchMatches = ranked
        } else {
            // Keyword overlap fallback if sentence embedding asset is absent
            let queryTerms = Set(query.lowercased().split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init))
            searchMatches = knowledgeNotes.map { note in
                let docTerms = Set("\(note.title) \(note.body)".lowercased().split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init))
                let overlap = queryTerms.isEmpty ? 0.0 : Double(queryTerms.intersection(docTerms).count) / Double(queryTerms.count)
                return SemanticSearchMatch(id: note.id, note: note, similarity: overlap)
            }
            .sorted { $0.similarity > $1.similarity }
        }
    }

    func addKnowledgeNote(title: String, category: String, body: String) {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanBody = body.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty, !cleanBody.isEmpty else { return }
        knowledgeNotes.insert(
            KnowledgeNote(
                title: cleanTitle,
                body: cleanBody,
                category: category.isEmpty ? "Custom" : category
            ),
            at: 0
        )
        runSemanticSearch()
    }

    func synthesizeOfflineRAGAnswer() async {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty, !isRunningRAG, isDefaultModelAvailable else { return }

        runSemanticSearch()
        let topNotes = Array(searchMatches.prefix(3))
        let contextBlock = topNotes.enumerated().map { idx, match in
            "[\(idx + 1)] \(match.note.title) (Similarity: \(String(format: "%.2f", match.similarity)))\n\(match.note.body)"
        }.joined(separator: "\n\n")

        isRunningRAG = true
        ragAnswer = ""

        let session = LanguageModelSession(
            model: .default,
            instructions: "Answer the user's question concisely using ONLY the retrieved local notes below. Cite note titles or [1], [2] inline."
        )

        do {
            let stream = session.streamResponse(
                to: "Retrieved Local Notes:\n\(contextBlock)\n\nUser Question: \(query)"
            )
            for try await snapshot in stream {
                ragAnswer = snapshot.content
            }
        } catch {
            ragAnswer = "Error: \(error.localizedDescription)"
        }

        isRunningRAG = false
    }

    private static func cosineSimilarity(_ a: [Double], _ b: [Double]) -> Double {
        guard a.count == b.count, !a.isEmpty else { return 0 }
        var dot = 0.0
        var magA = 0.0
        var magB = 0.0
        for i in a.indices {
            dot += a[i] * b[i]
            magA += a[i] * a[i]
            magB += b[i] * b[i]
        }
        let denom = sqrt(magA) * sqrt(magB)
        return denom > 0 ? dot / denom : 0
    }
}
