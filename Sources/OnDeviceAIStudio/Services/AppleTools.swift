import Foundation
import FoundationModels
import os

// MARK: - Thread-Safe Tool Call Recorder

final class ToolCallRecorder: @unchecked Sendable {
    private let lock = OSAllocatedUnfairLock<[ToolCallLogEntry]>(initialState: [])
    var onEntry: (@Sendable (ToolCallLogEntry) -> Void)?

    func record(toolName: String, argumentsSummary: String, resultSummary: String) {
        let entry = ToolCallLogEntry(
            toolName: toolName,
            argumentsSummary: argumentsSummary,
            resultSummary: resultSummary
        )
        lock.withLock { entries in
            entries.append(entry)
        }
        onEntry?(entry)
    }

    func drain() -> [ToolCallLogEntry] {
        lock.withLock { entries in
            let copy = entries
            entries.removeAll()
            return copy
        }
    }
}

// MARK: - 1. Mac System Hardware & Disk Tool

struct MacSystemInfoTool: Tool {
    let name = "getMacSystemInfo"
    let description = "Inspects this MacBook's live hardware, macOS version, CPU cores, RAM, thermal state, power mode, and available disk storage."

    let recorder: ToolCallRecorder

    @Generable
    struct Arguments {
        @Guide(description: "Which scope to inspect: 'all', 'storage', 'memory', or 'thermals'")
        var scope: String
    }

    @concurrent
    func call(arguments: Arguments) async throws -> String {
        let processInfo = ProcessInfo.processInfo
        let ramGB = Double(processInfo.physicalMemory) / 1_073_741_824.0
        let cores = processInfo.processorCount
        let activeCores = processInfo.activeProcessorCount
        let osVersion = processInfo.operatingSystemVersionString
        let uptimeHours = processInfo.systemUptime / 3600.0
        let lowPower = processInfo.isLowPowerModeEnabled ? "Enabled" : "Off"

        let thermalText: String = switch processInfo.thermalState {
        case .nominal: "Nominal (Cool)"
        case .fair: "Fair (Warm)"
        case .serious: "Serious (Throttling possible)"
        case .critical: "Critical"
        @unknown default: "Unknown"
        }

        var freeDiskGB = "Unknown"
        var totalDiskGB = "Unknown"
        if let attrs = try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory()) {
            if let freeBytes = attrs[.systemFreeSize] as? NSNumber {
                freeDiskGB = String(format: "%.1f GB", freeBytes.doubleValue / 1_000_000_000.0)
            }
            if let totalBytes = attrs[.systemSize] as? NSNumber {
                totalDiskGB = String(format: "%.1f GB", totalBytes.doubleValue / 1_000_000_000.0)
            }
        }

        let scope = arguments.scope.lowercased()
        let result: String
        if scope.contains("storage") || scope.contains("disk") {
            result = "Disk Storage: \(freeDiskGB) free out of \(totalDiskGB) total."
        } else if scope.contains("memory") || scope.contains("ram") {
            result = String(format: "Memory & CPU: %.0f GB Unified Memory, %d/%d active CPU cores.", ramGB, activeCores, cores)
        } else if scope.contains("thermal") || scope.contains("power") {
            result = "Thermal State: \(thermalText), Low Power Mode: \(lowPower), Uptime: \(String(format: "%.1f", uptimeHours)) hours."
        } else {
            result = String(
                format: "Mac Info — OS: macOS %@ | CPU: %d cores (%d active) | RAM: %.0f GB | Disk: %@ free of %@ | Thermal: %@ | Low Power: %@ | Uptime: %.1f hrs",
                osVersion, cores, activeCores, ramGB, freeDiskGB, totalDiskGB, thermalText, lowPower, uptimeHours
            )
        }

        recorder.record(
            toolName: name,
            argumentsSummary: "scope: \(arguments.scope)",
            resultSummary: result
        )
        return result
    }
}

// MARK: - 2. Current Date, Time & Offset Tool

struct CurrentDateTimeTool: Tool {
    let name = "getCurrentDateTime"
    let description = "Gets the exact current local date, time, weekday, and timezone, or calculates a date offset by N days from today."

    let recorder: ToolCallRecorder

    @Generable
    struct Arguments {
        @Guide(description: "Number of days to offset from today (0 for today, positive for future, negative for past)")
        var dayOffset: Int
    }

    @concurrent
    func call(arguments: Arguments) async throws -> String {
        let now = Date()
        let calendar = Calendar.current
        let targetDate = calendar.date(byAdding: .day, value: arguments.dayOffset, to: now) ?? now

        let formatter = DateFormatter()
        formatter.dateStyle = .full
        formatter.timeStyle = .medium
        formatter.timeZone = .current

        let tz = TimeZone.current.identifier
        let formatted = formatter.string(from: targetDate)
        let result = "Date (offset \(arguments.dayOffset) days): \(formatted) [Timezone: \(tz)]"

        recorder.record(
            toolName: name,
            argumentsSummary: "dayOffset: \(arguments.dayOffset)",
            resultSummary: result
        )
        return result
    }
}

// MARK: - 3. Safe Local Math Tool

struct LocalMathTool: Tool {
    let name = "evaluateMath"
    let description = "Evaluates arithmetic expressions accurately on-device. Supports +, -, *, /, ^ (exponent), parentheses, and sqrt()."

    let recorder: ToolCallRecorder

    @Generable
    struct Arguments {
        @Guide(description: "Mathematical expression using numbers, +, -, *, /, ^, parentheses, or sqrt(...), e.g. '10000 * (1 + 0.065)^5'")
        var expression: String
    }

    @concurrent
    func call(arguments: Arguments) async throws -> String {
        let output: String
        do {
            let value = try SafeMathEvaluator.evaluate(arguments.expression)
            if value.rounded() == value && abs(value) < 1e15 {
                output = "\(arguments.expression) = \(Int64(value))"
            } else {
                output = String(format: "%@ = %.6g", arguments.expression, value)
            }
        } catch {
            output = "Could not evaluate '\(arguments.expression)': \(error.localizedDescription)"
        }

        recorder.record(
            toolName: name,
            argumentsSummary: "expression: \(arguments.expression)",
            resultSummary: output
        )
        return output
    }
}

// MARK: - Self-Contained Recursive-Descent Arithmetic Parser

enum SafeMathError: LocalizedError {
    case invalidSyntax(String)
    case divisionByZero

    var errorDescription: String? {
        switch self {
        case .invalidSyntax(let msg): msg
        case .divisionByZero: "Division by zero"
        }
    }
}

struct SafeMathEvaluator {
    private let chars: [Character]
    private var index = 0

    static func evaluate(_ input: String) throws -> Double {
        let cleaned = input
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: "$", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        var parser = SafeMathEvaluator(chars: Array(cleaned))
        let result = try parser.parseExpression()
        parser.skipWhitespace()
        if parser.index < parser.chars.count {
            throw SafeMathError.invalidSyntax("Unexpected character '\(parser.chars[parser.index])'")
        }
        return result
    }

    private mutating func skipWhitespace() {
        while index < chars.count && chars[index].isWhitespace {
            index += 1
        }
    }

    private mutating func parseExpression() throws -> Double {
        var value = try parseTerm()
        while true {
            skipWhitespace()
            guard index < chars.count else { break }
            let op = chars[index]
            if op == "+" {
                index += 1
                value += try parseTerm()
            } else if op == "-" {
                index += 1
                value -= try parseTerm()
            } else {
                break
            }
        }
        return value
    }

    private mutating func parseTerm() throws -> Double {
        var value = try parsePower()
        while true {
            skipWhitespace()
            guard index < chars.count else { break }
            let op = chars[index]
            if op == "*" {
                index += 1
                value *= try parsePower()
            } else if op == "/" {
                index += 1
                let divisor = try parsePower()
                guard divisor != 0 else { throw SafeMathError.divisionByZero }
                value /= divisor
            } else {
                break
            }
        }
        return value
    }

    private mutating func parsePower() throws -> Double {
        let base = try parseUnary()
        skipWhitespace()
        if index < chars.count && chars[index] == "^" {
            index += 1
            let exponent = try parsePower()
            return pow(base, exponent)
        }
        return base
    }

    private mutating func parseUnary() throws -> Double {
        skipWhitespace()
        guard index < chars.count else {
            throw SafeMathError.invalidSyntax("Unexpected end of expression")
        }
        if chars[index] == "-" {
            index += 1
            return -(try parseUnary())
        }
        if chars[index] == "+" {
            index += 1
            return try parseUnary()
        }
        return try parsePrimary()
    }

    private mutating func parsePrimary() throws -> Double {
        skipWhitespace()
        guard index < chars.count else {
            throw SafeMathError.invalidSyntax("Expected a number or '('")
        }

        if chars[index] == "(" {
            index += 1
            let inner = try parseExpression()
            skipWhitespace()
            guard index < chars.count && chars[index] == ")" else {
                throw SafeMathError.invalidSyntax("Missing closing ')'")
            }
            index += 1
            return inner
        }

        // Check for sqrt(...)
        if index + 4 <= chars.count && String(chars[index..<(index + 4)]).lowercased() == "sqrt" {
            index += 4
            skipWhitespace()
            guard index < chars.count && chars[index] == "(" else {
                throw SafeMathError.invalidSyntax("Expected '(' after sqrt")
            }
            index += 1
            let inner = try parseExpression()
            skipWhitespace()
            guard index < chars.count && chars[index] == ")" else {
                throw SafeMathError.invalidSyntax("Missing closing ')' for sqrt")
            }
            index += 1
            return sqrt(inner)
        }

        // Parse number
        let start = index
        var hasDot = false
        while index < chars.count {
            let c = chars[index]
            if c.isNumber {
                index += 1
            } else if c == "." && !hasDot {
                hasDot = true
                index += 1
            } else {
                break
            }
        }

        guard index > start, let number = Double(String(chars[start..<index])) else {
            throw SafeMathError.invalidSyntax("Expected number near '\(chars[index])'")
        }
        return number
    }
}
