#!/bin/bash
# setup-airprint.sh — Add Brother DCP-T420W via AirPrint / IPP Everywhere
#
# RECOMMENDED for WiFi printing, especially for coloured or formatted PDFs.
# Uses macOS's native IPP pipeline — the printer renders jobs itself,
# bypassing the rastertobrother310 filter that can cause ghost/double-strike
# artefacts on colour documents.
#
# Usage:
#   sudo ./setup-airprint.sh                  # auto-discover via Bonjour
#   sudo ./setup-airprint.sh 192.168.x.x      # explicit IP address
#
# Find printer IP manually:
#   Printer menu → Network → WLAN → TCP/IP → IP Address

set -euo pipefail

PRINTER_NAME="Brother_DCP_T420W_AirPrint"
PRINTER_IP="${1:-}"
TIMEOUT=10   # seconds to wait for Bonjour discovery

# ── Root check ────────────────────────────────────────────────────────────────
if [[ $EUID -ne 0 ]]; then
    echo "Run with sudo:"
    echo "  sudo ./setup-airprint.sh [printer-ip]"
    exit 1
fi

# ── Auto-discover via Bonjour if no IP given ──────────────────────────────────
if [[ -z "$PRINTER_IP" ]]; then
    echo "No IP given — searching for Brother DCP-T420W via Bonjour (${TIMEOUT}s)..."

    # dns-sd outputs continuously; we capture lines for TIMEOUT seconds
    RAW=$(timeout "$TIMEOUT" dns-sd -B _ipp._tcp local 2>/dev/null || true)

    # Look for any Brother T420W entry
    MATCH=$(echo "$RAW" | grep -i "T420" | head -1 || true)

    if [[ -n "$MATCH" ]]; then
        # Resolve the hostname → IP
        SERVICE=$(echo "$MATCH" | awk '{print $NF}')
        RESOLVED=$(timeout 5 dns-sd -L "$SERVICE" _ipp._tcp local 2>/dev/null \
            | grep -oE '[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+' | head -1 || true)
        if [[ -n "$RESOLVED" ]]; then
            PRINTER_IP="$RESOLVED"
            echo "  Auto-discovered: $PRINTER_IP"
        fi
    fi

    # If still no IP, try ippfind (available with CUPS 2.x)
    if [[ -z "$PRINTER_IP" ]] && command -v ippfind &>/dev/null; then
        echo "  Trying ippfind..."
        IPPFIND_URI=$(timeout "$TIMEOUT" ippfind --name ".*[Bb]rother.*" 2>/dev/null \
            | head -1 || true)
        if [[ -n "$IPPFIND_URI" ]]; then
            PRINTER_IP=$(echo "$IPPFIND_URI" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+' | head -1 || true)
            echo "  ippfind discovered: $PRINTER_IP"
        fi
    fi

    if [[ -z "$PRINTER_IP" ]]; then
        echo ""
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo " Could not auto-discover the printer."
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo ""
        echo " Make sure the printer is:"
        echo "   • Powered on"
        echo "   • Connected to the same WiFi network as this Mac"
        echo ""
        echo " Find the IP on the printer:"
        echo "   Menu → Network → WLAN → TCP/IP → IP Address"
        echo ""
        echo " Then run:"
        echo "   sudo ./setup-airprint.sh 192.168.x.x"
        exit 1
    fi
fi

# ── Probe IPP endpoints ───────────────────────────────────────────────────────
echo "Probing IPP endpoints at $PRINTER_IP ..."
IPP_URI=""

for IPP_PATH in "/ipp/print" "/ipp" "/"; do
    CANDIDATE="ipp://${PRINTER_IP}${IPP_PATH}"
    if ipptool -T 5 "$CANDIDATE" \
           /usr/share/cups/ipptool/get-printer-attributes.test \
           &>/dev/null 2>&1; then
        IPP_URI="$CANDIDATE"
        echo "  IPP endpoint confirmed: $IPP_URI ✓"
        break
    fi
done

if [[ -z "$IPP_URI" ]]; then
    echo "  Warning: Could not confirm IPP endpoint — using default path."
    IPP_URI="ipp://${PRINTER_IP}/ipp/print"
    echo "  Trying: $IPP_URI"
fi

# ── Remove old queue if it exists ────────────────────────────────────────────
if lpstat -p "$PRINTER_NAME" &>/dev/null 2>&1; then
    echo "Removing existing '$PRINTER_NAME' queue..."
    lpadmin -x "$PRINTER_NAME"
fi

# ── Add via IPP Everywhere (driverless) ──────────────────────────────────────
echo "Adding '$PRINTER_NAME' via AirPrint / IPP Everywhere..."
lpadmin \
    -p "$PRINTER_NAME" \
    -D "Brother DCP-T420W (AirPrint)" \
    -L "Brother DCP-T420W" \
    -v "$IPP_URI" \
    -m everywhere \
    -E

cupsenable  "$PRINTER_NAME"
cupsaccept  "$PRINTER_NAME"

# ── Done ──────────────────────────────────────────────────────────────────────
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo " AirPrint queue ready: $PRINTER_NAME"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo " This queue uses the printer's native renderer."
echo " Coloured headings, tables, and rich PDFs will print"
echo " correctly without the ghost/double-strike artefact."
echo ""
echo " Test print:"
echo "   lp -d $PRINTER_NAME /usr/share/cups/data/testprint"
echo ""
echo " Set as default:"
echo "   lpoptions -d $PRINTER_NAME"
echo ""
