# GDPR Passport Masker

[![Tests](https://github.com/erikwebb/gdpr-passport-masker/actions/workflows/test.yml/badge.svg)](https://github.com/erikwebb/gdpr-passport-masker/actions/workflows/test.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://opensource.org/licenses/MIT)

A private, client-side web application and macOS CLI utility to automatically redact Machine Readable Zone (MRZ) biometric data and apply anti-tamper check-in watermarks to passport scans for European accommodation check-ins under GDPR data minimization compliance.

🌐 **Live Web Application**: **[https://erikwebb.github.io/gdpr-passport-masker/](https://erikwebb.github.io/gdpr-passport-masker/)**  
Part of the **[Erik Webb Tools Collection](https://erikwebb.github.io/)**.

---

## Why This Exists (GDPR Article 5.1(c))

Under **EU GDPR Article 5.1(c) (Data Minimization)** and official enforcement decisions across Europe (e.g. Spain's AEPD, Netherlands AP, and Italy's Garante):
- Accommodations are only legally authorized to record guest identity text details (Name, Date of Birth, Passport Number).
- **Accommodations are prohibited from collecting or storing unredacted photocopies or scans of passports**, as full scans contain sensitive biometric data (photographs, signatures, and raw MRZ codes).

This tool creates a secure, redacted, and watermarked document that prevents identity theft or secondary reuse.

---

## Features

- **100% Client-Side Privacy**: All processing runs in memory inside your browser using HTML5 Canvas. Zero images, scans, or text are ever transmitted across the network. Enforced by a strict **Content Security Policy (CSP)** and **Subresource Integrity (SRI)** script verification.
- **Orientation & Rotation Controls**: Rotate scans 90° clockwise or counter-clockwise to correctly orient photos taken from smartphones or flatbed scanners.
- **Clipboard Integration**: Paste images directly with `Cmd+V` / `Ctrl+V`, and copy the finished masked document directly to your clipboard with one click.
- **Check-in Date Stamping**: Optional date stamp in watermarks (e.g. `FOR GRAND HOTEL BERLIN CHECK-IN ONLY — 2026-11-02`) per European Data Protection Authority guidelines to prevent future unauthorized reuse.
- **Adjustable MRZ Redaction**: Fine-tune blackout bar height and vertical offset to account for varying scan margins and passport formats.
- **Multi-Page PDF Support**: Interactive page navigation to select and render any page of a multi-page PDF at crisp 300 DPI scan resolution.
- **Universal Format & Export Options**: Drag and drop PNG, JPG, WebP, HEIC (iPhone photos), and PDF. Export to high-resolution PNG (lossless) or JPEG (compact / high-compatibility).
- **AI & OCR Friendly**: Watermarks use translucent red without harsh black borders, and document type headers (`PASSPORT`, `UNITED STATES OF AMERICA`, `P USA`) are kept unobstructed so automated verification systems recognize the document without error.
- **High-Performance Canvas Rendering**: Direct DOM canvas rendering with zero memory bloat during live typing.

---

## macOS CLI & Desktop Integration

For quick access directly from your terminal or Finder:

### Terminal CLI Mode

```bash
# Display help and usage:
secure_passport --help

# Open the web application directly:
secure_passport

# Open and preload a specific scan and hotel name:
secure_passport /path/to/passport.jpg "Grand Hotel Berlin"
```

When provided with a file, `secure_passport` starts a lightweight ephemeral local bridge, preloads your scan into your default browser with a cryptographically secure one-time session token, and gracefully exits.

### Quick Setup

```bash
# Link to your PATH:
ln -sf "$PWD/gdpr_passport_masker.sh" ~/bin/secure_passport
```

---

## Testing

Run the automated test suite locally:

```bash
python3 -m unittest discover -s tests -v
```

The test suite validates:
- Strict Content Security Policy (CSP) headers and Subresource Integrity (SRI) hashes
- Required interactive DOM elements and default values
- Ephemeral CLI bridge session-token authentication and single-use replay protection
- Shell script executable permissions and syntax

---

## Disclaimer

> [!WARNING]
> **Experimental / AI-Generated Tool**: This application is **100% LLM-generated** (created using Gemini / Antigravity). It is provided strictly on an "as-is" basis with **no promise or guarantee of quality, accuracy, reliability, or legal fitness**. Always review and verify your masked and watermarked documents manually prior to sharing them.

---

## License & Author

Created by [Erik Webb](https://erikwebb.github.io/) — Software Architect & Engineering Leader.  
Open source under the MIT License.
