#!/bin/bash
# install.sh — Installs the Brother DCP-T420W CUPS driver on macOS
#
# Usage:
#   sudo ./install.sh                   # USB connection (auto-detect)
#   sudo ./install.sh 192.168.x.x      # WiFi/network connection
#
# What this does:
#   1. Generates the PPD from an installed Brother T-series PPD (T310 or T510W)
#   2. Installs the PPD into the system CUPS PPD directory
#   3. Adds the printer queue to CUPS
#
# For the best experience printing coloured/formatted PDFs, also run:
#   sudo ./setup-airprint.sh <printer-ip>

set -euo pipefail

PRINTER_NAME="Brother_DCP-T420W"
PPD_FILE="Brother_DCP-T420W_CUPS.ppd"
PPD_DEST="/Library/Printers/PPDs/Contents/Resources/Brother DCP-T420W CUPS.gz"
MACOS_MIN_MAJOR=10
MACOS_MIN_MINOR=14   # Mojave — first version tested

# ── Helpers ───────────────────────────────────────────────────────────────────
print_header() { echo ""; echo "── $* ──"; }
ok()            { echo "  ✓ $*"; }
warn()          { echo "  ⚠  $*"; }
fail()          { echo ""; echo "  ✗ ERROR: $*" >&2; exit 1; }

# ── Root check ────────────────────────────────────────────────────────────────
if [[ $EUID -ne 0 ]]; then
    echo "Run this script with sudo:"
    echo "  sudo ./install.sh [printer-ip]"
    exit 1
fi

# ── macOS version check ───────────────────────────────────────────────────────
OS_MAJOR=$(sw_vers -productVersion | cut -d. -f1)
OS_MINOR=$(sw_vers -productVersion | cut -d. -f2)
if (( OS_MAJOR < MACOS_MIN_MAJOR )) || \
   (( OS_MAJOR == MACOS_MIN_MAJOR && OS_MINOR < MACOS_MIN_MINOR )); then
    warn "macOS $(sw_vers -productVersion) is older than the tested minimum (10.14)."
    warn "Proceeding, but results may vary."
fi
ok "macOS $(sw_vers -productVersion)"

# ── CUPS check ────────────────────────────────────────────────────────────────
if ! command -v lpadmin &>/dev/null; then
    fail "CUPS not found. Install Xcode Command Line Tools: xcode-select --install"
fi
ok "CUPS $(cups-config --version)"

# ── Generate PPD if not present ───────────────────────────────────────────────
print_header "Step 1/3: PPD"
if [[ ! -f "$PPD_FILE" ]]; then
    echo "  PPD not found — generating from installed Brother driver..."
    bash generate-ppd.sh || fail "PPD generation failed. See above for details."
else
    ok "PPD already exists: $PPD_FILE"
fi

# ── Install PPD ───────────────────────────────────────────────────────────────
print_header "Step 2/3: Installing PPD"
PPD_DIR=$(dirname "$PPD_DEST")
if [[ ! -d "$PPD_DIR" ]]; then
    fail "CUPS PPD directory not found: $PPD_DIR"
fi
gzip -c "$PPD_FILE" > "$PPD_DEST"
chmod 644 "$PPD_DEST"
ok "Installed: $PPD_DEST"

# ── Locate device URI ─────────────────────────────────────────────────────────
print_header "Step 3/3: Adding printer to CUPS"
PRINTER_IP="${1:-}"

if [[ -n "$PRINTER_IP" ]]; then
    DEVICE_URI="socket://${PRINTER_IP}"
    ok "Using network URI: $DEVICE_URI"
else
    echo "  No IP given — searching for USB-connected DCP-T420W..."
    # Search for T420W first, then any Brother printer
    USB_URI=$(lpinfo -v 2>/dev/null \
        | grep -i "brother" \
        | grep -i "T420" \
        | awk '{print $2}' \
        | head -1 || true)

    if [[ -z "$USB_URI" ]]; then
        # Fallback: show all Brother USB devices
        ALL_BROTHER=$(lpinfo -v 2>/dev/null | grep -i "brother" | awk '{print $2}' || true)
        if [[ -n "$ALL_BROTHER" ]]; then
            warn "DCP-T420W not detected by model name.  Found these Brother devices:"
            echo "$ALL_BROTHER" | while read -r uri; do echo "      $uri"; done
            echo ""
            echo "  If your printer is listed above, re-run with its URI:"
            echo "    sudo lpadmin -p $PRINTER_NAME -v <uri> \\"
            echo "      -P \"$PPD_DEST\" -E"
            echo ""
            echo "  For WiFi printing (recommended):"
            echo "    sudo ./install.sh <printer-ip-address>"
        else
            echo ""
            echo "  No USB Brother printer detected."
            echo ""
            echo "  Options:"
            echo "   a) Connect via WiFi:  sudo ./install.sh <printer-ip>"
            echo "   b) For AirPrint:      sudo ./setup-airprint.sh <printer-ip>"
            echo "   c) Connect USB cable and re-run:  sudo ./install.sh"
            echo ""
            echo "  PPD has been installed. You can also add the printer"
            echo "  manually via: System Settings → Printers & Scanners → (+)"
        fi
        exit 0
    fi
    DEVICE_URI="$USB_URI"
    ok "USB device found: $DEVICE_URI"
fi

# ── Remove existing queue ─────────────────────────────────────────────────────
if lpstat -p "$PRINTER_NAME" &>/dev/null 2>&1; then
    echo "  Removing existing queue '$PRINTER_NAME'..."
    lpadmin -x "$PRINTER_NAME"
fi

# ── Add printer ───────────────────────────────────────────────────────────────
lpadmin \
    -p "$PRINTER_NAME" \
    -D "Brother DCP-T420W" \
    -L "Brother DCP-T420W" \
    -v "$DEVICE_URI" \
    -P "$PPD_DEST" \
    -E

cupsenable  "$PRINTER_NAME"
cupsaccept  "$PRINTER_NAME"
ok "Printer '$PRINTER_NAME' added and enabled."

# ── Done ──────────────────────────────────────────────────────────────────────
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo " Installation complete!"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo " Test print:"
echo "   lp -d $PRINTER_NAME /usr/share/cups/data/testprint"
echo ""
echo " For best results with coloured / formatted PDFs, also"
echo " add the AirPrint queue (bypasses the raster filter):"
echo "   sudo ./setup-airprint.sh <printer-ip>"
echo ""
echo " Set as default printer:"
echo "   lpoptions -d $PRINTER_NAME"
echo ""
