import Foundation
import FoundationModels

// MARK: - Navigation Sections

enum DemoSection: String, CaseIterable, Identifiable {
    case overview = "Overview & Telemetry"
    case agentChat = "Chat & Tool Calling"
    case structuredOutput = "Structured @Generable"
    case taggingNLP = "Content Tagging & NLP"
    case visionLLM = "Vision OCR + LLM"
    case semanticSearch = "Semantic Search & RAG"

    var id: String { rawValue }

    var subtitle: String {
        switch self {
        case .overview: "Live Apple Silicon models & availability"
        case .agentChat: "Streaming LLM + autonomous Swift tools"
        case .structuredOutput: "Type-safe constrained Swift decoding"
        case .taggingNLP: "ContentTagging adapter + NaturalLanguage"
        case .visionLLM: "On-device OCR piped into FoundationModels"
        case .semanticSearch: "NLEmbedding vectors + offline RAG"
        }
    }

    var systemImage: String {
        switch self {
        case .overview: "cpu"
        case .agentChat: "bubble.left.and.text.bubble.right"
        case .structuredOutput: "square.stack.3d.up"
        case .taggingNLP: "tag"
        case .visionLLM: "doc.text.viewfinder"
        case .semanticSearch: "magnifyingglass.circle"
        }
    }

    var badgeText: String {
        switch self {
        case .overview: "System"
        case .agentChat: "Tools"
        case .structuredOutput: "Schema"
        case .taggingNLP: "NLP"
        case .visionLLM: "Vision"
        case .semanticSearch: "RAG"
        }
    }
}

// MARK: - @Generable Structured Output Models

@Generable(description: "Urgency classification for follow-up actions")
enum UrgencyLevel: String, CaseIterable {
    case low
    case medium
    case high
    case critical
}

@Generable(description: "A single actionable task extracted from notes or meetings")
struct ActionItem {
    @Guide(description: "Concise imperative task title")
    var task: String

    @Guide(description: "Person or team responsible, or 'Unassigned' if unclear")
    var owner: String

    @Guide(description: "Priority level of this action item")
    var urgency: UrgencyLevel
}

@Generable(description: "Structured summary and action plan extracted from meeting notes")
struct MeetingActionPlan {
    @Guide(description: "Short descriptive meeting title")
    var title: String

    @Guide(description: "Two to three sentence executive summary")
    var executiveSummary: String

    @Guide(description: "Key decisions reached during the meeting", .maximumCount(5))
    var keyDecisions: [String]

    @Guide(description: "Concrete follow-up action items", .maximumCount(6))
    var actionItems: [ActionItem]

    @Guide(description: "Overall urgency of the project or follow-up")
    var overallUrgency: UrgencyLevel
}

@Generable(description: "Overall sentiment classification")
enum SentimentLabel: String, CaseIterable {
    case positive
    case mixed
    case negative
}

@Generable(description: "Structured product or app review analysis")
struct ReviewInsights {
    @Guide(description: "Name of the product, service, or topic being reviewed")
    var subject: String

    @Guide(description: "Overall sentiment of the review")
    var sentiment: SentimentLabel

    @Guide(description: "Estimated rating from 1 to 5 stars", .range(1...5))
    var ratingOutOfFive: Int

    @Guide(description: "Positive highlights praised by the author", .maximumCount(4))
    var pros: [String]

    @Guide(description: "Pain points or areas to improve", .maximumCount(4))
    var cons: [String]

    @Guide(description: "Short topic tags describing the review", .count(3))
    var tags: [String]
}

@Generable(description: "Structured recipe card extracted from informal text")
struct StructuredRecipe {
    @Guide(description: "Name of the dish")
    var dishName: String

    @Guide(description: "Estimated total preparation and cooking time in minutes", .range(1...480))
    var totalMinutes: Int

    @Guide(description: "Estimated number of servings", .range(1...16))
    var servings: Int

    @Guide(description: "List of ingredients with quantities", .maximumCount(12))
    var ingredients: [String]

    @Guide(description: "Clear sequential cooking instructions", .maximumCount(8))
    var steps: [String]
}

@Generable(description: "Structured content tagging analysis from Apple's specialized tagging model")
struct ContentTaggingResult {
    @Guide(description: "Single broad category such as Technology, Finance, Travel, Work, or Personal")
    var primaryCategory: String

    @Guide(description: "Three to five concise lowercase topic tags", .count(4))
    var topics: [String]

    @Guide(description: "Overall tone such as informative, urgent, enthusiastic, or analytical")
    var tone: String

    @Guide(description: "Key people, products, or organizations mentioned", .maximumCount(6))
    var keyEntities: [String]
}

@Generable(description: "Structured extraction of an OCR-scanned document or screenshot")
struct DocumentAnalysis {
    @Guide(description: "Document type such as Receipt, Invoice, Whiteboard, Code Screenshot, Article, or Note")
    var documentType: String

    @Guide(description: "Short headline summarizing what this document is about")
    var headline: String

    @Guide(description: "Concise plain-English summary of the document contents")
    var summary: String

    @Guide(description: "Important amounts, dates, codes, or facts found in the text", .maximumCount(6))
    var keyFacts: [String]

    @Guide(description: "Suggested next actions based on the document", .maximumCount(4))
    var suggestedActions: [String]
}

// MARK: - UI Models

enum StructuredPresetKind: String, CaseIterable, Identifiable {
    case meeting = "Meeting Action Plan"
    case review = "Review Sentiment"
    case recipe = "Recipe Card"

    var id: String { rawValue }

    var description: String {
        switch self {
        case .meeting: "Extracts decisions, owners, and urgency enums from messy notes."
        case .review: "Classifies sentiment, clamps score 1...5, and separates pros/cons."
        case .recipe: "Turns casual cooking prose into typed minutes, servings, and steps."
        }
    }
}

struct ChatMessage: Identifiable, Equatable {
    enum Role: Equatable {
        case user
        case assistant
        case systemNotice
    }

    let id: UUID
    let role: Role
    var text: String
    var toolCalls: [ToolCallLogEntry]
    var tokenSummary: String?
    var durationSeconds: Double?
    let timestamp: Date

    init(
        id: UUID = UUID(),
        role: Role,
        text: String,
        toolCalls: [ToolCallLogEntry] = [],
        tokenSummary: String? = nil,
        durationSeconds: Double? = nil,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.role = role
        self.text = text
        self.toolCalls = toolCalls
        self.tokenSummary = tokenSummary
        self.durationSeconds = durationSeconds
        self.timestamp = timestamp
    }
}

struct ToolCallLogEntry: Identifiable, Equatable {
    let id: UUID
    let toolName: String
    let argumentsSummary: String
    let resultSummary: String
    let timestamp: Date

    init(
        id: UUID = UUID(),
        toolName: String,
        argumentsSummary: String,
        resultSummary: String,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.toolName = toolName
        self.argumentsSummary = argumentsSummary
        self.resultSummary = resultSummary
        self.timestamp = timestamp
    }
}

struct NLPEntityItem: Identifiable, Equatable {
    let id = UUID()
    let text: String
    let category: String
}

struct OCRLineItem: Identifiable, Equatable {
    let id = UUID()
    let text: String
    let confidence: Float
}

struct KnowledgeNote: Identifiable, Equatable {
    let id: UUID
    var title: String
    var body: String
    var category: String

    init(id: UUID = UUID(), title: String, body: String, category: String) {
        self.id = id
        self.title = title
        self.body = body
        self.category = category
    }
}

struct SemanticSearchMatch: Identifiable, Equatable {
    let id: UUID
    let note: KnowledgeNote
    let similarity: Double
}
