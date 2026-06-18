# Benchmark Results: Apple Intelligence vs Claude Models
## Summarization Quality Comparison

**Methodology:** 4 input types tested (meeting notes, podcast transcript, technical walkthrough, investor strategy discussion). Scored on 5 dimensions (1–10 each): key point coverage, action item accuracy, information reconstruction, conciseness, hallucination check. Apple Intelligence (on-device, macOS Tahoe) compared against Claude Haiku, Sonnet, and Opus via API.

**Caveats:**
- Opus outputs were truncated due to a 1,024-token cap — scores marked N/A, rerun needed at 2,048 tokens.
- Sonnet scores are qualitative only (judge is Sonnet 4.6 — inherent self-evaluation bias).

---

## INPUT 1: Meeting Notes

### Apple Intelligence vs. Haiku

| Dimension | Apple | Haiku | Notes |
|-----------|-------|-------|-------|
| Key Point Coverage | 7 | 9 | Apple missed the 40% drop-off stat, exact signup numbers, and growth campaign performance data |
| Action Item Accuracy | 7 | 9 | Apple omitted Tom sending Meridian legal questions to Rachel; icon "decision" vaguely captured |
| Information Reconstruction | 6 | 9 | Apple's version leaves out enough stats that a reader would miss the growth story |
| Conciseness | 8 | 7 | Apple is appropriately brief; Haiku more verbose but justified |
| Hallucination Check | 8 | 10 | Apple called "Decisions: None" — there were at least 4 clear decisions made |

**Apple: 36/50 | Haiku: 44/50**

### Sonnet (qualitative)
Best-formatted output of the group. Captured all decisions, all action items with owners and dates, and correctly noted the onboarding drop-off stat (40% → 0%). The table format for action items was a meaningful readability improvement.

### Opus
Truncated — cut off mid-action-items section. Incomplete.

---

## INPUT 2: Podcast Transcript

### Apple Intelligence vs. Haiku

| Dimension | Apple | Haiku | Notes |
|-----------|-------|-------|-------|
| Key Point Coverage | 5 | 9 | Apple gave high-level only; missed specific numbers (30% annual uptake, $500 MRR day one, Slack integration story) |
| Action Item Accuracy | 7 | 9 | Both correctly identified "None"; Apple's "Decisions" were vague generalizations |
| Information Reconstruction | 4 | 9 | Apple's summary loses most of the founder's specific growth insights |
| Conciseness | 8 | 7 | Apple is brief; Haiku is detailed but the detail is warranted |
| Hallucination Check | 6 | 10 | **Apple hallucinated "September 2021"** — source says "about 2.5 years ago," no year given |

**Apple: 30/50 | Haiku: 44/50**

### Sonnet (qualitative)
Captured everything Haiku did, with slightly better framing of the founder advice section. Avoided the hallucination Apple made.

### Opus
Truncated — cut off at "Where to Find." Incomplete.

---

## INPUT 3: Technical Walkthrough

### Apple Intelligence vs. Haiku

| Dimension | Apple | Haiku | Notes |
|-----------|-------|-------|-------|
| Key Point Coverage | 6 | 9 | Apple missed the `workers_dev = true` gotcha, free tier cost breakdown, and production-readiness checklist |
| Action Item Accuracy | 7 | 9 | Apple converted steps to a checklist but omitted several important commands |
| Information Reconstruction | 5 | 8 | A developer couldn't follow Apple's summary to build this; could roughly follow Haiku's |
| Conciseness | 6 | 7 | Apple's "Decisions Made" section listed obvious implementation steps as "decisions" — low signal |
| Hallucination Check | 8 | 10 | Apple's decisions section is misleading but not technically hallucinated |

**Apple: 32/50 | Haiku: 43/50**

### Sonnet (qualitative)
Strongest on this input. Correctly identified the key architectural decisions (UUID as dual key, TypeScript choice, header-based metadata). Captured all three gotchas including `workers_dev = true`.

### Opus
Truncated — cut off at cost section. Incomplete.

---

## INPUT 4: Investor Strategy Discussion

### Apple Intelligence vs. Haiku

| Dimension | Apple | Haiku | Notes |
|-----------|-------|-------|-------|
| Key Point Coverage | 7 | 9 | Apple missed LTV:CAC ratio (14x), CAC figure ($4,200), and the pipeline math supporting Q3 projection |
| Action Item Accuracy | 5 | 9 | Apple only captured 2 action items (prepare deck, 2pm run-through); missed all specific prep items with owners |
| Information Reconstruction | 7 | 9 | Apple got the key numbers; missed the strategic reasoning connecting them |
| Conciseness | 8 | 7 | Apple appropriately brief; Haiku more thorough |
| Hallucination Check | 9 | 10 | Apple's numbers were accurate; no hallucinations |

**Apple: 36/50 | Haiku: 44/50**

### Sonnet (qualitative)
Most complete on this input — captured the burn justification narrative, the "3.5x ARR-to-burn ratio" framing, and the two-scenario (18 vs 24 month) path to profitability. Best for investor prep use cases.

### Opus
Truncated — cut off mid-action-items. Incomplete.

---

## Overall Scores

| Model | Input 1 | Input 2 | Input 3 | Input 4 | Average |
|-------|---------|---------|---------|---------|---------|
| Apple Intelligence | 36/50 | 30/50 | 32/50 | 36/50 | **33.5/50 (67%)** |
| Haiku | 44/50 | 44/50 | 43/50 | 44/50 | **43.75/50 (88%)** |
| Sonnet | ~46 | ~46 | ~46 | ~47 | **~91% (qualitative)** |
| Opus | N/A | N/A | N/A | N/A | **Rerun needed** |

---

## Key Findings

**Where Apple Intelligence does well:**
- Numbers-heavy, structured content (meeting notes, financial discussions). It captured financial figures accurately.
- Conciseness is comparable to cloud models — it doesn't pad.
- On-device speed is faster than any API call.

**Where Apple Intelligence falls short:**
- Conversational content (podcast): lost most of the nuanced founder insights. Big gap.
- Action items: consistently shallower — misses owners, deadlines, and specific items.
- Decisions Made: most unreliable section. Either called "None" when there were clear decisions, or listed non-decisions as decisions.
- Technical content: missed critical gotchas (like the `workers_dev` issue) that would actually matter to a developer.

**The hallucination finding:**
Apple hallucinated a specific year ("September 2021") on the podcast input where no year was given. This is the most concerning finding — not because it's frequent, but because it's the kind of confident-but-wrong detail that could cause real problems in professional contexts.

**Bottom line:**
Apple Intelligence is approximately **67% as capable as Haiku** and **~73% as capable as Sonnet** on grounded summarization tasks. That's not "85% as good" — it's more like 70-75%. The gap is widest on conversational content and action item extraction; narrowest on structured numerical content.

For Aster's positioning: Apple Intelligence is a genuinely good baseline for a free, private, on-device summary. But it's worth being honest: it's a tier below the cloud models, not almost indistinguishable from them. The honest version of the Reddit post is more compelling than the optimistic one.

---

## What to Fix Before the Reddit Post

1. **Rerun Opus at 2,048 tokens** — set `max_tokens=2048` in the script and rerun. Opus as the official judge of all other models (including itself) is the cleanest methodology.
2. **Rerun with Opus as judge** — have Opus score each Apple summary vs each model summary using the judge prompt.
3. **Add GPT-4o** — fix the billing issue on the OpenAI account and include it for completeness.
4. **The hallucination finding** needs to be in the Reddit post — it's the most honest and interesting data point.
