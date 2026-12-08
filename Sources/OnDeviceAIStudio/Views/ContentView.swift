import SwiftUI

struct ContentView: View {
    @State private var service = OnDeviceAIService()
    @State private var selectedSection: DemoSection? = .overview

    var body: some View {
        NavigationSplitView {
            sidebar
        } detail: {
            detailView
                .frame(minWidth: 740, minHeight: 560)
        }
        .navigationSplitViewStyle(.balanced)
    }

    private var sidebar: some View {
        VStack(spacing: 0) {
            List(DemoSection.allCases, selection: $selectedSection) { section in
                NavigationLink(value: section) {
                    HStack(spacing: 10) {
                        Image(systemName: section.systemImage)
                            .frame(width: 20)
                            .foregroundStyle(selectedSection == section ? Color.accentColor : .secondary)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(section.rawValue)
                                .font(.body.weight(.medium))
                            Text(section.subtitle)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .listStyle(.sidebar)

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(service.isDefaultModelAvailable ? Color.green : Color.orange)
                        .frame(width: 8, height: 8)
                    Text(service.isDefaultModelAvailable ? service.modelVariantName : "Model Unavailable")
                        .font(.caption.weight(.semibold))
                }
                Text(service.isDefaultModelAvailable ? "On-device Neural Engine ready" : service.defaultModelStatus)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("OnDevice AI Studio")
        .frame(minWidth: 250, idealWidth: 270)
    }

    @ViewBuilder
    private var detailView: some View {
        let active = selectedSection ?? .overview
        switch active {
        case .overview:
            OverviewView(
                service: service,
                selectedSection: Binding(
                    get: { selectedSection ?? .overview },
                    set: { selectedSection = $0 }
                )
            )
        case .agentChat:
            AgentChatView(service: service)
        case .structuredOutput:
            StructuredOutputView(service: service)
        case .taggingNLP:
            TaggingNLPView(service: service)
        case .visionLLM:
            VisionLLMView(service: service)
        case .semanticSearch:
            SemanticSearchView(service: service)
        }
    }
}
