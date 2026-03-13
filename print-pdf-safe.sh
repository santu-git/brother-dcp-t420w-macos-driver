#!/bin/bash
# print-pdf-safe.sh — Workaround for ghost/double-strike on coloured PDFs
#
# Pre-flattens a PDF to a plain 300 dpi sRGB raster image before sending it
# through the CUPS driver queue.  This removes colour profiles and complex
# rendering that can confuse the rastertobrother310 filter.
#
# Requires: Ghostscript  →  brew install ghostscript
#
# Usage:
#   ./print-pdf-safe.sh document.pdf
#   ./print-pdf-safe.sh document.pdf Brother_DCP-T420W
#
# The AirPrint queue is a better long-term fix:
#   sudo ./setup-airprint.sh <printer-ip>

set -euo pipefail

PDF_FILE="${1:-}"
PRINTER="${2:-Brother_DCP-T420W}"

# ── Validate arguments ────────────────────────────────────────────────────────
if [[ -z "$PDF_FILE" ]]; then
    echo "Usage: $0 <file.pdf> [printer-name]"
    echo "  printer-name defaults to: Brother_DCP-T420W"
    exit 1
fi

if [[ ! -f "$PDF_FILE" ]]; then
    echo "Error: File not found: $PDF_FILE"
    exit 1
fi

# ── Check CUPS queue ──────────────────────────────────────────────────────────
if ! lpstat -p "$PRINTER" &>/dev/null 2>&1; then
    echo "Error: Printer queue '$PRINTER' not found."
    echo ""
    echo "Available queues:"
    lpstat -a 2>/dev/null | awk '{print "  " $1}' || echo "  (none)"
    echo ""
    echo "Install the driver first:  sudo ./install.sh"
    exit 1
fi

# ── Check Ghostscript ─────────────────────────────────────────────────────────
if ! command -v gs &>/dev/null; then
    echo "Ghostscript not found."
    echo ""
    echo "Install it:"
    echo "  brew install ghostscript"
    echo ""
    echo "Or use the AirPrint queue which doesn't need Ghostscript:"
    echo "  sudo ./setup-airprint.sh <printer-ip>"
    echo "  lp -d Brother_DCP_T420W_AirPrint \"$PDF_FILE\""
    exit 1
fi

# ── Detect best Ghostscript output device ────────────────────────────────────
# pdfimage24 produces a bitmap-in-PDF (Ghostscript 9.23+)
# pdfwrite fallback works on older versions but does less flattening
GS_VERSION=$(gs --version 2>/dev/null || echo "0")
GS_DEVICE="pdfimage24"
if ! gs -dBATCH -dNOPAUSE -sDEVICE="$GS_DEVICE" -sOutputFile=/dev/null \
        /dev/null &>/dev/null 2>&1; then
    echo "  pdfimage24 not available in Ghostscript $GS_VERSION — using pdfwrite fallback"
    GS_DEVICE="pdfwrite"
fi

# ── Flatten PDF ───────────────────────────────────────────────────────────────
TMP_DIR=$(mktemp -d)
TMP_PDF="$TMP_DIR/flattened.pdf"

echo "Flattening '$PDF_FILE' at 300 dpi (device: $GS_DEVICE) ..."
gs \
    -q \
    -dBATCH \
    -dNOPAUSE \
    -dNOSAFER \
    -sDEVICE="$GS_DEVICE" \
    -r300 \
    -dColorConversionStrategy=/sRGB \
    -dProcessColorModel=/DeviceRGB \
    -sOutputFile="$TMP_PDF" \
    "$PDF_FILE"

echo "Sending to printer '$PRINTER'..."
lp -d "$PRINTER" "$TMP_PDF"

rm -rf "$TMP_DIR"

echo ""
echo "Job submitted successfully."
echo ""
echo "Tip: For an always-correct fix, switch to the AirPrint queue:"
echo "  sudo ./setup-airprint.sh <printer-ip>"
