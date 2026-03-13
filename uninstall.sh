#!/bin/bash
# uninstall.sh — Removes all Brother DCP-T420W CUPS queues and the PPD

set -euo pipefail

CUPS_QUEUE="Brother_DCP-T420W"
AIRPRINT_QUEUE="Brother_DCP_T420W_AirPrint"
PPD_DEST="/Library/Printers/PPDs/Contents/Resources/Brother DCP-T420W CUPS.gz"

if [[ $EUID -ne 0 ]]; then
    echo "Run with sudo:"
    echo "  sudo ./uninstall.sh"
    exit 1
fi

# ── Remove CUPS raster queue ──────────────────────────────────────────────────
if lpstat -p "$CUPS_QUEUE" &>/dev/null 2>&1; then
    echo "Removing CUPS raster queue '$CUPS_QUEUE'..."
    lpadmin -x "$CUPS_QUEUE"
    echo "  Done."
else
    echo "Queue '$CUPS_QUEUE' not found (skipping)."
fi

# ── Remove AirPrint queue ─────────────────────────────────────────────────────
if lpstat -p "$AIRPRINT_QUEUE" &>/dev/null 2>&1; then
    echo "Removing AirPrint queue '$AIRPRINT_QUEUE'..."
    lpadmin -x "$AIRPRINT_QUEUE"
    echo "  Done."
else
    echo "Queue '$AIRPRINT_QUEUE' not found (skipping)."
fi

# ── Remove installed PPD ──────────────────────────────────────────────────────
if [[ -f "$PPD_DEST" ]]; then
    echo "Removing PPD: $PPD_DEST"
    rm -f "$PPD_DEST"
    echo "  Done."
else
    echo "PPD not found at $PPD_DEST (skipping)."
fi

echo ""
echo "Uninstall complete."
