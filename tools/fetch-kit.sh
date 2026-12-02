#!/usr/bin/env bash
# Download one CC0 asset kit from Kenney or Quaternius into assets/kits/ (git-ignored).
#
#   tools/fetch-kit.sh https://kenney.nl/assets/<kit>
#   tools/fetch-kit.sh https://quaternius.com/packs/<kit>.html
#   tools/fetch-kit.sh https://quaternius.itch.io/<kit>
#
# Only these two creators' own pages are accepted. The page must say CC0, or nothing is
# downloaded. The zip is unpacked with path checks; script and executable files inside it are
# not extracted and are listed instead. Nothing from the download is ever run.
#
# Environment: MAX_MB=300 (largest file accepted), RESOLVE_ONLY=1 (find the file, download nothing).

set -euo pipefail
cd "$(dirname "$0")/.."

MAX_MB=${MAX_MB:-300}
RESOLVE_ONLY=${RESOLVE_ONLY:-}
UA="Mozilla/5.0 (Macintosh) raid-night-kit-fetch"

die() { echo "fetch-kit: $*" >&2; exit 1; }
[ $# -eq 1 ] || die "give exactly one kit page URL"
PAGE=$1

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
JAR="$WORK/cookies.txt"
get() { curl -fsSL --proto '=https' --max-time 60 -A "$UA" -c "$JAR" -b "$JAR" "$@"; }

require_cc0() {
	grep -qiE 'CC0|Creative Commons Zero|publicdomain/zero' "$1" || die "the page does not say CC0; not downloading"
}

case "$PAGE" in
https://kenney.nl/assets/*)
	SLUG=${PAGE#https://kenney.nl/assets/}
	SLUG=${SLUG%%[/?#]*}
	[[ "$SLUG" =~ ^[a-z0-9-]+$ ]] || die "unexpected Kenney kit name"
	SOURCE=kenney
	get "https://kenney.nl/assets/$SLUG" -o "$WORK/page.html"
	require_cc0 "$WORK/page.html"
	ID=$(grep -oE "data-download-id=['\"][0-9a-f]+['\"]" "$WORK/page.html" | head -1 | grep -oE '[0-9a-f]{8,}') || die "no download button on the page"
	URL=$(get -H "Referer: https://kenney.nl/assets/$SLUG" "https://kenney.nl/download-link/$ID" | jq -r '.url // empty')
	[[ "$URL" == https://kenney.nl/download/* ]] || die "unexpected download link from Kenney"
	NAME="kenney_$SLUG.zip"
	;;
https://quaternius.com/packs/* | https://quaternius.itch.io/*)
	SOURCE=quaternius
	if [[ "$PAGE" == https://quaternius.com/* ]]; then
		get "$PAGE" -o "$WORK/site.html"
		require_cc0 "$WORK/site.html"
		ITCH=$(grep -oE 'https://quaternius\.itch\.io/[a-z0-9-]+' "$WORK/site.html" | grep -v '/embed' | head -1) || die "no itch.io link on the page"
	else
		ITCH=$(grep -oE '^https://quaternius\.itch\.io/[a-z0-9-]+' <<<"$PAGE") || die "unexpected itch.io address"
	fi
	SLUG=${ITCH#https://quaternius.itch.io/}
	get "$ITCH" -o "$WORK/itch.html"
	require_cc0 "$WORK/itch.html"
	grep -q 'Name your own price' "$WORK/itch.html" || die "this kit is not free on itch.io"
	TOKEN=$(grep -oE 'csrf_token" content="[^"]+"|name="csrf_token" value="[^"]+"' "$WORK/itch.html" | head -1 | sed -E 's/.*(content|value)="//; s/"$//')
	[ -n "$TOKEN" ] || die "itch.io page changed (no token)"
	DL=$(get -X POST --data-urlencode "csrf_token=$TOKEN" "$ITCH/download_url" | jq -r '.url // empty')
	[[ "$DL" == "$ITCH/download/"* ]] || die "itch.io did not give a downloads page"
	get "$DL" -o "$WORK/downloads.html"
	# Pick the free "Standard" zip, else the first zip that is not a paid Source file.
	read -r UPLOAD NAME < <(python3 -I - "$WORK/downloads.html" <<'PY'
import re, sys
s = open(sys.argv[1], encoding="utf-8", errors="replace").read()
files = re.findall(r'data-upload_id="(\d+)".{0,800}?class="name"[^>]*>([^<]+)<', s, re.S)
files = [(u, n.strip()) for u, n in files if n.strip().lower().endswith(".zip") and "source" not in n.lower()]
pick = next((f for f in files if "standard" in f[1].lower()), files[0] if files else None)
if pick:
    print(pick[0], re.sub(r"[^A-Za-z0-9._-]+", "_", pick[1]))
PY
	) || true
	[ -n "${UPLOAD:-}" ] || die "no free zip on the downloads page"
	TOKEN=$(grep -oE 'csrf_token" content="[^"]+"|name="csrf_token" value="[^"]+"' "$WORK/downloads.html" | head -1 | sed -E 's/.*(content|value)="//; s/"$//')
	URL=$(get -X POST --data-urlencode "csrf_token=$TOKEN" "$ITCH/file/$UPLOAD?source=view_game&as_props=1&after_download_lightbox=true" | jq -r '.url // empty')
	[[ "$URL" =~ ^https://itchio-mirror\.[0-9a-f]+\.r2\.cloudflarestorage\.com/ ]] || die "itch.io did not give a file link on its own storage"
	;;
*)
	die "only https://kenney.nl/assets/..., https://quaternius.com/packs/... or https://quaternius.itch.io/... pages"
	;;
esac

DEST="assets/kits/$SOURCE-$SLUG"
echo "Kit:    $SOURCE / $SLUG"
echo "File:   $NAME from $(sed -E 's#^(https://[^/]+)/.*#\1#' <<<"$URL")"
echo "Into:   $DEST"
if [ -n "$RESOLVE_ONLY" ]; then echo "Resolve only: nothing downloaded."; exit 0; fi
[ -e "$DEST" ] && die "$DEST already exists; delete it first to download again"

curl -fsSL --proto '=https' --max-time 1800 --max-filesize $((MAX_MB * 1048576)) -A "$UA" "$URL" -o "$WORK/$NAME" ||
	die "download failed (or the file is over MAX_MB=$MAX_MB)"
SIZE_MB=$(( $(stat -f %z "$WORK/$NAME") / 1048576 ))
echo "Got:    ${SIZE_MB} MB"
mkdir -p "$DEST/files"

# Unpack with path checks. Skip anything that could run; list it instead.
python3 -I - "$WORK/$NAME" "$DEST/files" "$DEST/SKIPPED.txt" <<'PY'
import os, sys, zipfile
src, out, skipped_path = sys.argv[1], os.path.realpath(sys.argv[2]), sys.argv[3]
risky = {".lua", ".luau", ".rbxm", ".rbxmx", ".rbxl", ".rbxlx", ".js", ".py", ".sh", ".bat", ".cmd",
         ".command", ".exe", ".dll", ".app", ".dmg", ".pkg", ".jar", ".ps1", ".vbs", ".scr", ".msi"}
skipped = []
with zipfile.ZipFile(src) as z:
    for info in z.infolist():
        name = info.filename
        if info.is_dir():
            continue
        target = os.path.realpath(os.path.join(out, name))
        if not target.startswith(out + os.sep):
            skipped.append(f"{name}  (path outside the folder)")
            continue
        if os.path.splitext(name)[1].lower() in risky or (info.external_attr >> 16) & 0o111:
            skipped.append(f"{name}  (script or executable)")
            continue
        os.makedirs(os.path.dirname(target), exist_ok=True)
        with z.open(info) as r, open(target, "wb") as w:
            w.write(r.read())
if skipped:
    open(skipped_path, "w").write("\n".join(skipped) + "\n")
print(f"Unpacked; {len(skipped)} file(s) skipped")
PY

SHA=$(shasum -a 256 "$WORK/$NAME" | cut -d' ' -f1)
cat >"$DEST/SOURCE.md" <<EOF
# $SOURCE / $SLUG

- Page: $PAGE
- File: $NAME (${SIZE_MB} MB), sha256 $SHA
- Downloaded and licence checked (page says CC0): $(date +%Y-%m-%d)
- Skipped on unpack: $( [ -f "$DEST/SKIPPED.txt" ] && echo "see SKIPPED.txt" || echo "nothing" )

Record each piece you use in assets/LEDGER.md with this page link and date.
EOF

echo "Done. Model files:"
find "$DEST/files" -type f \( -iname '*.fbx' -o -iname '*.obj' -o -iname '*.glb' -o -iname '*.gltf' \) | sed -E 's/.*\.([A-Za-z]+)$/\1/' | tr 'A-Z' 'a-z' | sort | uniq -c
