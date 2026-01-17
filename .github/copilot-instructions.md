# Copilot Agent Guidelines

## Project snapshot
- PowerShell automation lives under [scripts](../scripts); these scripts are the only supported interface for generating or merging PDFs.
- Sample fixtures belong in [PDFs](../PDFs). Keep repository copies empty; scripts create test data on demand.
- `generate-example-pdfs.ps1` depends on PdfSharp extracted into `scripts/packages`; the merge scripts bootstrap this cache automatically when needed.

## Usage
- Run scripts directly from PowerShell. If execution policy blocks them, use `-ExecutionPolicy Bypass` for the session.
- `merge-subfolder-pdfs.ps1` merges PDFs per immediate child folder.
- `merge-subtree-pdfs.ps1` walks subdirectories recursively.
- `generate-example-pdfs.ps1` writes demo PDFs under `PDFs/ExampleShowcase` for testing.

## Operational notes
- Delete `scripts/packages` and any generated PDFs before committing; the scripts will recreate them when someone runs the tools locally.
- Keep configuration and secrets out of the repo; no environment variables are required for the scripts.
