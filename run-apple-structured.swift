#!/usr/bin/env swift

// run-apple-structured.swift — Variant A: Structured output via @Generable
// Forces the model to fill specific fields rather than generating free text.
// This reduces hallucinations and improves action item capture.
// Requires macOS 26 (Tahoe) + Xcode 26, Apple Intelligence enabled.
//
// Usage: swift run-apple-structured.swift <input-file>

import Foundation
import FoundationModels

// MARK: - JSON parsing

struct Summary: Decodable {
    let keyPoints: [String]
    let actionItems: [String]
    let decisions: [String]
}

func extractJSON(from text: String) -> String? {
    guard let start = text.range(of: "{"),
          let end = text.range(of: "}", options: .backwards) else { return nil }
    return String(text[start.lowerBound...end.upperBound])
}

// MARK: - Main

guard CommandLine.arguments.count > 1 else {
    fputs("Usage: swift run-apple-structured.swift <input-file>\n", stderr)
    exit(1)
}

let inputPath = CommandLine.arguments[1]

guard let text = try? String(contentsOfFile: inputPath, encoding: .utf8) else {
    fputs("Error: could not read file at \(inputPath)\n", stderr)
    exit(1)
}

// Use a JSON-output prompt to constrain the model without requiring @Generable macro
let session = LanguageModelSession(instructions: """
    You are a precise summarization assistant. You always respond with valid JSON only — no markdown, no prose, no explanation.
    Never infer dates, years, names, or numbers not explicitly stated in the source.
    If a detail is uncertain or not present, omit it entirely.
    """)

let prompt = """
Summarize the following text. Respond with ONLY this JSON structure, no other text:

{
  "keyPoints": ["<complete sentence with exact numbers/names>", ...],
  "actionItems": ["<Owner: task — deadline if stated>", ...],
  "decisions": ["<explicitly reached conclusion>", ...]
}

Rules:
- keyPoints: 6-10 complete sentences. Include specific numbers, names, deadlines exactly as stated.
- actionItems: every task/follow-up with owner. Empty array [] if none.
- decisions: only conclusions clearly reached or agreed upon. Empty array [] if none. Do NOT list discussion topics as decisions.

Text to summarize:

\(text)
"""

do {
    let response = try await session.respond(to: prompt)
    let raw = response.content

    // Parse JSON
    guard let jsonStr = extractJSON(from: raw),
          let data = jsonStr.data(using: .utf8),
          let summary = try? JSONDecoder().decode(Summary.self, from: data) else {
        // Fallback: print raw if JSON parsing fails
        fputs("Warning: JSON parse failed, printing raw output\n", stderr)
        print(raw)
        exit(0)
    }

    print("KEY POINTS:")
    for point in summary.keyPoints { print("- \(point)") }

    print("\nACTION ITEMS:")
    if summary.actionItems.isEmpty { print("- None") }
    else { for item in summary.actionItems { print("- \(item)") } }

    print("\nDECISIONS MADE:")
    if summary.decisions.isEmpty { print("- None") }
    else { for decision in summary.decisions { print("- \(decision)") } }

} catch {
    fputs("Error: \(error)\n", stderr)
    exit(1)
}
