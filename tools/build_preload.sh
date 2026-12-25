#!/usr/bin/env bash
# build_preload.sh : play each chapter's start once and write data/preload.json, the files Game.stream_chapter
# reads ahead on worker threads. Run after adding or replacing models. Needs the test copy made by review/scripts/sync.sh.
cd "$(dirname "$0")/.."
for c in ${1:-1 2 3 4 5 6 7 8 9 10}; do BOT_NOSTREAM=1 bash review/scripts/run.sh "pre$c" "preload:$c" 5 120; done
python -I - <<'PY'
import json, os
out = json.load(open("data/preload.json")) if os.path.exists("data/preload.json") else {}
for c in range(1, 11):
    log = f"review/clips/pre{c}.log"
    if os.path.exists(log):
        got = [l.split(" ", 1)[1].strip() for l in open(log, encoding="utf-8", errors="replace") if l.startswith("PRELOAD ")]
        if got: out[str(c)] = got
json.dump(out, open("data/preload.json", "w", newline="\n"), indent=0)
print({k: len(v) for k, v in out.items()})
PY
