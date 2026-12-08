import SwiftUI

struct StructuredOutputView: View {
    @Bindable var service: OnDeviceAIService
    @State private var showJSONInspector: Bool = true

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            Divider()
            HSplitView {
                inputPane
                    .frame(minWidth: 320, idealWidth: 380)
                outputPane
                    .frame(minWidth: 420)
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var headerBar: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Structured Output with @Generable & @Guide")
                    .font(.headline)
                Text(service.selectedPreset.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Picker("Schema", selection: Binding(
                get: { service.selectedPreset },
                set: { service.selectStructuredPreset($0) }
            )) {
                ForEach(StructuredPresetKind.allCases) { kind in
                    Text(kind.rawValue).tag(kind)
                }
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 420)

            Toggle("JSON Inspector", isOn: $showJSONInspector)
                .toggleStyle(.switch)
                .controlSize(.small)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private var inputPane: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Unstructured Input Text")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Button("Reset Sample") {
                    service.selectStructuredPreset(service.selectedPreset)
                }
                .buttonStyle(.borderless)
                .font(.caption)
            }

            TextEditor(text: $service.structuredInputText)
                .font(.body)
                .padding(8)
                .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                )

            HStack {
                Button {
                    Task {
                        await service.generateStructuredOutput()
                    }
                } label: {
                    if service.isStructuredGenerating {
                        Label("Streaming Typed Swift Struct...", systemImage: "sparkles")
                    } else {
                        Label("Extract into Swift Struct", systemImage: "wand.and.stars")
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(service.isStructuredGenerating || service.structuredInputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                Spacer()

                if !service.structuredLatencyText.isEmpty {
                    Text(service.structuredLatencyText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(20)
    }

    private var outputPane: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Live Rendered SwiftUI Card")
                    .font(.subheadline.weight(.semibold))

                renderedCard

                if showJSONInspector && !service.structuredRawJSON.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Under the Hood: Live Constrained JSON Stream")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text(service.structuredRawJSON)
                            .font(.caption.monospaced())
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

    @ViewBuilder
    private var renderedCard: some View {
        switch service.selectedPreset {
        case .meeting:
            if let plan = service.partialMeetingPlan {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text(plan.title ?? "Extracting title...")
                            .font(.title3.bold())
                        Spacer()
                        if let urgency = plan.overallUrgency {
                            urgencyPill(urgency)
                        }
                    }
                    if let summary = plan.executiveSummary {
                        Text(summary)
                            .foregroundStyle(.secondary)
                    }
                    if let decisions = plan.keyDecisions, !decisions.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Key Decisions").font(.subheadline.weight(.semibold))
                            ForEach(decisions, id: \.self) { decision in
                                Label(decision, systemImage: "checkmark.circle.fill")
                                    .foregroundStyle(.primary)
                                    .font(.callout)
                            }
                        }
                    }
                    if let items = plan.actionItems, !items.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Action Items").font(.subheadline.weight(.semibold))
                            ForEach(items) { item in
                                HStack(alignment: .top) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.task ?? "...")
                                            .font(.callout.weight(.medium))
                                        Text("Owner: \(item.owner ?? "...")")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    if let u = item.urgency {
                                        urgencyPill(u)
                                    }
                                }
                                .padding(10)
                                .background(Color(nsColor: .windowBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
                            }
                        }
                    }
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 14))
            } else {
                emptyPlaceholder
            }

        case .review:
            if let review = service.partialReviewInsights {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text(review.subject ?? "Analyzing review...")
                            .font(.title3.bold())
                        Spacer()
                        if let sentiment = review.sentiment {
                            Text(sentiment.rawValue.uppercased())
                                .font(.caption.weight(.bold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(sentimentColor(sentiment).opacity(0.18), in: Capsule())
                                .foregroundStyle(sentimentColor(sentiment))
                        }
                    }

                    if let rating = review.ratingOutOfFive {
                        HStack(spacing: 4) {
                            ForEach(1...5, id: \.self) { star in
                                Image(systemName: star <= rating ? "star.fill" : "star")
                                    .foregroundStyle(.yellow)
                            }
                            Text("(\(rating)/5)")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }

                    if let pros = review.pros, !pros.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Pros").font(.subheadline.weight(.semibold)).foregroundStyle(.green)
                            ForEach(pros, id: \.self) { pro in
                                Label(pro, systemImage: "plus.circle.fill")
                                    .font(.callout)
                            }
                        }
                    }

                    if let cons = review.cons, !cons.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Cons").font(.subheadline.weight(.semibold)).foregroundStyle(.orange)
                            ForEach(cons, id: \.self) { con in
                                Label(con, systemImage: "minus.circle.fill")
                                    .font(.callout)
                            }
                        }
                    }

                    if let tags = review.tags, !tags.isEmpty {
                        HStack(spacing: 8) {
                            ForEach(tags, id: \.self) { tag in
                                Text("#\(tag)")
                                    .font(.caption.weight(.medium))
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .background(Color.accentColor.opacity(0.12), in: Capsule())
                            }
                        }
                    }
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 14))
            } else {
                emptyPlaceholder
            }

        case .recipe:
            if let recipe = service.partialRecipe {
                VStack(alignment: .leading, spacing: 14) {
                    Text(recipe.dishName ?? "Extracting recipe...")
                        .font(.title3.bold())

                    HStack(spacing: 16) {
                        if let mins = recipe.totalMinutes {
                            Label("\(mins) min", systemImage: "clock")
                        }
                        if let servings = recipe.servings {
                            Label("\(servings) servings", systemImage: "person.2")
                        }
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                    if let ingredients = recipe.ingredients, !ingredients.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Ingredients").font(.subheadline.weight(.semibold))
                            ForEach(ingredients, id: \.self) { ing in
                                Text("• \(ing)").font(.callout)
                            }
                        }
                    }

                    if let steps = recipe.steps, !steps.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Steps").font(.subheadline.weight(.semibold))
                            ForEach(Array(steps.enumerated()), id: \.offset) { idx, step in
                                Text("\(idx + 1). \(step)")
                                    .font(.callout)
                            }
                        }
                    }
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 14))
            } else {
                emptyPlaceholder
            }
        }
    }

    private var emptyPlaceholder: some View {
        VStack(spacing: 10) {
            Image(systemName: "square.stack.3d.up")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
            Text("Click \"Extract into Swift Struct\" to stream constrained @Generable fields live.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(40)
        .frame(maxWidth: .infinity)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.6), in: RoundedRectangle(cornerRadius: 14))
    }

    private func urgencyPill(_ level: UrgencyLevel) -> some View {
        let color: Color = switch level {
        case .low: .gray
        case .medium: .blue
        case .high: .orange
        case .critical: .red
        }
        return Text(level.rawValue.uppercased())
            .font(.caption2.weight(.bold))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.18), in: Capsule())
            .foregroundStyle(color)
    }

    private func sentimentColor(_ sentiment: SentimentLabel) -> Color {
        switch sentiment {
        case .positive: .green
        case .mixed: .orange
        case .negative: .red
        }
    }
}
