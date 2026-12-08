import SwiftUI

struct TaggingNLPView: View {
    @Bindable var service: OnDeviceAIService

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    inputCard
                    HStack(alignment: .top, spacing: 16) {
                        naturalLanguageCard
                        contentTaggingCard
                    }
                }
                .padding(24)
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var headerBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Content Tagging & NaturalLanguage Analysis")
                    .font(.headline)
                Text("Compares classic NaturalLanguage NER/language ID with Apple's specialized ContentTagging model.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            HStack(spacing: 8) {
                ForEach(SampleContent.nlpSamples, id: \.title) { sample in
                    Button(sample.title) {
                        service.nlpInputText = sample.text
                        Task { await service.analyzeContentAndNLP() }
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(service.isAnalyzingNLP)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private var inputCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Source Text")
                .font(.subheadline.weight(.semibold))
            TextEditor(text: $service.nlpInputText)
                .font(.body)
                .frame(height: 110)
                .padding(8)
                .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                )

            Button {
                Task { await service.analyzeContentAndNLP() }
            } label: {
                if service.isAnalyzingNLP {
                    Label("Analyzing with NLP + ContentTagging...", systemImage: "sparkles")
                } else {
                    Label("Analyze On-Device", systemImage: "tag.fill")
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(service.isAnalyzingNLP || service.nlpInputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }

    private var naturalLanguageCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "text.magnifyingglass")
                    .foregroundStyle(.purple)
                Text("NaturalLanguage Framework")
                    .font(.headline)
                Spacer()
                Text("Instant")
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.purple.opacity(0.15), in: Capsule())
                    .foregroundStyle(.purple)
            }

            if service.detectedLanguageName.isEmpty {
                Text("Run analysis to inspect language ID, token counts, and named entities (People, Places, Organizations).")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                HStack(spacing: 12) {
                    statChip(label: "Language", value: "\(service.detectedLanguageName) (\(Int(service.languageConfidence * 100))%)")
                    statChip(label: "Words", value: "\(service.wordCount)")
                    statChip(label: "Sentences", value: "\(service.sentenceCount)")
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Named Entities (NLTagger)")
                        .font(.subheadline.weight(.semibold))
                    if service.nlEntities.isEmpty {
                        Text("No named entities detected.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        FlowTagsView(items: service.nlEntities.map { "\($0.text) • \($0.category)" }, color: .purple)
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, minHeight: 230, alignment: .topLeading)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 14))
    }

    private var contentTaggingCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "tag.circle.fill")
                    .foregroundStyle(.blue)
                Text("SystemLanguageModel(.contentTagging)")
                    .font(.headline)
                Spacer()
                Text("FoundationModels")
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.blue.opacity(0.15), in: Capsule())
                    .foregroundStyle(.blue)
            }

            if let result = service.taggingResult {
                HStack(spacing: 12) {
                    if let cat = result.primaryCategory {
                        statChip(label: "Category", value: cat)
                    }
                    if let tone = result.tone {
                        statChip(label: "Tone", value: tone)
                    }
                }

                if let topics = result.topics, !topics.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Generated Topics").font(.subheadline.weight(.semibold))
                        FlowTagsView(items: topics.map { "#\($0)" }, color: .blue)
                    }
                }

                if let entities = result.keyEntities, !entities.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Semantic Key Entities").font(.subheadline.weight(.semibold))
                        FlowTagsView(items: entities, color: .teal)
                    }
                }
            } else {
                Text("Run analysis to invoke Apple's dedicated on-device ContentTagging adapter.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, minHeight: 230, alignment: .topLeading)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 14))
    }

    private func statChip(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.callout.weight(.semibold))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color(nsColor: .windowBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
    }
}

struct FlowTagsView: View {
    let items: [String]
    let color: Color

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 8)], alignment: .leading, spacing: 8) {
            ForEach(items, id: \.self) { item in
                Text(item)
                    .font(.caption.weight(.medium))
                    .lineLimit(1)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 8))
                    .foregroundStyle(color)
            }
        }
    }
}
