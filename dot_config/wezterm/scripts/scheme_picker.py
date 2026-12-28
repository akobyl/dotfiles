#!/usr/bin/env python3
"""fzf palette previews; only an accepted selection emits a WezTerm user variable."""

import argparse
import base64
import json
import os
from pathlib import Path
import re
import shlex
import subprocess
import sys

RESET = "\x1b[0m"


def rgb(value, fallback):
    value = value or fallback
    if not re.fullmatch(r"#[0-9a-fA-F]{6}", value):
        value = fallback
    return ";".join(str(int(value[i:i + 2], 16)) for i in (1, 3, 5))


def preview(entry):
    bg = rgb(entry.get("background"), "#202020")
    fg = rgb(entry.get("foreground"), "#e0e0e0")
    base = f"\x1b[48;2;{bg}m\x1b[38;2;{fg}m"
    width = max(24, min(int(os.environ.get("FZF_PREVIEW_COLUMNS", "72")), 100))

    def line(text=""):
        print(base + text.ljust(width) + RESET)

    line()
    line("  " + entry["name"])
    line("  " + "─" * (width - 4))
    line("  The quick brown fox jumps over the lazy dog.")
    line("  0123456789  !@#$%^&*()  -> => != ==")
    line()
    ansi = entry.get("ansi") or []
    brights = entry.get("brights") or []
    for palette in (ansi, brights):
        swatches = "  " + "".join(
            f"\x1b[48;2;{rgb(color, '#808080')}m    " for color in palette
        )
        line(swatches + base)
    line()
    for index, text in (
        (2, "$ git status --short"),
        (6, "local theme = { name = 'WezTerm', preview = true }"),
        (3, "function greet(name)"),
        (5, "    return 'Hello, ' .. name"),
        (3, "end"),
        (1, "error: example diagnostic"),
    ):
        color = rgb(ansi[index] if len(ansi) > index else None, "#e0e0e0")
        line(f"  \x1b[38;2;{color}m{text}" + base)
    line()
    line("  Enter: save theme   Esc: cancel")


def pick(entries, path, fzf="fzf"):
    command = shlex.join([sys.executable, str(Path(__file__).resolve()), "--data", str(path), "--preview"])
    env = dict(os.environ)
    # User fzf bindings/options should not change the protocol or run side effects here.
    env.pop("FZF_DEFAULT_OPTS", None)
    env.pop("FZF_DEFAULT_OPTS_FILE", None)
    result = subprocess.run(
        [fzf, "--layout=reverse", "--border", "--delimiter=\t", "--with-nth=2..",
         "--prompt=Theme > ", "--header=Enter saves · Esc cancels",
         "--preview", command + " {1}", "--preview-window=right:60%:wrap"],
        input="".join(f"{i}\t{entry['name']}\n" for i, entry in enumerate(entries)),
        stdout=subprocess.PIPE, text=True, env=env, check=False,
    )
    if result.returncode in (1, 130):
        return None
    if result.returncode != 0:
        raise RuntimeError(f"fzf exited with status {result.returncode}")
    selected = result.stdout.split("\t", 1)[0]
    if not selected.isdigit() or not 0 <= int(selected) < len(entries):
        raise RuntimeError("Invalid picker selection")
    return entries[int(selected)]["name"]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--data", type=Path, required=True)
    parser.add_argument("--fzf", default="fzf")
    parser.add_argument("--preview", type=int)
    args = parser.parse_args()
    if args.preview is not None:
        entries = json.loads(args.data.read_text())
        preview(entries[args.preview])
        return
    try:
        entries = json.loads(args.data.read_text())
        name = pick(entries, args.data, args.fzf)
        if name is not None:
            encoded = base64.b64encode(name.encode()).decode()
            print(f"\x1b]1337;SetUserVar=color_scheme={encoded}\x07", end="", flush=True)
    except (OSError, ValueError, RuntimeError) as error:
        print(f"Theme picker: {error}", file=sys.stderr)
        return 1
    finally:
        args.data.unlink(missing_ok=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
