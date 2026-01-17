# Generates two illustrative PDF samples inside the ExampleShowcase folder.
[CmdletBinding()]
param(
    [Parameter()]
    [string]$OutputFolder
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$script:ScriptRoot = if ($PSScriptRoot) {
    $PSScriptRoot
} elseif ($MyInvocation.MyCommand.Path) {
    Split-Path -Parent $MyInvocation.MyCommand.Path
} else {
    (Get-Location).Path
}

if (-not $OutputFolder) {
    $OutputFolder = Join-Path (Split-Path -Parent $script:ScriptRoot) 'PDFs/ExampleShowcase'
}

if (-not (Test-Path $OutputFolder)) {
    $null = New-Item -ItemType Directory -Path $OutputFolder -Force
}

function Get-PdfSharpAssemblyPath {
    param(
        [string]$Version = '1.50.5147'
    )

    $packageRoot = Join-Path $script:ScriptRoot 'packages'
    $extractRoot = Join-Path $packageRoot "PdfSharp.$Version"

    $dllItem = if (Test-Path $extractRoot) {
        Get-ChildItem -Path $extractRoot -Filter PdfSharp.dll -Recurse -File | Select-Object -First 1
    }

    if (-not $dllItem) {
        $nupkgPath = Join-Path $packageRoot "pdfsharp.$Version.nupkg"
        if (-not (Test-Path $nupkgPath)) {
            throw "PdfSharp package version $Version is not available. Run merge-subfolder-pdfs.ps1 once to bootstrap it."
        }

        $dllItem = Get-ChildItem -Path $extractRoot -Filter PdfSharp.dll -Recurse -File | Select-Object -First 1
    }

    if (-not $dllItem) {
        throw "Unable to locate PdfSharp.dll under $extractRoot."
    }

    return (Resolve-Path $dllItem.FullName).ProviderPath
}

$assemblyPath = Get-PdfSharpAssemblyPath
Add-Type -Path $assemblyPath

function New-ExamplePdf {
    param(
        [string]$Path,
        [string]$Title,
        [string[]]$Lines
    )

    $doc = New-Object PdfSharp.Pdf.PdfDocument
    $doc.Info.Title = $Title
    $doc.Info.Author = 'Example Showcase Generator'
    $doc.Info.Subject = $Title

    $page = $doc.AddPage()
    $gfx = [PdfSharp.Drawing.XGraphics]::FromPdfPage($page)

    $titleFont = New-Object PdfSharp.Drawing.XFont('Arial', 26, [PdfSharp.Drawing.XFontStyle]::Bold)
    $bodyFont = New-Object PdfSharp.Drawing.XFont('Arial', 14, [PdfSharp.Drawing.XFontStyle]::Regular)

    $headerBrush = [PdfSharp.Drawing.XBrushes]::DarkSlateGray
    $bodyBrush = [PdfSharp.Drawing.XBrushes]::Black

    $gfx.DrawString($Title, $titleFont, $headerBrush, 48, 90)

    $y = 140
    foreach ($line in $Lines) {
        $gfx.DrawString($line, $bodyFont, $bodyBrush, 54, $y)
        $y += 26
    }

    $doc.Save($Path)
    $doc.Close()
}

$newFiles = @()

$newFiles += New-ExamplePdf -Path (Join-Path $OutputFolder 'Innovation-Digest.pdf') -Title 'Innovation Digest - Q1 Highlights' -Lines @(
    '- Solar kiosks piloted in three city hubs',
    '- Scheduling revamp reduced wait times by 18 percent',
    '- Drone courier prototype completed 42 test routes',
    '- Analytics instrumentation planned for next sprint'
)

$newFiles += New-ExamplePdf -Path (Join-Path $OutputFolder 'Garden-Workshop-Agenda.pdf') -Title 'Community Garden Workshop Agenda' -Lines @(
    '09:00  Welcome coffee and seed swap',
    '09:30  Soil diagnostics lab',
    '10:45  Vertical bed build-along',
    '12:00  Seasonal recipe tasting',
    '13:15  Pollinator-friendly planting walk'
)

Write-Host "Generated example PDFs in $OutputFolder" -ForegroundColor Green
