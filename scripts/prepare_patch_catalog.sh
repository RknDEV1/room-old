#!/usr/bin/env bash
set -euo pipefail

ROOT="${CM_BUILD_DIR:-$(cd "$(dirname "$0")/.." && pwd)}"
: "${ROOM_PATCH_PASSWORD:?Configure ROOM_PATCH_PASSWORD as a Codemagic Secret in the room-patches-secrets group.}"

FUNCTION_ZIP="$ROOT/scripts/patch-catalog-source.zip"
SKIN_ZIP="$ROOT/scripts/skin-catalog-source.zip"
for archive in "$FUNCTION_ZIP" "$SKIN_ZIP"; do
  if [[ ! -f "$archive" ]]; then
    echo "A supplied catalog archive is missing from the build sources." >&2
    exit 1
  fi
done

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/room-patch-catalog.XXXXXX")"
trap 'rm -rf "$TMP_DIR"' EXIT
FUNCTION_RAW="$TMP_DIR/functions-raw"
SKIN_RAW="$TMP_DIR/skins-raw"
FUNCTION_CATALOG_DIR="$ROOT/ThreeOneOSFive/PatchCatalog"
SKIN_CATALOG_DIR="$ROOT/ThreeOneOSFive/SkinCatalog"
mkdir -p "$FUNCTION_RAW" "$SKIN_RAW"

python3 - "$FUNCTION_ZIP" "$FUNCTION_RAW" "$SKIN_ZIP" "$SKIN_RAW" <<'PY'
from pathlib import Path, PurePosixPath
import sys
import unicodedata
import zipfile

function_zip, function_output, skin_zip, skin_output = sys.argv[1:]
function_names = {
    "hspescocoomelhorado": "hs-pescoco-melhorado.3105",
    "hsaltopescocoo": "hs-alto-pescoco.3105",
    "hscabecoa": "hs-cabeca.3105",
    "hspescocoolado": "hs-pescoco-lado.3105",
    "hsalto": "hs-alto.3105",
    "hsaltoantena": "hs-alto-antena.3105",
}
skin_names = {
    "Maduro Nike.3105": "Maduro Nike.3105",
    "Gordo.3105": "Gordo.3105",
    "Zelika Gordo.3105": "Zelika Gordo.3105",
    "Javier Miller.3105": "Javier Miller.3105",
    "Goku.3105": "Goku.3105",
    "Maduro Preso-2.3105": "Maduro Preso-2.3105",
    "Presidente Del Salvador.3105": "Presidente Del Salvador.3105",
}

def normalized_stem(filename: str) -> str:
    stem = PurePosixPath(filename).stem.strip()
    folded = unicodedata.normalize("NFKD", stem).encode("ascii", "ignore").decode("ascii")
    return "".join(character.lower() for character in folded if character.isalnum())

def extract_catalog(archive_path: str, output_path: str, expected: dict[str, str], key_for_name):
    output_dir = Path(output_path)
    found = set()
    with zipfile.ZipFile(archive_path) as archive:
        corrupt_entry = archive.testzip()
        if corrupt_entry is not None:
            raise SystemExit("A supplied catalog archive failed its integrity check.")

        for entry in archive.infolist():
            filename = PurePosixPath(entry.filename).name
            if not filename or filename.startswith("._") or filename == ".DS_Store":
                continue
            if not filename.lower().endswith(".3105"):
                continue

            key = key_for_name(filename)
            destination = expected.get(key)
            if destination is None:
                continue
            if key in found:
                raise SystemExit("A duplicate catalog package name was found.")

            (output_dir / destination).write_bytes(archive.read(entry))
            found.add(key)

    print(f"Catalog source check: {len(found)} of {len(expected)} expected packages present.")

extract_catalog(function_zip, function_output, function_names, normalized_stem)
extract_catalog(skin_zip, skin_output, skin_names, lambda filename: filename)
PY

FUNCTION_FILES="$(printf '%s\n' \
  'hs-pescoco-melhorado.3105' \
  'hs-alto-pescoco.3105' \
  'hs-cabeca.3105' \
  'hs-pescoco-lado.3105' \
  'hs-alto.3105' \
  'hs-alto-antena.3105')"
SKIN_FILES="$(printf '%s\n' \
  'Maduro Nike.3105' \
  'Gordo.3105' \
  'Zelika Gordo.3105' \
  'Javier Miller.3105' \
  'Goku.3105' \
  'Maduro Preso-2.3105' \
  'Presidente Del Salvador.3105')"

VALIDATOR="$TMP_DIR/validate_patch_catalog"
xcrun swiftc \
  "$ROOT/ThreeOneOSFive/helpers/PatchProjectModels.swift" \
  "$ROOT/ThreeOneOSFive/helpers/PatchPackageCodec.swift" \
  "$ROOT/scripts/ValidatePatchCatalog.swift" \
  -framework Security \
  -o "$VALIDATOR"

prepare_catalog() {
  local source_dir="$1"
  local catalog_dir="$2"
  local filenames="$3"

  rm -rf "$catalog_dir"
  mkdir -p "$catalog_dir"
  ROOM_PATCH_SOURCE_DIR="$source_dir" \
  ROOM_PATCH_OUTPUT_DIR="$catalog_dir" \
  ROOM_PATCH_CATALOG_FILES="$filenames" \
  swift "$ROOT/scripts/PreparePatchCatalog.swift"

  ROOM_PATCH_CATALOG_DIR="$catalog_dir" \
  ROOM_PATCH_CATALOG_FILES="$filenames" \
  "$VALIDATOR"
}

prepare_catalog "$FUNCTION_RAW" "$FUNCTION_CATALOG_DIR" "$FUNCTION_FILES"
prepare_catalog "$SKIN_RAW" "$SKIN_CATALOG_DIR" "$SKIN_FILES"

echo "Prepared the Funções and Skin catalogs with per-item validation."
