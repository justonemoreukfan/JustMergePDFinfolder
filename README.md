# JustMergePDFinfolder

## Overview
This repository bundles a set of PowerShell utilities for generating sample PDF documents and merging PDF collections stored on a Windows workstation. All automation happens locally; there is no web server or Node.js runtime required.

## Project Structure
```
JustMergePDFinfolder
├── PDFs
│   └── ExampleShowcase
├── scripts
│   ├── generate-example-pdfs.ps1
│   ├── merge-subfolder-pdfs.ps1
│   ├── merge-subtree-pdfs.ps1
│   └── packages
└── README.md
```

## Prerequisites
- PowerShell 5.1 or later (included with Windows 11)
- Internet access the first time you run a merge script, so the PDFsharp NuGet package can be cached under `scripts/packages`
- Arial font family installed (present on stock Windows 11)

## Scripts
- **generate-example-pdfs.ps1** — creates sample PDFs in [PDFs/ExampleShowcase](PDFs/ExampleShowcase) so you can test the merge pipeline. The repository keeps this folder empty; treat the generated files as disposable artifacts.
- **merge-subfolder-pdfs.ps1** — merges PDFs inside each immediate child folder of [PDFs](PDFs), producing one `<folder>-merged.pdf` alongside the originals. Supports `-OutputRoot` to write results elsewhere and `-Overwrite` to refresh existing files.
- **merge-subtree-pdfs.ps1** — walks the entire tree beneath the PDFs root and merges PDFs in every nested folder. Accepts the same switches as the non-recursive variant and skips the root container by default.

All scripts are unsigned. If your execution policy blocks them, either invoke PowerShell with `-ExecutionPolicy Bypass` for the session or run `Set-ExecutionPolicy -Scope Process Bypass` before executing the scripts.

### Examples
Generate demo files:
```powershell
.\scripts\generate-example-pdfs.ps1
```

Merge each immediate subfolder back into the same directory:
```powershell
.\scripts\merge-subfolder-pdfs.ps1 -Overwrite -Verbose
```

Recursively merge throughout the tree, writing output beside each source set:
```powershell
.\scripts\merge-subtree-pdfs.ps1 -Overwrite -Verbose
```

## License
This project is licensed under the MIT License.