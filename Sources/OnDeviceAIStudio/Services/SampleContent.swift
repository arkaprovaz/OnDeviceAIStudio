import AppKit
import Foundation

enum SampleContent {
    // MARK: - Chat Quick Prompts
    static let chatQuickPrompts: [(title: String, prompt: String)] = [
        (
            "Inspect My Mac",
            "Check my Mac's live hardware specs, thermal state, and free disk space using your tool, then summarize whether it's healthy for running heavy workloads."
        ),
        (
            "Date + 45 Days",
            "What exact day of the week and date will it be 45 days from today? Use the date tool so it's exact."
        ),
        (
            "Compound Interest",
            "Use the math tool to calculate what $12,500 grows to after 7 years at 6.5% annual compound interest: 12500 * (1 + 0.065)^7, and explain the gain."
        ),
        (
            "Explain On-Device AI",
            "In 4 crisp bullet points, explain why running a language model locally on Apple Silicon Neural Engine differs from cloud inference."
        )
    ]

    // MARK: - Structured Extraction Samples
    static let meetingSample = """
    Product Sync - Dec 8, 2026 (Attendees: Maya, Arjun, Elena)
    We reviewed the v2.4 macOS release blocker where PDF exports stalled on 4K displays. Arjun confirmed the CoreImage tile cache fix reduced peak memory by 60% and we decided to ship v2.4 on Thursday instead of waiting for next Tuesday.
    Maya will finalize the App Store release notes by tomorrow afternoon. Elena needs to run the regression suite on M2 and M4 MacBooks before Wednesday 5 PM, and we also agreed to drop legacy macOS 13 support in v3.0.
    Urgent: someone must verify notarization credentials today so Thursday's build pipeline doesn't fail.
    """

    static let reviewSample = """
    I've been using the AeroPods Studio headphones on flights and at my desk for three weeks. The active noise cancellation is phenomenal—engine rumble basically disappears—and battery life easily clears 32 hours with spatial audio off.
    That said, the clamping force feels tight after two hours if you wear glasses, and the companion macOS equalizer app still lacks custom keyboard shortcuts. At $349 it's pricey, yet for frequent travelers it's hard to beat.
    """

    static let recipeSample = """
    Quick Weeknight Garlic Miso Butter Ramen (feeds about 2 hungry people in roughly 20 minutes).
    Grab 2 packs of fresh ramen noodles, 2 tablespoons unsalted butter, 1.5 tablespoons white miso paste, 3 minced garlic cloves, 3 cups chicken or vegetable broth, 2 soft-boiled eggs, a handful of baby spinach, and sliced scallions.
    First simmer the broth in a pot while boiling the noodles separately for 2 minutes. Melt the butter in a small skillet over low heat, sauté the garlic for 45 seconds without browning, then whisk in the miso paste until smooth. Ladle a splash of hot broth into the miso butter to loosen it, pour it back into the main broth, toss in the spinach to wilt, and serve over the drained noodles topped with halved eggs and scallions.
    """

    // MARK: - Content Tagging & NLP Samples
    static let nlpSamples: [(title: String, text: String)] = [
        (
            "Tech Announcement",
            "Apple engineers in Cupertino demonstrated how FoundationModels runs quantized language models directly on Apple Silicon Neural Engine in macOS Tahoe and later. Developers like Priya Nair at Northstar Labs are adopting on-device inference to keep medical and financial documents private without cloud latency."
        ),
        (
            "Travel Itinerary",
            "Flight NH108 from San Francisco to Tokyo Haneda departs Friday at 11:40 AM. After checking into Hotel Mitsui in Kyoto on Sunday, meet Kenji Sato near Kyoto Station at 3:00 PM to pick up the JR Rail Pass before heading to Osaka."
        ),
        (
            "Urgent Incident",
            "Alert: Production billing webhook latency spiked above 4.2 seconds in Frankfurt (eu-central-1) at 09:15 UTC. Marcus Chen escalated the database connection pool saturation to the SRE team at Stripe and Datadog."
        )
    ]

    // MARK: - Default Knowledge Notes for Offline Semantic Search & RAG
    static let defaultKnowledgeNotes: [KnowledgeNote] = [
        KnowledgeNote(
            title: "Apple FoundationModels Overview",
            body: "The FoundationModels framework lets macOS apps invoke Apple's on-device language model (~3B parameter class running on Apple Silicon) with zero API keys, zero network traffic, and native Swift @Generable structured decoding.",
            category: "Architecture"
        ),
        KnowledgeNote(
            title: "Privacy & Offline Execution",
            body: "All prompts, embeddings, OCR text, and tool results stay inside the user's Mac memory and Neural Engine. Airplane mode does not interrupt generation, making it ideal for confidential notes, receipts, and personal health or financial data.",
            category: "Privacy"
        ),
        KnowledgeNote(
            title: "Tool Calling with Swift",
            body: "By conforming a Swift struct to the Tool protocol, the on-device LLM can autonomously call local functions—such as inspecting ProcessInfo hardware metrics, querying Calendar dates, or computing exact arithmetic—before composing its final answer.",
            category: "Capabilities"
        ),
        KnowledgeNote(
            title: "Vision Text Recognition",
            body: "Apple's Vision framework uses VNRecognizeTextRequest with accurate recognition level to extract printed and handwritten text from screenshots, photos, and PDF pages using dedicated Neural Engine accelerators.",
            category: "Vision"
        ),
        KnowledgeNote(
            title: "NaturalLanguage Embeddings",
            body: "NLEmbedding.sentenceEmbedding provides compact on-device dense vector representations for English sentences, enabling sub-millisecond cosine similarity search across local notes without deploying an external vector database.",
            category: "NLP"
        ),
        KnowledgeNote(
            title: "Session Prewarming & Context Window",
            body: "SystemLanguageModel.default currently exposes an 8,192-token context window on macOS 27. Calling session.prewarm() loads model weights ahead of the user's first keystroke so first-token latency drops noticeably.",
            category: "Performance"
        )
    ]

    // MARK: - Programmatic Sample Images for Vision + LLM Demo
    @MainActor
    static func renderSampleReceiptImage() -> NSImage {
        let size = NSSize(width: 720, height: 860)
        return renderOffscreenImage(size: size) {
            NSColor(calibratedWhite: 0.98, alpha: 1.0).setFill()
            NSBezierPath(rect: NSRect(origin: .zero, size: size)).fill()

            let cardRect = NSRect(x: 36, y: 36, width: size.width - 72, height: size.height - 72)
            NSColor.white.setFill()
            let cardPath = NSBezierPath(roundedRect: cardRect, xRadius: 16, yRadius: 16)
            cardPath.fill()
            NSColor(calibratedWhite: 0.85, alpha: 1.0).setStroke()
            cardPath.lineWidth = 2
            cardPath.stroke()

            let text = """
            CUPERTINO ROASTERY & BAKERY
            10420 N Tantau Ave, Cupertino, CA 95014
            Receipt #CR-2026-8841   Date: Dec 08, 2026  09:42 AM
            --------------------------------------------------
            2x  Single-Origin Pour Over             $13.00
            1x  Almond Croissant                     $5.75
            1x  Avocado Sourdough Tartine           $14.50
            1x  Matcha Oat Latte                     $6.25
            --------------------------------------------------
            Subtotal:                               $39.50
            CA Sales Tax (9.125%):                   $3.60
            Tip (18%):                               $7.11
            TOTAL CHARGED (Apple Pay **** 4829):    $50.21

            EXPENSE NOTE: Client breakfast meeting w/ Maya Lin
            Reimbursement Deadline: Dec 15, 2026
            Thank you for visiting!
            """

            let paragraph = NSMutableParagraphStyle()
            paragraph.lineSpacing = 8

            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.monospacedSystemFont(ofSize: 20, weight: .regular),
                .foregroundColor: NSColor(calibratedWhite: 0.12, alpha: 1.0),
                .paragraphStyle: paragraph
            ]
            let drawRect = NSRect(x: 72, y: 68, width: size.width - 144, height: size.height - 136)
            (text as NSString).draw(in: drawRect, withAttributes: attrs)
        }
    }

    @MainActor
    static func renderSampleWhiteboardImage() -> NSImage {
        let size = NSSize(width: 820, height: 620)
        return renderOffscreenImage(size: size) {
            NSColor(calibratedRed: 0.96, green: 0.97, blue: 0.99, alpha: 1.0).setFill()
            NSBezierPath(rect: NSRect(origin: .zero, size: size)).fill()

            let boardRect = NSRect(x: 28, y: 28, width: size.width - 56, height: size.height - 56)
            NSColor.white.setFill()
            let path = NSBezierPath(roundedRect: boardRect, xRadius: 14, yRadius: 14)
            path.fill()
            NSColor.systemBlue.withAlphaComponent(0.3).setStroke()
            path.lineWidth = 3
            path.stroke()

            let titleAttrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 28, weight: .bold),
                .foregroundColor: NSColor(calibratedRed: 0.1, green: 0.25, blue: 0.55, alpha: 1.0)
            ]
            ("Q1 ON-DEVICE AI LAUNCH CHECKLIST" as NSString).draw(
                at: NSPoint(x: 64, y: size.height - 96),
                withAttributes: titleAttrs
            )

            let body = """
            1. Target Latency: < 400ms Time-to-First-Token on M2 / M4
            2. Context Budget: Keep RAG snippets under 2,500 tokens
            3. Privacy Guarantee: Zero external network calls verified
            4. Owners:
               - CoreML & Vision Pipeline -> Devika (Due Jan 12)
               - SwiftUI Inspector & Tests -> Alex (Due Jan 18)
            5. Next Milestone: Beta TestFlight build on Jan 22, 2027
            """
            let paragraph = NSMutableParagraphStyle()
            paragraph.lineSpacing = 12
            let bodyAttrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 22, weight: .medium),
                .foregroundColor: NSColor(calibratedWhite: 0.15, alpha: 1.0),
                .paragraphStyle: paragraph
            ]
            (body as NSString).draw(
                in: NSRect(x: 64, y: 64, width: size.width - 128, height: size.height - 190),
                withAttributes: bodyAttrs
            )
        }
    }

    @MainActor
    private static func renderOffscreenImage(size: NSSize, draw: () -> Void) -> NSImage {
        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(size.width),
            pixelsHigh: Int(size.height),
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        )!
        NSGraphicsContext.saveGraphicsState()
        if let ctx = NSGraphicsContext(bitmapImageRep: rep) {
            NSGraphicsContext.current = ctx
            draw()
        }
        NSGraphicsContext.restoreGraphicsState()
        let image = NSImage(size: size)
        image.addRepresentation(rep)
        return image
    }
}
