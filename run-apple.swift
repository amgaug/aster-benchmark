#!/usr/bin/env swift

// run-apple.swift
// Usage: swift run-apple.swift <input-file>
// Requires macOS 26 (Tahoe) with Apple Intelligence enabled

import Foundation
import FoundationModels

guard CommandLine.arguments.count > 1 else {
    print("Usage: swift run-apple.swift <input-file>")
    exit(1)
}

let inputPath = CommandLine.arguments[1]

guard let text = try? String(contentsOfFile: inputPath, encoding: .utf8) else {
    print("Error: could not read file at \(inputPath)")
    exit(1)
}

let session = LanguageModelSession(instructions: """
    You are a precise summarization assistant. Given a transcript or document, produce a structured summary with three sections:

    KEY POINTS: The most important facts, insights, and topics covered. Be thorough — do not omit significant details.

    ACTION ITEMS: Any tasks, decisions, deadlines, or owners mentioned. If none, write "None."

    DECISIONS MADE: Any conclusions, choices, or commitments that were reached. If none, write "None."

    Do not add information not present in the source. Do not pad or repeat yourself.
    """)

do {
    let response = try await session.respond(to: text)
    print(response.content)
} catch {
    print("Error: \(error)")
    exit(1)
}
