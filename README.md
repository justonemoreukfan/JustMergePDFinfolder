# JustMergePDFinfolder

## Overview
This repository contains three PowerShell scripts. The two primary commands merge PDF files stored under a chosen folder—one combines the PDFs within each immediate subfolder, the other walks the entire tree. The third script is an optional helper that generates sample PDFs so you can try the workflow without supplying your own documents.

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
- Windows 11 (the scripts were authored and tested on this platform)
- Internet access the first time you run a merge script so the PDFsharp NuGet package can be cached under `scripts/packages`

## Scripts
- **merge-subfolder-pdfs.ps1** — merges the PDF files contained in each immediate child folder beneath the root you specify. The script emits one `<folder>-merged.pdf` per subfolder and leaves the originals untouched.
  - Merge the default `PDFs` folder in place: `.\scripts\merge-subfolder-pdfs.ps1 -Verbose`
  - Merge to a different location: `.\scripts\merge-subfolder-pdfs.ps1 -OutputRoot 'C:\Exports' -Overwrite`
- **merge-subtree-pdfs.ps1** — walks every subdirectory under the chosen root and produces a merged PDF for each folder that contains PDFs. Useful when documents are nested several levels deep.
  - Recursively merge the default tree: `.\scripts\merge-subtree-pdfs.ps1 -Verbose -Overwrite`
  - Merge an alternate source tree and write results elsewhere: `.\scripts\merge-subtree-pdfs.ps1 -PdfRoot 'D:\MyDocs' -OutputRoot 'D:\Results'`
- **generate-example-pdfs.ps1** — optional helper that drops two sample documents into [PDFs/ExampleShowcase](PDFs/ExampleShowcase) so you can trial the merge scripts without preparing input files. The repository keeps this folder empty; generated PDFs are disposable.
  - Create the sample PDFs: `.\scripts\generate-example-pdfs.ps1`
  - Generate then merge in one go: `.\scripts\generate-example-pdfs.ps1; .\scripts\merge-subfolder-pdfs.ps1 -Overwrite`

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
