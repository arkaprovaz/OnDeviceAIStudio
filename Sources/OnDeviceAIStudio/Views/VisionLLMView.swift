import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct VisionLLMView: View {
    @Bindable var service: OnDeviceAIService
    @State private var isDropTargeted: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            Divider()
            HSplitView {
                leftImageAndOCRPane
                    .frame(minWidth: 340, idealWidth: 420)
                rightLLMAnalysisPane
                    .frame(minWidth: 400)
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var headerBar: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Vision OCR + On-Device LLM Document Pipeline")
                    .font(.headline)
                Text("Drop an image or PDF—Apple Vision extracts text on the Neural Engine, then FoundationModels structures & answers questions.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button("Sample Receipt") {
                let image = SampleContent.renderSampleReceiptImage()
                Task { await service.processImageWithVisionAndLLM(image) }
            }
            .buttonStyle(.bordered)
            .controlSize(.small)

            Button("Sample Whiteboard") {
                let image = SampleContent.renderSampleWhiteboardImage()
                Task { await service.processImageWithVisionAndLLM(image) }
            }
            .buttonStyle(.bordered)
            .controlSize(.small)

            Button {
                openImageOrPDFPanel()
            } label: {
                Label("Choose File...", systemImage: "folder")
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private var leftImageAndOCRPane: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(
                            isDropTargeted ? Color.accentColor : Color.primary.opacity(0.15),
                            style: StrokeStyle(lineWidth: 2, dash: service.selectedImage == nil ? [6] : [])
                        )
                        .background(
                            Color(nsColor: .controlBackgroundColor),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                        )

                    if let image = service.selectedImage {
                        Image(nsImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 280)
                            .padding(10)
                    } else {
                        VStack(spacing: 10) {
                            Image(systemName: "photo.badge.plus")
                                .font(.system(size: 36))
                                .foregroundStyle(Color.accentColor)
                            Text("Drop a screenshot, photo, or PDF here")
                                .font(.callout.weight(.medium))
                            Text("Or click \"Sample Receipt\" / \"Sample Whiteboard\" above")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(36)
                    }
                }
                .frame(minHeight: 220)
                .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
                    handleDrop(providers: providers)
                }

                HStack {
                    Text("Vision OCR Output")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    if service.isRunningVisionOCR {
                        ProgressView().controlSize(.small)
                    } else if !service.ocrLines.isEmpty {
                        Text("\(service.ocrLines.count) lines detected")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                if service.ocrLines.isEmpty {
                    Text("No OCR text yet.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(service.ocrLines) { line in
                            HStack(alignment: .top) {
                                Text(line.text)
                                    .font(.caption.monospaced())
                                    .textSelection(.enabled)
                                Spacer()
                                Text("\(Int(line.confidence * 100))%")
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 2)
                            Divider()
                        }
                    }
                    .padding(12)
                    .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 10))
                }
            }
            .padding(20)
        }
    }

    private var rightLLMAnalysisPane: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("FoundationModels Structured Analysis")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    if service.isAnalyzingDocument {
                        ProgressView().controlSize(.small)
                    } else if !service.ocrFullText.isEmpty {
                        Button("Re-Analyze") {
                            Task { await service.analyzeOCRTextWithLLM() }
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }

                if let doc = service.documentAnalysis {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(doc.headline ?? "Analyzing document...")
                                .font(.title3.bold())
                            Spacer()
                            if let docType = doc.documentType {
                                Text(docType)
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(Color.accentColor.opacity(0.15), in: Capsule())
                                    .foregroundStyle(Color.accentColor)
                            }
                        }

                        if let summary = doc.summary {
                            Text(summary)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }

                        if let facts = doc.keyFacts, !facts.isEmpty {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Key Figures & Facts").font(.subheadline.weight(.semibold))
                                ForEach(facts, id: \.self) { fact in
                                    Label(fact, systemImage: "number.circle.fill")
                                        .font(.callout)
                                }
                            }
                        }

                        if let actions = doc.suggestedActions, !actions.isEmpty {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Suggested Actions").font(.subheadline.weight(.semibold))
                                ForEach(actions, id: \.self) { action in
                                    Label(action, systemImage: "arrow.right.circle.fill")
                                        .font(.callout)
                                        .foregroundStyle(.green)
                                }
                            }
                        }
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 14))
                } else {
                    Text("Load an image or sample to automatically extract OCR text and run @Generable DocumentAnalysis.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .padding(24)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(nsColor: .controlBackgroundColor).opacity(0.6), in: RoundedRectangle(cornerRadius: 14))
                }

                Divider()

                VStack(alignment: .leading, spacing: 10) {
                    Text("Ask a Follow-Up Question About This Image")
                        .font(.subheadline.weight(.semibold))

                    HStack {
                        TextField("e.g., How much was the tip, or who owns the CoreML task?", text: $service.documentQuestion)
                            .textFieldStyle(.roundedBorder)
                            .onSubmit {
                                Task { await service.askAboutDocument() }
                            }

                        Button("Ask") {
                            Task { await service.askAboutDocument() }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(service.ocrFullText.isEmpty || service.isAnsweringDocumentQA || service.documentQuestion.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }

                    if service.isAnsweringDocumentQA && service.documentAnswer.isEmpty {
                        ProgressView().controlSize(.small)
                    } else if !service.documentAnswer.isEmpty {
                        Text(service.documentAnswer)
                            .textSelection(.enabled)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 10))
                    }
                }
            }
            .padding(20)
        }
    }

    private func openImageOrPDFPanel() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image, .pdf]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        if panel.runModal() == .OK, let url = panel.url {
            Task { await service.loadImageFromURL(url) }
        }
    }

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first(where: { $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) }) else {
            return false
        }
        provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
            guard let data = item as? Data,
                  let url = URL(dataRepresentation: data, relativeTo: nil) else { return }
            Task { @MainActor in
                await service.loadImageFromURL(url)
            }
        }
        return true
    }
}
