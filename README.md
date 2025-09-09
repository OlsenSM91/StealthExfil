# StealthExfil — DNS-Seeded File Encoder & Decoder

## Overview

**StealthExfil** is a PowerShell-based encoder/decoder toolset that allows any file to be converted into an obfuscated, DNS-seeded representation and reconstructed later using only the embedded metadata. This system is designed to work without persistent storage of the original file or visible metadata, making it ideal for secure or covert file transport over untrusted channels.

The system generates a single output text file (`encoded_bundle.txt`) that contains everything required to reconstruct the original binary, including:

* DNS-derived hex dictionary snapshot
* Obfuscated index map
* Embedded original filename and MIME type
* Base64-encoded JSON payload (machine-readable, human-unreadable)

---

## Features

* 🔐 **No visible metadata**: All human-readable fields (filename, MIME, DNS map) are hidden in a Base64-encoded JSON blob.
* 📄 **Single output file**: Only one `.txt` file is needed to transport the encoded content.
* 📡 **Uses live DNS TXT records** (e.g., from `google.com`) to build a static character mapping at time of encoding.
* 💾 **Supports any file type**: PNG, ZIP, DOCX, EXE, XLSX, etc.
* ✅ **No external dependencies**: Uses native PowerShell, works offline after encoding.
* 💥 **Fast decoding**: Decoding is a single-pass reconstruction using embedded map.

---

## Files

* `encode.ps1`: Takes an input file and outputs a single `encoded_bundle.txt` (Base64+JSON format)
* `decode.ps1`: Reconstructs the original file from the bundle, saving it to the same directory

---

## Usage

### Encode a File

```powershell
.\encode.ps1 -InputFilePath ".\logo.png"
```

**Output:**

* `encoded_bundle.txt` (Base64-encoded, obfuscated data blob)

### Decode a File

```powershell
.\decode.ps1 -i ".\encoded_bundle.txt"
```

**Output:**

* Reconstructed file saved as `reconstructed_<original_filename>` (in the same directory as the bundle)

---

## Structure of `encoded_bundle.txt`

This file is a **Base64-encoded JSON object**. After decoding, it contains:

```json
{
  "o": "logo.png",
  "m": "image/png",
  "d": "google.com",
  "r": "cccdaefc...",
  "i": "23,11,4,..."
}
```

| Key | Description                                                         |
| --- | ------------------------------------------------------------------- |
| `o` | Original filename                                                   |
| `m` | MIME type                                                           |
| `d` | DNS domain used to build the character dictionary                   |
| `r` | Snapshot of the DNS "road" (hex character stream used for encoding) |
| `i` | Comma-separated index list (used to rebuild hex string)             |

---

## Requirements

* Windows PowerShell 5.x or later
* DNS access for initial encoding (decoder works offline)

---

## Notes

* The decoder validates live TXT records during decoding, but falls back to embedded data for integrity.
* The encoder queries TXT records from a single domain (`google.com` by default). You can modify this if you control your own TXT record infrastructure.

---

## Legal Disclaimer

This tool is provided for educational and authorized security research purposes only. Misuse of this tool in environments without permission may violate local laws and regulations.
