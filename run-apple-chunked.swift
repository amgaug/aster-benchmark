#!/usr/bin/env swift

// run-apple-chunked.swift — Variant B: Chunk + synthesis pass
// Splits long inputs into ~400 word semantic chunks, summarizes each,
// then runs a final synthesis pass over the chunk summaries.
// Better for conversational/long-form content where detail gets lost.
//
// Usage: swift run-apple-chunked.swift <input-file>

import Foundation
import FoundationModels

// MARK: - Speaker detection

struct SpeakerContext {
    let speakers: [String]  // e.g. ["Jordan", "Ramona"]
    let roles: [String: String]  // e.g. ["Jordan": "host/interviewer", "Ramona": "guest/founder"]
}

func detectSpeakers(in text: String) -> SpeakerContext? {
    // Detect "Name: " patterns at line starts
    let lines = text.components(separatedBy: "\n")
    var speakerCounts: [String: Int] = [:]
    let speakerPattern = try? NSRegularExpression(pattern: #"^([A-Z][a-z]+(?:\s[A-Z][a-z]+)?):\s"#)

    for line in lines {
        let range = NSRange(line.startIndex..., in: line)
        if let match = speakerPattern?.firstMatch(in: line, range: range),
           let nameRange = Range(match.range(at: 1), in: line) {
            let name = String(line[nameRange])
            speakerCounts[name, default: 0] += 1
        }
    }

    // Need at least 2 speakers with meaningful turn counts to be a conversation
    let activeSpeakers = speakerCounts.filter { $0.value >= 3 }.keys.sorted()
    guard activeSpeakers.count >= 2 else { return nil }

    // Heuristic: speaker with fewer turns is likely the host/interviewer
    let sorted = activeSpeakers.sorted { speakerCounts[$0, default: 0] < speakerCounts[$1, default: 0] }
    var roles: [String: String] = [:]
    roles[sorted[0]] = "host/interviewer"
    roles[sorted[1]] = "guest/main speaker"
    for speaker in sorted.dropFirst(2) {
        roles[speaker] = "participant"
    }

    return SpeakerContext(speakers: activeSpeakers, roles: roles)
}

// MARK: - Chunker

func chunkBySpeakerTurns(_ text: String, targetWords: Int = 400, context: SpeakerContext) -> [String] {
    let speakerPattern = try? NSRegularExpression(pattern: #"^([A-Z][a-z]+(?:\s[A-Z][a-z]+)?):\s"#)
    let lines = text.components(separatedBy: "\n")

    // Group lines into turns
    var turns: [(speaker: String, lines: [String])] = []
    var currentSpeaker = ""
    var currentLines: [String] = []

    for line in lines {
        let range = NSRange(line.startIndex..., in: line)
        if let match = speakerPattern?.firstMatch(in: line, range: range),
           let nameRange = Range(match.range(at: 1), in: line),
           context.speakers.contains(String(line[nameRange])) {
            if !currentLines.isEmpty {
                turns.append((speaker: currentSpeaker, lines: currentLines))
            }
            currentSpeaker = String(line[nameRange])
            currentLines = [line]
        } else {
            currentLines.append(line)
        }
    }
    if !currentLines.isEmpty {
        turns.append((speaker: currentSpeaker, lines: currentLines))
    }

    // Group turns into chunks by word count
    var chunks: [String] = []
    var currentChunkTurns: [(speaker: String, lines: [String])] = []
    var currentWordCount = 0

    for turn in turns {
        let turnText = turn.lines.joined(separator: "\n")
        let wordCount = turnText.split(separator: " ").count
        if currentWordCount + wordCount > targetWords && !currentChunkTurns.isEmpty {
            chunks.append(currentChunkTurns.flatMap { $0.lines }.joined(separator: "\n"))
            currentChunkTurns = [turn]
            currentWordCount = wordCount
        } else {
            currentChunkTurns.append(turn)
            currentWordCount += wordCount
        }
    }
    if !currentChunkTurns.isEmpty {
        chunks.append(currentChunkTurns.flatMap { $0.lines }.joined(separator: "\n"))
    }

    return chunks
}

func chunkText(_ text: String, targetWords: Int = 400) -> [String] {
    var sentences: [String] = []
    var current = ""

    for char in text {
        current.append(char)
        if (char == "." || char == "?" || char == "!") && current.count > 20 {
            sentences.append(current.trimmingCharacters(in: .whitespaces))
            current = ""
        } else if current.hasSuffix("\n\n") {
            let trimmed = current.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty { sentences.append(trimmed) }
            current = ""
        }
    }
    if !current.trimmingCharacters(in: .whitespaces).isEmpty {
        sentences.append(current.trimmingCharacters(in: .whitespaces))
    }

    var chunks: [String] = []
    var currentChunk: [String] = []
    var currentWordCount = 0

    for sentence in sentences {
        let wordCount = sentence.split(separator: " ").count
        if currentWordCount + wordCount > targetWords && !currentChunk.isEmpty {
            chunks.append(currentChunk.joined(separator: " "))
            currentChunk = [sentence]
            currentWordCount = wordCount
        } else {
            currentChunk.append(sentence)
            currentWordCount += wordCount
        }
    }
    if !currentChunk.isEmpty { chunks.append(currentChunk.joined(separator: " ")) }

    return chunks
}

// MARK: - Main

guard CommandLine.arguments.count > 1 else {
    fputs("Usage: swift run-apple-chunked.swift <input-file>\n", stderr)
    exit(1)
}

let inputPath = CommandLine.arguments[1]

guard let text = try? String(contentsOfFile: inputPath, encoding: .utf8) else {
    fputs("Error: could not read file at \(inputPath)\n", stderr)
    exit(1)
}

let wordCount = text.split(separator: " ").count

// Detect if this is a multi-speaker conversation
let speakerContext = detectSpeakers(in: text)
let chunks: [String]
var speakerHeader = ""

if let ctx = speakerContext {
    chunks = chunkBySpeakerTurns(text, targetWords: 400, context: ctx)
    let roleList = ctx.speakers.map { "\($0) (\(ctx.roles[$0] ?? "participant"))" }.joined(separator: ", ")
    speakerHeader = "Speaker context: \(roleList). Attribute all product details, decisions, and history to the correct speaker."
    fputs("[Speaker-aware: \(ctx.speakers.joined(separator: ", ")) — \(chunks.count) chunks, ~\(wordCount) words]\n", stderr)
} else {
    chunks = chunkText(text)
    fputs("[\(chunks.count) chunks, ~\(wordCount) words total]\n", stderr)
}

// If short enough to fit in one pass, just run directly
if chunks.count <= 1 {
    let session = LanguageModelSession(instructions: """
        Extract key points, action items, and decisions exactly as stated. Do not infer or add details.
        \(speakerHeader)
        """)
    let response = try await session.respond(to: text)
    print(response.content)
    exit(0)
}

// Map pass: summarize each chunk
var chunkSummaries: [String] = []

for (i, chunk) in chunks.enumerated() {
    fputs("  Summarizing chunk \(i + 1)/\(chunks.count)...\n", stderr)
    let instructions = """
        You are summarizing one section of a larger document.
        \(speakerHeader.isEmpty ? "" : speakerHeader + "\n")Extract: key facts with exact numbers/names, any action items, any decisions reached.
        Be thorough — details will be combined with other sections later.
        Do not add information not present in this section. Do not infer dates, years, or facts not explicitly stated.
        """
    let session = LanguageModelSession(instructions: instructions)
    let response = try await session.respond(to: chunk)
    chunkSummaries.append("--- Section \(i + 1) ---\n\(response.content)")
}

// Reduce pass: synthesize chunk summaries into final output
fputs("  Running synthesis pass...\n", stderr)
let combined = chunkSummaries.joined(separator: "\n\n")

let synthesisSession = LanguageModelSession(instructions: """
    You are given summaries of multiple sections of a single document.
    Combine them into one unified summary with three sections:

    KEY POINTS: All important facts, insights, and topics. Include specific numbers and names.
    ACTION ITEMS: Every task with owner and deadline. Write "None" if absent.
    DECISIONS MADE: Only explicitly reached conclusions. Write "None" if absent.

    Remove duplicates. Preserve all specific details. Do not add anything not in the section summaries.
    """)

let finalResponse = try await synthesisSession.respond(
    to: "Combine these section summaries:\n\n\(combined)"
)

print(finalResponse.content)
