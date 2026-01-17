# Merges all PDF files in each subfolder of the target root into one combined file per subfolder.
[CmdletBinding()]
param(
    [Parameter()]
    [string]$PdfRoot,

    [Parameter()]
    [string]$OutputRoot,

    [switch]$Overwrite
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

if (-not $PdfRoot) {
    $PdfRoot = Join-Path (Split-Path -Parent $script:ScriptRoot) 'PDFs'
}

function Ensure-PdfSharp {
    param(
        [string]$Version = '1.50.5147'
    )

    $packageRoot = Join-Path $script:ScriptRoot 'packages'
    if (-not (Test-Path $packageRoot)) {
        $null = New-Item -ItemType Directory -Path $packageRoot
    }

    $extractRoot = Join-Path $packageRoot "PdfSharp.$Version"
    $dllItem = if (Test-Path $extractRoot) {
        Get-ChildItem -Path $extractRoot -Filter PdfSharp.dll -Recurse -File | Select-Object -First 1
    }

    if (-not $dllItem) {
        Write-Verbose "Downloading PdfSharp $Version..."
        $packageUrl = "https://globalcdn.nuget.org/packages/pdfsharp.$Version.nupkg"
        $nupkgPath = Join-Path $packageRoot "pdfsharp.$Version.nupkg"

        if (-not (Test-Path $nupkgPath)) {
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            Invoke-WebRequest -Uri $packageUrl -OutFile $nupkgPath
        }

        if (Test-Path $extractRoot) {
            Remove-Item -Path $extractRoot -Recurse -Force
        }

        $null = New-Item -ItemType Directory -Path $extractRoot
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        [System.IO.Compression.ZipFile]::ExtractToDirectory($nupkgPath, $extractRoot)

        $dllItem = Get-ChildItem -Path $extractRoot -Filter PdfSharp.dll -Recurse -File | Select-Object -First 1
    }

    if (-not $dllItem) {
        throw "PdfSharp.dll was not found under '$extractRoot'."
    }

    $dllPath = (Resolve-Path $dllItem.FullName).ProviderPath

    $alreadyLoaded = [AppDomain]::CurrentDomain.GetAssemblies() | Where-Object { $_.Location -eq $dllPath }
    if (-not $alreadyLoaded) {
        Add-Type -Path $dllPath
    }
}

function Merge-PdfFiles {
    param(
        [string[]]$InputFiles,
        [string]$OutputPath
    )

    if (-not $InputFiles -or $InputFiles.Count -eq 0) {
        throw 'Merge-PdfFiles requires at least one input file.'
    }

    $directory = Split-Path -Parent $OutputPath
    if (-not (Test-Path $directory)) {
        $null = New-Item -ItemType Directory -Path $directory -Force
    }

    $outputDocument = New-Object PdfSharp.Pdf.PdfDocument

    try {
        foreach ($file in $InputFiles) {
            Write-Verbose "Adding pages from $file"
            $importDocument = [PdfSharp.Pdf.IO.PdfReader]::Open($file, [PdfSharp.Pdf.IO.PdfDocumentOpenMode]::Import)
            try {
                for ($idx = 0; $idx -lt $importDocument.PageCount; $idx++) {
                    $page = $importDocument.Pages[$idx]
                    [void]$outputDocument.AddPage($page)
                }
            }
            finally {
                $importDocument.Close()
            }
        }

        $outputDocument.Save($OutputPath)
    }
    finally {
        $outputDocument.Close()
    }
}

Ensure-PdfSharp

if (-not (Test-Path $PdfRoot)) {
    throw "PDF root '$PdfRoot' was not found."
}

$folders = Get-ChildItem -Path $PdfRoot -Directory | Sort-Object Name
if (-not $folders) {
    Write-Warning "No subfolders found in '$PdfRoot'. Nothing to merge."
    return
}

foreach ($folder in $folders) {
    try {
        $pdfFiles = Get-ChildItem -Path $folder.FullName -Filter *.pdf -File | Sort-Object Name
        if (-not $pdfFiles) {
            Write-Verbose "Skipping $($folder.Name); no PDFs found."
            continue
        }

        if ([string]::IsNullOrWhiteSpace($OutputRoot)) {
            $targetDirectory = $folder.FullName
        }
        else {
            $targetDirectory = Join-Path $OutputRoot $folder.Name
        }

        $outputFile = Join-Path $targetDirectory ($folder.Name + '-merged.pdf')

        if ((Test-Path $outputFile) -and -not $Overwrite.IsPresent) {
            Write-Warning "Skipping $($folder.Name); output already exists. Use -Overwrite to replace it."
            continue
        }

        Merge-PdfFiles -InputFiles $pdfFiles.FullName -OutputPath $outputFile
        Write-Host "Created '$outputFile'" -ForegroundColor Green
    }
    catch {
        Write-Error "Failed to merge PDFs in '$($folder.FullName)': $_"
    }
}
