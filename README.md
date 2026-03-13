# Brother DCP-T420W macOS Driver

> Unofficial CUPS driver for the **Brother DCP-T420W** ink-tank printer on macOS.
> Enables USB and WiFi printing where no native macOS driver exists.

---

## How It Works

macOS ships the `rastertobrother310` CUPS filter as part of the DCP-T310 / DCP-T510W driver bundle. The DCP-T420W uses the **same print engine**, so this project:

1. Generates a PPD file for the T420W (from your already-installed T310/T510W driver)
2. Registers a CUPS printer queue pointing at that PPD and filter

No new binary filter is written or required.

---

## Prerequisites

### 1 — Install the Brother DCP-T510W driver (one time only)

The `rastertobrother310` filter must be present at:
```
/Library/Printers/Brother/Filter/rastertobrother310.bundle/
```

If it is missing, install the **DCP-T510W** full driver once from Brother's website:

1. Go to [https://support.brother.com](https://support.brother.com)
2. Search for **DCP-T510W**
3. Select your macOS version → **Full Driver & Software Package**
4. Install it, then return here

> If you already have a Brother T-series printer working on this Mac, the filter is already installed — skip this step.

### 2 — Clone this repository

```bash
git clone https://github.com/YOUR_USERNAME/brother-dcp-t420w-macos-driver.git
cd brother-dcp-t420w-macos-driver
```

---

## Installation

### Option A — WiFi / AirPrint (Recommended)

Best for coloured or formatted documents. Uses the printer's native IPP renderer.

```bash
# Find the printer IP: Menu → Network → WLAN → TCP/IP → IP Address
sudo ./setup-airprint.sh 192.168.x.x

# Auto-discover via Bonjour (printer must be on same network)
sudo ./setup-airprint.sh
```

### Option B — USB + CUPS Raster Driver

```bash
# Connect the printer via USB, then:
sudo ./install.sh

# Or for WiFi via the raster driver:
sudo ./install.sh 192.168.x.x
```

`install.sh` automatically calls `generate-ppd.sh` to build the PPD from your installed Brother files.

---

## Compatibility

| macOS Version | Status |
|---------------|--------|
| macOS 15 Sequoia | ✅ Tested |
| macOS 14 Sonoma | ✅ Tested |
| macOS 13 Ventura | ✅ Expected to work |
| macOS 12 Monterey | ✅ Expected to work |
| macOS 11 Big Sur | ✅ Expected to work |
| macOS 10.15 Catalina | ⚠️ Untested |
| macOS 10.14 Mojave | ⚠️ Untested |
| macOS ≤ 10.13 | ❌ Not supported |

---

## Printing Coloured / Formatted PDFs

When using the **CUPS Raster** queue (Option B), some richly formatted PDFs (coloured headings, tables, ICC colour profiles) can produce a **ghost / double-strike effect** where text appears printed twice.

**Root cause:** The `rastertobrother310` filter renders each colour channel as a separate ink pass at 600 dpi. On the T420W print head these passes land with a tiny offset, causing visible ghosting.

**Fixes:**

| Fix | Command | Notes |
|-----|---------|-------|
| AirPrint queue | `sudo ./setup-airprint.sh <ip>` | Permanent fix — use this queue for colour PDFs |
| Pre-flatten PDF | `./print-pdf-safe.sh file.pdf` | One-shot workaround (needs `brew install ghostscript`) |
| Use AirPrint in print dialog | Select **DCP-T420W (AirPrint)** queue | Works from Preview, Word, Chrome, etc. |

---

## Troubleshooting

| Symptom | Solution |
|---------|----------|
| `generate-ppd.sh` fails — no source PPD | Install DCP-T510W driver from Brother's website (see Prerequisites) |
| Filter not found error | Same as above |
| Jobs stuck in queue | Check printer is on and IP hasn't changed. Re-run `setup-airprint.sh` with new IP |
| USB printer not detected | Run `lpinfo -v` to find the URI manually |
| Ghost / double-strike on colour docs | Use AirPrint queue: `sudo ./setup-airprint.sh <ip>` |
| Wrong paper size | Open print dialog → Paper Size → select **A4** |

---

## Uninstall

```bash
sudo ./uninstall.sh
```

This removes both the CUPS queue and the installed PPD.

---

## File Reference

```
generate-ppd.sh       Builds the T420W PPD from installed Brother driver files
install.sh            Installs PPD + adds CUPS printer queue (USB or WiFi)
setup-airprint.sh     Adds a native AirPrint/IPP Everywhere queue (recommended)
print-pdf-safe.sh     Pre-flattens a PDF via Ghostscript before printing
uninstall.sh          Removes the printer queue and PPD
LICENSE               MIT licence for these scripts
```

> **Note:** The generated PPD (`Brother_DCP-T420W_CUPS.ppd`) is excluded from
> this repository via `.gitignore` because it is derived from
> Brother Industries' copyrighted driver files.  It is built locally on your
> machine by `generate-ppd.sh`.

---

## Why No Official Driver?

Brother provides macOS drivers for the DCP-T310 and DCP-T510W but not the T420W (the WiFi variant of the T310). The T420W uses the exact same print engine, ink system, and CUPS filter — so a correctly configured PPD is all that is needed.

---

## Contributing

Pull requests are welcome, especially for:

- Testing on additional macOS versions
- Testing with other T-series models (T300, T700W, T800W)
- Improving Bonjour auto-discovery
- Additional paper size / quality profiles

Please open an issue first for significant changes.

---

## Legal

- **Scripts** in this repository are released under the [MIT Licence](LICENSE).
- The **generated PPD** is derived from files Copyright © Brother Industries, Ltd.
  It is not distributed here. See the third-party notice in [LICENSE](LICENSE).
- This project is not affiliated with or endorsed by Brother Industries, Ltd.
