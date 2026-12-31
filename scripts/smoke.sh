#!/bin/sh
# smoke.sh — end-to-end check of bmuse against the Lost Tech Museum checkout.
#   BIN=./target/bmuse MUSEUM_DIR=/path/to/lost-tech-museum scripts/smoke.sh
set -eu

BIN="${BIN:-./target/bmuse}"
MUSEUM="${MUSEUM_DIR:-$HOME/.hermes/profiles/libraressa/workspace/lost-tech-museum}"
TMP="${TMPDIR:-/tmp}/bmuse-smoke.$$"
mkdir -p "$TMP"
trap 'rm -rf "$TMP"' EXIT

fail() { echo "SMOKE FAIL: $*" >&2; exit 1; }

[ -x "$BIN" ] || fail "no binary at $BIN (build: blood build bmuse.main -o target/bmuse)"

echo "[1] check: archive validates"
"$BIN" check --museum "$MUSEUM" > "$TMP/check.txt" || fail "check failed: $(cat "$TMP/check.txt")"
grep -q '^ok: 3 digests, 83 entries, 0 problems' "$TMP/check.txt" || fail "check summary: $(cat "$TMP/check.txt")"

echo "[2] build: hub, 3 digest pages, search page + index"
"$BIN" build --museum "$MUSEUM" --out "$TMP/site" > "$TMP/build.txt" || fail "build failed"
grep -q '^built 6 files, 83 entries' "$TMP/build.txt" || fail "build summary: $(cat "$TMP/build.txt")"
for f in index.html search.html search.json digests/rfc-graveyard/index.html digests/lost-ideas-1980s-2000s/index.html digests/portfolio-review/index.html; do
  [ -s "$TMP/site/$f" ] || fail "missing output $f"
done
grep -q 'id="c-ipmulticast"' "$TMP/site/digests/rfc-graveyard/index.html" || fail "entry anchor #c-ipmulticast"
[ "$(grep -c 'id="c-' "$TMP/site/digests/rfc-graveyard/index.html")" -eq 15 ] || fail "rfc-graveyard anchors != 15"
[ "$(grep -c 'id="c-' "$TMP/site/digests/lost-ideas-1980s-2000s/index.html")" -eq 35 ] || fail "lost-ideas anchors != 35"
[ "$(grep -c 'id="c-' "$TMP/site/digests/portfolio-review/index.html")" -eq 33 ] || fail "portfolio-review anchors != 33"
grep -q '<h2>Находки (15)</h2>' "$TMP/site/digests/rfc-graveyard/index.html" || fail "entry count heading"
grep -q '<h2>Что вернуть</h2>' "$TMP/site/digests/rfc-graveyard/index.html" || fail "pitches section"
grep -q 'Ценность:</b> 5/5' "$TMP/site/digests/portfolio-review/index.html" || fail "portfolio value rendered"
grep -q '"u":"digests/rfc-graveyard/index.html#c-ipmulticast"' "$TMP/site/search.json" || fail "search.json entry url"
[ "$(grep -o '"u":"digests/' "$TMP/site/search.json" | wc -l)" -eq 83 ] || fail "search.json document count != 83"
grep -q 'search.json' "$TMP/site/search.html" || fail "search page does not load search.json"

echo "[3] deterministic rebuild (byte-identical output)"
"$BIN" build --museum "$MUSEUM" --out "$TMP/site2" > /dev/null
diff -r "$TMP/site" "$TMP/site2" > /dev/null || fail "two builds differ"

echo "[4] search CLI"
"$BIN" search --museum "$MUSEUM" multicast --limit 1 | grep -q '^ipmulticast ' || fail "search multicast"
"$BIN" search --museum "$MUSEUM" SET --digest rfc-graveyard --limit 1 | grep -q '\[rfc-graveyard\]' || fail "search digest filter"
"$BIN" search --museum "$MUSEUM" zzznohit | grep -q 'no hits' || fail "search no hits"
"$BIN" search --museum "$MUSEUM" --limit 2 2>/dev/null && fail "search without query must fail" || true

echo "[5] broken archive is rejected by check and build"
mkdir -p "$TMP/bad/data"
printf '%s' '{"slug":"bad","title":"T","subtitle":"S","generated":"2026-01-01","entries":[{"id":"x","name":"X","what":"","why":"Y"},{"id":"x","name":"X","what":"W","why":"Y"}]}' > "$TMP/bad/data/bad.json"
if "$BIN" check --museum "$TMP/bad" > /dev/null 2> "$TMP/bad.err"; then fail "check accepted a broken archive"; fi
grep -q 'empty what' "$TMP/bad.err" || fail "check did not report empty what: $(cat "$TMP/bad.err")"
grep -q 'duplicate id x' "$TMP/bad.err" || fail "check did not report duplicate id: $(cat "$TMP/bad.err")"
if "$BIN" build --museum "$TMP/bad" --out "$TMP/bad/site" > /dev/null 2>&1; then fail "build accepted a broken archive"; fi

echo "SMOKE OK (bmuse: 3 digests, 83 entries, 6 files, deterministic rebuild, search + validation)"
