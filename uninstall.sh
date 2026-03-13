#!/bin/bash
# uninstall.sh — Removes the Brother DCP-T420W CUPS driver

set -euo pipefail

PRINTER_NAME="Brother_DCP-T420W"
PPD_DEST="/Library/Printers/PPDs/Contents/Resources/Brother DCP-T420W CUPS.gz"

if [[ $EUID -ne 0 ]]; then
    echo "Error: Run this script with sudo."
    echo "  sudo ./uninstall.sh"
    exit 1
fi

if lpstat -p "$PRINTER_NAME" &>/dev/null; then
    echo "Removing printer queue '$PRINTER_NAME'..."
    lpadmin -x "$PRINTER_NAME"
    echo "  Done."
else
    echo "Printer queue '$PRINTER_NAME' not found (skipping)."
fi

if [[ -f "$PPD_DEST" ]]; then
    echo "Removing PPD..."
    rm -f "$PPD_DEST"
    echo "  Done."
else
    echo "PPD not found at $PPD_DEST (skipping)."
fi

echo "Uninstall complete."
