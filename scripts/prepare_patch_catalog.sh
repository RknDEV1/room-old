#!/usr/bin/env bash
set -euo pipefail

ROOT="${CM_BUILD_DIR:-$(cd "$(dirname "$0")/.." && pwd)}"
: "${ROOM_PATCH_PASSWORD:?Configure ROOM_PATCH_PASSWORD as a Codemagic Secret in the room-patches-secrets group.}"

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/room-patch-catalog.XXXXXX")"
trap 'rm -rf "$TMP_DIR"' EXIT
ZIP_PATH="$TMP_DIR/catalog.zip"
RAW_DIR="$TMP_DIR/raw"
CATALOG_DIR="$ROOT/ThreeOneOSFive/PatchCatalog"
mkdir -p "$RAW_DIR"

curl --fail --location --silent --show-error --retry 3 \
  'https://www.dropbox.com/scl/fo/kscd89r5nlfifm0m9kpzy/AI8jr-V3ZdkCI0jgGJeWK_U?rlkey=fkr5gp2qyu8puoo6lpsqoqwt4&st=vfcf4nev&dl=1' \
  --output "$ZIP_PATH"

python3 - "$ZIP_PATH" "$RAW_DIR" <<'PY'
from pathlib import Path, PurePosixPath
import sys
import unicodedata
import zipfile

archive_path = Path(sys.argv[1])
output_dir = Path(sys.argv[2])
expected = {
    "hspeito": "hs-peito.3105",
    "hspescoco": "hs-pescoco.3105",
    "balamagica": "bala-magica.3105",
    "hspeitoantena": "hs-peito-antena.3105",
    "hspescocoantena": "hs-pescoco-antena.3105",
}

def normalized_stem(filename: str) -> str:
    stem = PurePosixPath(filename).stem.strip()
    folded = unicodedata.normalize("NFKD", stem).encode("ascii", "ignore").decode("ascii")
    return "".join(character.lower() for character in folded if character.isalnum())

found = set()
with zipfile.ZipFile(archive_path) as archive:
    for entry in archive.infolist():
        filename = PurePosixPath(entry.filename.lstrip("/")).name
        key = normalized_stem(filename)
        destination = expected.get(key)
        if destination is None:
            continue
        if key in found:
            raise SystemExit("Duplicate official patch filename in shared folder.")
        if not filename.lower().endswith(".3105"):
            raise SystemExit("Unexpected file type in official patch catalog.")
        (output_dir / destination).write_bytes(archive.read(entry))
        found.add(key)

missing = set(expected) - found
if missing:
    raise SystemExit("One or more expected official patches are missing from the shared folder.")
PY

rm -rf "$CATALOG_DIR"
mkdir -p "$CATALOG_DIR"
ROOM_PATCH_SOURCE_DIR="$RAW_DIR" \
ROOM_PATCH_OUTPUT_DIR="$CATALOG_DIR" \
swift "$ROOT/scripts/PreparePatchCatalog.swift"

if [[ "$(find "$CATALOG_DIR" -maxdepth 1 -type f -name '*.3105' | wc -l | tr -d ' ')" != "5" \
   || ! -f "$CATALOG_DIR/PatchCatalogKeys.plist" ]]; then
  echo "Patch catalog preparation did not produce all required resources." >&2
  exit 1
fi

echo "Prepared the five official patch catalog resources."
