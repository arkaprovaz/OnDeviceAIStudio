import SwiftUI

struct AgentChatView: View {
    @Bindable var service: OnDeviceAIService
    @State private var draftPrompt: String = ""

    var body: some View {
        VStack(spacing: 0) {
            toolbarHeader
            Divider()
            quickPromptBar
            Divider()
            transcriptScrollView
            Divider()
            composerBar
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var toolbarHeader: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Streaming Chat & Swift Tool Calling")
                    .font(.headline)
                Text("The on-device model autonomously decides when to call local Swift functions.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            HStack(spacing: 10) {
                Toggle("Mac Info", isOn: $service.enableMacInfoTool)
                    .toggleStyle(.checkbox)
                    .onChange(of: service.enableMacInfoTool) { _, _ in service.rebuildSessionForToolChange() }

                Toggle("Date/Time", isOn: $service.enableDateTimeTool)
                    .toggleStyle(.checkbox)
                    .onChange(of: service.enableDateTimeTool) { _, _ in service.rebuildSessionForToolChange() }

                Toggle("Math", isOn: $service.enableMathTool)
                    .toggleStyle(.checkbox)
                    .onChange(of: service.enableMathTool) { _, _ in service.rebuildSessionForToolChange() }
            }
            .font(.caption)

            Divider().frame(height: 20)

            HStack(spacing: 6) {
                Text("Temp \(String(format: "%.1f", service.chatTemperature))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                Slider(value: $service.chatTemperature, in: 0.0...1.2, step: 0.1)
                    .frame(width: 80)
            }

            Button {
                service.resetChatSession()
            } label: {
                Label("Reset", systemImage: "arrow.counterclockwise")
            }
            .buttonStyle(.bordered)
            .disabled(service.isChatGenerating)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private var quickPromptBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Text("Try:")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                ForEach(SampleContent.chatQuickPrompts, id: \.title) { item in
                    Button(item.title) {
                        Task {
                            await service.sendChatMessage(item.prompt)
                        }
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(service.isChatGenerating)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
        }
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.6))
    }

    private var transcriptScrollView: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 14) {
                    ForEach(service.chatMessages) { message in
                        ChatBubbleView(message: message)
                            .id(message.id)
                    }
                }
                .padding(20)
            }
            .onChange(of: service.chatMessages.last?.text) { _, _ in
                if let lastID = service.chatMessages.last?.id {
                    withAnimation(.easeOut(duration: 0.15)) {
                        proxy.scrollTo(lastID, anchor: .bottom)
                    }
                }
            }
        }
    }

    private var composerBar: some View {
        HStack(spacing: 10) {
            TextField("Ask anything—or ask about your Mac's specs, dates, or math...", text: $draftPrompt, axis: .vertical)
                .textFieldStyle(.plain)
                .lineLimit(1...4)
                .padding(10)
                .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.1), lineWidth: 1)
                )
                .onSubmit {
                    submitDraft()
                }

            Button {
                submitDraft()
            } label: {
                if service.isChatGenerating {
                    ProgressView()
                        .controlSize(.small)
                        .frame(width: 64)
                } else {
                    Label("Send", systemImage: "paperplane.fill")
                        .frame(width: 64)
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(service.isChatGenerating || draftPrompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .padding(16)
    }

    private func submitDraft() {
        let prompt = draftPrompt
        guard !prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, !service.isChatGenerating else { return }
        draftPrompt = ""
        Task {
            await service.sendChatMessage(prompt)
        }
    }
}

private struct ChatBubbleView: View {
    let message: ChatMessage

    var body: some View {
        switch message.role {
        case .systemNotice:
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .foregroundStyle(Color.accentColor)
                Text(message.text)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.accentColor.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))

        case .user:
            HStack {
                Spacer(minLength: 80)
                Text(message.text)
                    .textSelection(.enabled)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .foregroundStyle(.white)
            }

        case .assistant:
            VStack(alignment: .leading, spacing: 8) {
                if !message.toolCalls.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(message.toolCalls) { call in
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "wrench.and.screwdriver.fill")
                                    .font(.caption)
                                    .foregroundStyle(.orange)
                                    .padding(.top, 2)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(call.toolName)(\(call.argumentsSummary))")
                                        .font(.caption.monospaced().weight(.semibold))
                                    Text(call.resultSummary)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
                        }
                    }
                }

                if message.text.isEmpty {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text("Generating on Apple Silicon...")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(12)
                    .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 14))
                } else {
                    Text(LocalizedStringKey(message.text))
                        .textSelection(.enabled)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.07), lineWidth: 1)
                        )
                }

                if let tokenSummary = message.tokenSummary {
                    HStack(spacing: 8) {
                        Text(tokenSummary)
                        if let dur = message.durationSeconds {
                            Text("• \(String(format: "%.2fs", dur))")
                        }
                    }
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .padding(.leading, 4)
                }
            }
            .frame(maxWidth: 740, alignment: .leading)
        }
    }
}
