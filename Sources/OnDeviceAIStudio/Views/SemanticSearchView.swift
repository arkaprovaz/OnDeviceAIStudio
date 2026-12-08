import SwiftUI

struct SemanticSearchView: View {
    @Bindable var service: OnDeviceAIService
    @State private var showAddNoteSheet: Bool = false
    @State private var newNoteTitle: String = ""
    @State private var newNoteCategory: String = "Custom"
    @State private var newNoteBody: String = ""

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    searchBarCard
                    if !service.ragAnswer.isEmpty || service.isRunningRAG {
                        ragAnswerCard
                    }
                    rankedNotesSection
                }
                .padding(24)
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .sheet(isPresented: $showAddNoteSheet) {
            addNoteSheet
        }
    }

    private var headerBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("On-Device Semantic Search & Offline RAG")
                    .font(.headline)
                Text("Ranks local notes with Apple NLEmbedding cosine similarity, then synthesizes grounded answers via FoundationModels.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                showAddNoteSheet = true
            } label: {
                Label("Add Note", systemImage: "plus")
            }
            .buttonStyle(.bordered)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private var searchBarCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Search local knowledge base semantically...", text: $service.searchQuery)
                    .textFieldStyle(.plain)
                    .font(.body)
                    .onChange(of: service.searchQuery) { _, _ in
                        service.runSemanticSearch()
                    }
                    .onSubmit {
                        Task { await service.synthesizeOfflineRAGAnswer() }
                    }

                Button {
                    Task { await service.synthesizeOfflineRAGAnswer() }
                } label: {
                    if service.isRunningRAG {
                        Label("Synthesizing...", systemImage: "sparkles")
                    } else {
                        Label("Answer with Offline RAG", systemImage: "sparkles")
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(service.isRunningRAG || !service.isDefaultModelAvailable)
            }
            .padding(12)
            .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
            )

            HStack(spacing: 8) {
                Text("Try:")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                ForEach([
                    "How does this app keep my data private offline?",
                    "How can the LLM call Swift code?",
                    "How do I speed up first token latency?"
                ], id: \.self) { sample in
                    Button(sample) {
                        service.searchQuery = sample
                        service.runSemanticSearch()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                }
            }
        }
    }

    private var ragAnswerCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Grounded Offline RAG Answer", systemImage: "sparkles.rectangle.stack")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.accentColor)
                Spacer()
                if service.isRunningRAG {
                    ProgressView().controlSize(.small)
                }
            }
            Text(service.ragAnswer.isEmpty ? "Reading top 3 retrieved notes..." : service.ragAnswer)
                .textSelection(.enabled)
                .font(.body)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.accentColor.opacity(0.1), in: RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(Color.accentColor.opacity(0.25), lineWidth: 1)
        )
    }

    private var rankedNotesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ranked Knowledge Notes (\(service.searchMatches.count))")
                .font(.subheadline.weight(.semibold))

            ForEach(Array(service.searchMatches.enumerated()), id: \.element.id) { index, match in
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("[\(index + 1)] \(match.note.title)")
                            .font(.headline)
                        Text(match.note.category)
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.secondary.opacity(0.14), in: Capsule())
                        Spacer()
                        Text(String(format: "%.0f%% match", match.similarity * 100))
                            .font(.caption.monospacedDigit().weight(.semibold))
                            .foregroundStyle(index == 0 ? Color.accentColor : .secondary)
                    }

                    ProgressView(value: min(max(match.similarity, 0), 1))
                        .tint(index == 0 ? Color.accentColor : .secondary)

                    Text(match.note.body)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(index < 3 ? Color.accentColor.opacity(0.25) : Color.primary.opacity(0.06), lineWidth: 1)
                )
            }
        }
    }

    private var addNoteSheet: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Add Local Knowledge Note")
                .font(.headline)

            TextField("Title", text: $newNoteTitle)
                .textFieldStyle(.roundedBorder)

            TextField("Category (e.g., Project, Personal)", text: $newNoteCategory)
                .textFieldStyle(.roundedBorder)

            TextEditor(text: $newNoteBody)
                .frame(height: 120)
                .padding(6)
                .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 8))

            HStack {
                Spacer()
                Button("Cancel") {
                    showAddNoteSheet = false
                }
                Button("Save Note") {
                    service.addKnowledgeNote(title: newNoteTitle, category: newNoteCategory, body: newNoteBody)
                    newNoteTitle = ""
                    newNoteBody = ""
                    showAddNoteSheet = false
                }
                .buttonStyle(.borderedProminent)
                .disabled(newNoteTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || newNoteBody.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(20)
        .frame(width: 420)
    }
}
