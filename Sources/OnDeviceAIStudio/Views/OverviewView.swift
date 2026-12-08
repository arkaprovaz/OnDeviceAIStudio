import Foundation
import SwiftUI

struct OverviewView: View {
    @Bindable var service: OnDeviceAIService
    @Binding var selectedSection: DemoSection

    private var hardwareSummary: String {
        let info = ProcessInfo.processInfo
        let ramGB = Int(Double(info.physicalMemory) / 1_073_741_824.0)
        return "\(info.processorCount) CPU Cores • \(ramGB) GB Unified Memory • macOS \(info.operatingSystemVersionString)"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                heroBanner
                telemetryGrid
                useCasesSection
            }
            .padding(28)
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var heroBanner: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Label(
                    service.isDefaultModelAvailable ? "On-Device AI Active" : "Model Check Needed",
                    systemImage: service.isDefaultModelAvailable ? "checkmark.seal.fill" : "exclamationmark.triangle.fill"
                )
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    (service.isDefaultModelAvailable ? Color.green : Color.orange).opacity(0.16),
                    in: Capsule()
                )
                .foregroundStyle(service.isDefaultModelAvailable ? .green : .orange)

                Text("100% Local • Zero Cloud • Zero API Keys")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            Text("Apple On-Device AI Showcase")
                .font(.system(size: 28, weight: .bold, design: .rounded))

            Text("Explore what your MacBook can run locally on Apple Silicon using FoundationModels, Vision, and NaturalLanguage—streaming chat, autonomous Swift tool calling, @Generable structured output, OCR analysis, and offline RAG.")
                .font(.body)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 12) {
                Button {
                    service.prewarmDefaultModel()
                } label: {
                    Label("Prewarm Model Weights", systemImage: "bolt.fill")
                }
                .buttonStyle(.borderedProminent)
                .disabled(!service.isDefaultModelAvailable)

                Button {
                    service.refreshAvailability()
                } label: {
                    Label("Refresh Status", systemImage: "arrow.clockwise")
                }
                .buttonStyle(.bordered)

                Text(service.prewarmState)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 4)
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [Color.accentColor.opacity(0.14), Color.purple.opacity(0.08), Color(nsColor: .controlBackgroundColor)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 18, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }

    private var telemetryGrid: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Live On-Device Capabilities")
                .font(.headline)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 14)], spacing: 14) {
                TelemetryCard(
                    title: "General Foundation Model",
                    value: service.modelVariantName,
                    detail: "\(service.defaultModelStatus) • \(service.contextWindowSize) tok ctx • \(service.supportedLanguageCount) locales",
                    icon: "brain.head.profile",
                    accent: service.isDefaultModelAvailable ? .green : .orange
                )
                TelemetryCard(
                    title: "ContentTagging Model",
                    value: service.isTaggingModelAvailable ? "Ready" : "Unavailable",
                    detail: service.taggingModelStatus,
                    icon: "tag.fill",
                    accent: service.isTaggingModelAvailable ? .blue : .orange
                )
                TelemetryCard(
                    title: "NaturalLanguage Vectors",
                    value: service.sentenceEmbeddingAvailable ? "Sentence + Word" : (service.wordEmbeddingAvailable ? "Word Only" : "Fallback"),
                    detail: "NLEmbedding, NLTagger NER & Language ID",
                    icon: "waveform.path.ecg",
                    accent: .purple
                )
                TelemetryCard(
                    title: "Apple Silicon Host",
                    value: "Apple Neural Engine",
                    detail: hardwareSummary,
                    icon: "desktopcomputer",
                    accent: .teal
                )
            }
        }
    }

    private var useCasesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Interactive Demos")
                .font(.headline)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 270), spacing: 14)], spacing: 14) {
                ForEach(DemoSection.allCases.filter { $0 != .overview }) { section in
                    Button {
                        selectedSection = section
                    } label: {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Image(systemName: section.systemImage)
                                    .font(.title2)
                                    .foregroundStyle(Color.accentColor)
                                Spacer()
                                Text(section.badgeText)
                                    .font(.caption2.weight(.semibold))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Color.accentColor.opacity(0.12), in: Capsule())
                                    .foregroundStyle(Color.accentColor)
                            }
                            Text(section.rawValue)
                                .font(.headline)
                                .foregroundStyle(.primary)
                            Text(section.subtitle)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.leading)
                        }
                        .padding(18)
                        .frame(maxWidth: .infinity, minHeight: 128, alignment: .topLeading)
                        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

private struct TelemetryCard: View {
    let title: String
    let value: String
    let detail: String
    let icon: String
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(accent)
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            Text(value)
                .font(.title3.weight(.bold))
                .lineLimit(1)
            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }
}
