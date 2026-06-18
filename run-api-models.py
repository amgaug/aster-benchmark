#!/usr/bin/env python3
"""
run-api-models.py
Runs all 4 benchmark inputs through Claude Haiku, Sonnet, Opus, and GPT-4o.
Saves outputs to benchmark/outputs/<model>/

Usage:
  export ANTHROPIC_API_KEY="sk-ant-..."
  export OPENAI_API_KEY="sk-..."
  python3 run-api-models.py
"""

import os
import sys
from pathlib import Path

try:
    import anthropic
except ImportError:
    print("Installing anthropic...")
    os.system(f"{sys.executable} -m pip install anthropic --quiet")
    import anthropic

try:
    import openai
except ImportError:
    print("Installing openai...")
    os.system(f"{sys.executable} -m pip install openai --quiet")
    import openai

SYSTEM_PROMPT = """You are a precise summarization assistant. Given a transcript or document, produce a structured summary with three sections:

KEY POINTS: The most important facts, insights, and topics covered. Be thorough — do not omit significant details.

ACTION ITEMS: Any tasks, decisions, deadlines, or owners mentioned. If none, write "None."

DECISIONS MADE: Any conclusions, choices, or commitments that were reached. If none, write "None."

Do not add information not present in the source. Do not pad or repeat yourself."""

ANTHROPIC_MODELS = {
    "haiku":  "claude-haiku-4-5-20251001",
    "sonnet": "claude-sonnet-4-6",
    "opus":   "claude-opus-4-8",
}

OPENAI_MODELS = {
    "gpt-4o": "gpt-4o",
}

BASE = Path(__file__).parent
INPUTS = BASE / "inputs"
OUTPUTS = BASE / "outputs"

def summarize_anthropic(client, model_id, text):
    response = client.messages.create(
        model=model_id,
        max_tokens=2048,
        system=SYSTEM_PROMPT,
        messages=[{"role": "user", "content": text}]
    )
    return response.content[0].text

def summarize_openai(client, model_id, text):
    response = client.chat.completions.create(
        model=model_id,
        max_tokens=2048,
        messages=[
            {"role": "system", "content": SYSTEM_PROMPT},
            {"role": "user", "content": text}
        ]
    )
    return response.choices[0].message.content

def main():
    anthropic_key = os.environ.get("ANTHROPIC_API_KEY")
    openai_key = os.environ.get("OPENAI_API_KEY")

    if not anthropic_key:
        print("Error: ANTHROPIC_API_KEY not set")
        sys.exit(1)
    if not openai_key:
        print("Warning: OPENAI_API_KEY not set — skipping GPT-4o")

    ac = anthropic.Anthropic(api_key=anthropic_key)
    oc = openai.OpenAI(api_key=openai_key) if openai_key else None

    inputs = sorted(INPUTS.glob("0[1-4]-*.txt"))

    for model_name, model_id in ANTHROPIC_MODELS.items():
        out_dir = OUTPUTS / model_name
        out_dir.mkdir(parents=True, exist_ok=True)
        for inp in inputs:
            out_file = out_dir / inp.name
            if out_file.exists():
                print(f"  Skipping {model_name}/{inp.name} (already exists)")
                continue
            print(f"  {model_name}: {inp.stem}...", end=" ", flush=True)
            text = inp.read_text()
            summary = summarize_anthropic(ac, model_id, text)
            out_file.write_text(summary)
            print("done")

    if oc:
        for model_name, model_id in OPENAI_MODELS.items():
            out_dir = OUTPUTS / model_name
            out_dir.mkdir(parents=True, exist_ok=True)
            for inp in inputs:
                out_file = out_dir / inp.name
                if out_file.exists():
                    print(f"  Skipping {model_name}/{inp.name} (already exists)")
                    continue
                print(f"  {model_name}: {inp.stem}...", end=" ", flush=True)
                text = inp.read_text()
                summary = summarize_openai(oc, model_id, text)
                out_file.write_text(summary)
                print("done")

    print("\nAll done. Outputs saved to benchmark/outputs/")
    print("Paste the outputs back to Claude for the judging pass.")

if __name__ == "__main__":
    main()
