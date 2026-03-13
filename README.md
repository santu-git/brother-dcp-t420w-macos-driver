# Brother DCP-T420W macOS Driver

> Unofficial CUPS driver for the **Brother DCP-T420W** ink-tank printer on macOS.
> Enables USB and WiFi printing where no native macOS driver exists.

---

## How It Works

There are **two independent printing paths** — choose the one that fits your connection:

| Path | How | Needs T510W driver? | Best for |
|------|-----|---------------------|----------|
| **AirPrint (IPP Everywhere)** | Printer renders jobs natively over WiFi | ❌ No | Colour PDFs, formatted documents |
| **CUPS Raster Driver** | macOS renders via `rastertobrother310` filter | ✅ Yes | USB, or WiFi fallback |

The T420W has no official macOS driver, but it shares the same print engine as the DCP-T310 and DCP-T510W. This project reuses their already-installed CUPS filter and generates a matching PPD for the T420W.

---

## Quick Start

**Which option should I use?**

```
Printer connected via WiFi?
  └─ Yes → Use Option A (AirPrint) — no prerequisites, best quality
  └─ USB only? → Use Option B (CUPS Raster Driver)
```

---

## Option A — AirPrint / IPP Everywhere (Recommended for WiFi)

**No prerequisites.** The printer renders documents natively — no filter, no PPD, no T510W driver needed.

### Step 1 — Clone the repository

```bash
git clone https://github.com/YOUR_USERNAME/brother-dcp-t420w-macos-driver.git
cd brother-dcp-t420w-macos-driver
```

### Step 2 — Run setup-airprint.sh

```bash
# Auto-discover via Bonjour (printer must be on the same WiFi network)
sudo ./setup-airprint.sh

# Or specify the IP directly (find it on printer: Menu → Network → WLAN → TCP/IP)
sudo ./setup-airprint.sh 192.168.x.x
```

This adds a queue named **`Brother_DCP_T420W_AirPrint`** to CUPS.

### Step 3 — Print

Select **Brother DCP-T420W (AirPrint)** in the print dialog of any app.

---

## Option B — CUPS Raster Driver (USB or WiFi)

Uses the `rastertobrother310` binary filter already on your Mac.

> ⚠️ Some richly formatted or coloured PDFs may show a ghost/double-strike
> effect with this queue. Use Option A for those documents. See
> [Printing Coloured PDFs](#printing-coloured--formatted-pdfs).

### Step 1 — Install the Brother DCP-T510W driver (one time)

The `rastertobrother310` filter must be present:

```
/Library/Printers/Brother/Filter/rastertobrother310.bundle/
```

If it is missing:

1. Go to [https://support.brother.com](https://support.brother.com)
2. Search **DCP-T510W** → select your macOS version → **Full Driver & Software Package**
3. Install it, then continue below

> Already have a Brother T-series printer working on this Mac? The filter is
> already installed — skip this step.

### Step 2 — Clone the repository

```bash
git clone https://github.com/YOUR_USERNAME/brother-dcp-t420w-macos-driver.git
cd brother-dcp-t420w-macos-driver
```

### Step 3 — Generate the PPD (optional — install.sh does this automatically)

`install.sh` calls `generate-ppd.sh` for you. But you can also run it manually
to verify or regenerate the PPD at any time:

```bash
bash generate-ppd.sh
```

This reads the installed T310/T510W PPD, substitutes T420W identifiers, and
writes `Brother_DCP-T420W_CUPS.ppd` in the current directory.

### Step 4 — Run install.sh

```bash
# USB — connect the printer, then:
sudo ./install.sh

# WiFi — specify the printer IP:
sudo ./install.sh 192.168.x.x
```

`install.sh` automatically runs `generate-ppd.sh` if the PPD is not already present.

This adds a queue named **`Brother_DCP-T420W`** to CUPS.

### Step 5 — Print

Select **Brother DCP-T420W** in the print dialog of any app.

---

## Compatibility

| macOS Version | Status |
|---------------|--------|
| macOS 26 | ✅ Tested |
| macOS 15 Sequoia | ✅ Tested |
| macOS 14 Sonoma | ✅ Expected to work |
| macOS 13 Ventura | ✅ Expected to work |
| macOS 12 Monterey | ✅ Expected to work |
| macOS 11 Big Sur | ✅ Expected to work |
| macOS 10.15 Catalina | ⚠️ Untested |
| macOS 10.14 Mojave | ⚠️ Untested |
| macOS ≤ 10.13 | ❌ Not supported |

---

## Printing Coloured / Formatted PDFs

When using the **CUPS Raster** queue (Option B), richly formatted PDFs
(coloured headings, tables, ICC colour profiles) can produce a
**ghost / double-strike effect** — text appears printed twice.

**Root cause:** `rastertobrother310` renders each colour channel as a separate
ink pass at 600 dpi. On the T420W print head, passes land with a tiny physical
offset, causing visible ghosting.

**Fixes:**

| Fix | Command | Notes |
|-----|---------|-------|
| Switch to AirPrint queue | `sudo ./setup-airprint.sh <ip>` | Permanent fix — recommended |
| Pre-flatten PDF | `./print-pdf-safe.sh file.pdf` | One-shot workaround (`brew install ghostscript` required) |
| In print dialog | Select **Brother DCP-T420W (AirPrint)** queue | Works from Preview, Word, Chrome, etc. |

---

## Troubleshooting

| Symptom | Solution |
|---------|----------|
| `generate-ppd.sh` fails — no source PPD | Install DCP-T510W driver from Brother's website (Option B, Step 1) |
| Filter not found error | Same as above |
| Auto-discovery fails in `setup-airprint.sh` | Pass the IP directly: `sudo ./setup-airprint.sh 192.168.x.x` |
| Jobs stuck in queue | Printer IP may have changed — re-run `sudo ./setup-airprint.sh <new-ip>` |
| USB printer not detected | Run `lpinfo -v` to list device URIs, then pass it manually to `lpadmin` |
| Ghost / double-strike on colour docs | Use the AirPrint queue: `sudo ./setup-airprint.sh <ip>` |
| Wrong paper size | Open print dialog → Paper Size → select **A4** |
| Want to regenerate the PPD manually | Run `bash generate-ppd.sh` from the project directory |

---

## Uninstall

```bash
sudo ./uninstall.sh
```

Removes **both** the CUPS raster queue (`Brother_DCP-T420W`) and the AirPrint
queue (`Brother_DCP_T420W_AirPrint`), and deletes the installed PPD.

---

## File Reference

| File | Purpose | Called by |
|------|---------|-----------|
| `generate-ppd.sh` | Builds `Brother_DCP-T420W_CUPS.ppd` from installed Brother driver files | `install.sh` (auto), or run manually |
| `install.sh` | Installs PPD + adds CUPS raster queue (USB or WiFi) | User |
| `setup-airprint.sh` | Adds AirPrint/IPP Everywhere queue — no PPD or filter needed | User |
| `print-pdf-safe.sh` | Pre-flattens a PDF via Ghostscript before printing | User |
| `uninstall.sh` | Removes both queues and the PPD | User |

> **Why is `Brother_DCP-T420W_CUPS.ppd` not in this repo?**
> It is derived from a file Copyright © Brother Industries, Ltd. and cannot be
> distributed here. `generate-ppd.sh` builds it locally from your own installed
> Brother driver files. See [LICENSE](LICENSE) for details.

---

## Why No Official Driver?

Brother provides macOS drivers for the DCP-T310 and DCP-T510W but not the
T420W (the WiFi variant of the T310). The T420W uses the exact same print
engine, ink system, and CUPS filter — so a correctly configured PPD is all
that is needed for the raster path, and standard IPP Everywhere handles the
AirPrint path.

---

## Contributing

Pull requests welcome, especially for:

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
