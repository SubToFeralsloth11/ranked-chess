#!/bin/bash
# Exports the web build to build/web and adds Stockfish + PeerJS next to it.
# Usage: tools/build_web.sh            (export only)
#        tools/build_web.sh --deploy   (export, then publish to the gh-pages branch)
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT="$PWD"

python3 tools/make_presets.py
rm -rf build/web
mkdir -p build/web
~/.agents/bin/heavy 600 godot --headless --path . --export-release "Web" build/web/index.html
cp web/vendor/* build/web/
touch build/web/.nojekyll
ls -la build/web

if [[ "${1:-}" == "--deploy" ]]; then
	TMP=$(mktemp -d)
	git worktree add -f "$TMP" gh-pages 2>/dev/null || {
		git worktree add -f --detach "$TMP"
		(cd "$TMP" && git checkout --orphan gh-pages && git rm -rfq . || true)
	}
	(cd "$TMP" && find . -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} + && cp -R "$ROOT/build/web/." . \
		&& git add -A && git commit -qm "Deploy web build $(date -u +%Y-%m-%dT%H:%MZ)" && git push -q -u origin gh-pages)
	git worktree remove --force "$TMP"
	echo "Deployed to gh-pages"
fi
