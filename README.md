# Aster Benchmark: Apple Intelligence vs. Cloud AI Summarization

Inputs, outputs, scripts, and scoring for our June 2026 benchmark comparing Apple Intelligence Foundation Models against Claude and GPT-4 on transcript summarization.

**Interactive report:** https://share.asterlabs.app/v/ast_vw_64ad30ad4d0783fb6407c239
**Aster:** https://asterlabs.dev

---

## What we tested

7 model variants across 4 real-world transcript types:

| Input | Type |
|-------|------|
| `01-meeting-notes` | Product sync -- structured, action-item-rich, single speaker |
| `02-podcast-transcript` | Indie Hackers interview -- two speakers, conversational |
| `03-technical-walkthrough` | Tutorial -- dense step-by-step instructions, single speaker |
| `04-strategy-discussion` | Investor strategy call -- numbers-heavy, single speaker |

| Model | Variant |
|-------|---------|
| Apple Intelligence | Default (`run-apple.swift`) |
| Apple Intelligence | Structured JSON output (`run-apple-structured.swift`) |
| Apple Intelligence | Chunk + synthesize (`run-apple-chunked.swift`) |
| Claude Haiku | `claude-haiku-4-5-20251001` |
| Claude Sonnet | `claude-sonnet-4-6` |
| Claude Opus | `claude-opus-4-8` (also used as judge/baseline) |
| GPT-4o | `gpt-4o` |

---

## Results

Scores out of 50, relative to Opus (100% baseline). 5 dimensions x 10 pts each: key point coverage, action item accuracy, information reconstruction, conciseness, hallucination check.

| Model | Meeting | Podcast | Technical | Strategy | Avg |
|-------|---------|---------|-----------|----------|-----|
| Apple (default) | 36 | 30 | 32 | 36 | 33.5 (67%) |
| Apple (structured) | 39 | 28 | 35 | 0* | ~34 (68%) |
| Apple (chunked) | 40 | 25 | 36 | 44 | 36 (73%) |
| GPT-4o | 43 | 42 | 44 | 44 | 43.25 (87%) |
| Claude Haiku | 44 | 44 | 43 | 44 | 43.75 (88%) |
| Claude Sonnet | 46 | 46 | 46 | 47 | 46.25 (93%) |
| Claude Opus | 50 | 50 | 50 | 50 | 50 (100%) |

*Apple structured output produced a blank result on the strategy discussion.

---

## Repo layout

```
inputs/                      # The 4 transcript inputs fed to every model
outputs/
  apple/                     # Apple Intelligence default
  apple-structured/
  apple-chunked/
  haiku/
  sonnet/
  opus/
  gpt-4o/
results/
  judging-results.md         # Raw Sonnet scoring with per-dimension reasoning
  final-results.md           # Aggregated scorecard + key findings
  benchmark-report.html      # Self-contained interactive report
run-apple.swift              # Apple default -- LanguageModelSession
run-apple-structured.swift   # Apple JSON output prompting
run-apple-chunked.swift      # Apple map-reduce with speaker-aware splitting
run-api-models.py            # Claude + GPT-4o via API
inputs/00-judge-prompt.txt   # Scoring prompt used by the judge model
```

---

## Running it yourself

### Apple Intelligence (requires macOS 26 + Apple Silicon)

```bash
swift run-apple.swift inputs/01-meeting-notes.txt
swift run-apple-chunked.swift inputs/02-podcast-transcript.txt
```

### Cloud models

```bash
pip install anthropic openai
ANTHROPIC_API_KEY=... OPENAI_API_KEY=... python run-api-models.py
```

---

## Methodology notes

- **Judge:** Opus output is the 100% baseline. Scoring was performed by Sonnet (see `inputs/00-judge-prompt.txt`). Sonnet's own scores should be treated as qualitative.
- **Apple access:** `LanguageModelSession` from the Foundation Models framework, macOS 26 Tahoe developer beta, Apple Silicon.
- **Same prompt:** All models received identical system and user prompts. Apple variants differ only in output structure and chunking strategy.
- **Limitation:** Opus-as-judge may favor Claude's output style. Single run per model -- no averaging across seeds.
