#!/bin/bash
# generate-ppd.sh — Generates the Brother DCP-T420W PPD from an already-installed
#                   Brother T-series PPD on your Mac.
#
# Brother's T310 and T510W PPDs (installed by their official macOS drivers) share
# the same CUPS filter and print engine as the T420W.  This script takes one of
# those PPDs and substitutes T420W identifiers to produce a working T420W PPD.
#
# The generated file is NOT distributed in the repository to respect
# Brother Industries' copyright on their PPD files.
#
# Usage (called automatically by install.sh):
#   ./generate-ppd.sh
# Or run manually:
#   bash generate-ppd.sh

set -euo pipefail

OUTPUT="Brother_DCP-T420W_CUPS.ppd"

# --- Search for a suitable source PPD (prefer T310 as closest model) ---
SEARCH_PATHS=(
    "/Library/Printers/PPDs/Contents/Resources/Brother DCP-T310 CUPS.gz"
    "/Library/Printers/PPDs/Contents/Resources/Brother DCP-T510W CUPS.gz"
    "/Library/Printers/PPDs/Contents/Resources/Brother DCP-T300 CUPS.gz"
    "/Library/Printers/PPDs/Contents/Resources/Brother DCP-T700W CUPS.gz"
)

SOURCE_PPD=""
SOURCE_MODEL=""

for PATH_CANDIDATE in "${SEARCH_PATHS[@]}"; do
    if [[ -f "$PATH_CANDIDATE" ]]; then
        SOURCE_PPD="$PATH_CANDIDATE"
        # Extract model name from filename: "Brother DCP-T310 CUPS.gz" → "DCP-T310"
        SOURCE_MODEL=$(basename "$PATH_CANDIDATE" " CUPS.gz" | sed 's/Brother //')
        echo "Found source PPD: $SOURCE_PPD (model: $SOURCE_MODEL)"
        break
    fi
done

if [[ -z "$SOURCE_PPD" ]]; then
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo " ERROR: No compatible Brother T-series PPD found."
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo " The DCP-T420W uses the same CUPS filter as the DCP-T510W."
    echo " Install the T510W driver once from Brother's website:"
    echo ""
    echo "   https://support.brother.com"
    echo "   → Search: DCP-T510W"
    echo "   → macOS → Full Driver & Software Package"
    echo ""
    echo " After installing, re-run:  sudo ./install.sh"
    echo ""
    exit 1
fi

# --- Check that the required filter bundle is present ---
FILTER="/Library/Printers/Brother/Filter/rastertobrother310.bundle/Contents/MacOS/rastertobrother310"
if [[ ! -f "$FILTER" ]]; then
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo " ERROR: Brother raster filter not found."
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo " Expected at: $FILTER"
    echo " Install the DCP-T510W driver from Brother's website to get it."
    echo ""
    exit 1
fi

# --- Generate T420W PPD by substituting identifiers ---
echo "Generating $OUTPUT from $SOURCE_MODEL template..."

gunzip -c "$SOURCE_PPD" | sed \
    -e "s/${SOURCE_MODEL} for CUPS/DCP-T420W for CUPS/g" \
    -e "s/$(echo "$SOURCE_MODEL" | sed 's/\./\\./g')\.PPD/T420W.PPD/g" \
    -e "s/(${SOURCE_MODEL})/(DCP-T420W)/g" \
    -e "s/MDL:${SOURCE_MODEL}/MDL:DCP-T420W/g" \
    -e "s/Brother ${SOURCE_MODEL}/Brother DCP-T420W/g" \
    -e "s/${SOURCE_MODEL}/DCP-T420W/g" \
    -e 's/\*DefaultBRResolution: PlainNormal/*DefaultBRResolution: PlainFast/' \
    -e 's|\(BRResolution PlainFast/\)Fast:|\1Normal (Recommended for Colour PDFs):|' \
    -e 's|\(BRResolution PlainNormal/\)Normal:|\1Fine (600 dpi — may ghost on colour docs):|' \
    > "$OUTPUT"

echo "Generated: $OUTPUT ($(wc -l < "$OUTPUT") lines)"
echo ""
echo "Note: This file is generated from Brother Industries' copyrighted PPD."
echo "      It is not distributed in the repository — generate it locally via"
echo "      this script or by running install.sh."
