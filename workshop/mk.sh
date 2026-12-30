#!/bin/bash
# builds out/TheLastExamination.rbxl
set -e
cd "$(dirname "$0")"
mkdir -p out
python3 data.py >/dev/null
python3 patch_story.py
tools/bin/lune run build.luau | tail -1
