#!/bin/bash
# Run once in a fresh copy of the repository: fetches what the build needs and
# makes the files that are not saved because they can be made again.
set -e
cd "$(dirname "$0")"

# Lune runs the build and the tests outside of Roblox
if ! tools/bin/lune --version 2>/dev/null | grep -q "0\.11\.2"; then
	mkdir -p tools/bin
	curl -fsSL -o tools/lune.zip https://github.com/lune-org/lune/releases/download/v0.11.2/lune-0.11.2-linux-x86_64.zip
	echo "319d7ffaca3a0c18ce3bea918f05a9c4d92baec66b9dde4b497d528bdead6b7e  tools/lune.zip" | sha256sum -c --quiet -
	unzip -o -q tools/lune.zip -d tools/bin
	rm tools/lune.zip
fi
python3 -m pip install -q -r requirements.txt

mkdir -p mesh grimedata
python3 grime.py                # dirt and soft shadows
tools/bin/lune run unpack.luau  # the detailed people, out of the finished game file
echo "ready: bash mk.sh builds the game, bash runall.sh tests it"
