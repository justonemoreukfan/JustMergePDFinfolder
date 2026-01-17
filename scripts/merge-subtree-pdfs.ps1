# Recursively merges PDFs in every subfolder under the target root into one combined file per folder.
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

function Process-Folder {
    param(
        [System.IO.DirectoryInfo]$Folder,
        [string]$RelativePath,
        [switch]$SkipCurrent
    )

    if (-not $SkipCurrent) {
        $pdfFiles = Get-ChildItem -Path $Folder.FullName -Filter *.pdf -File | Sort-Object Name
        if ($pdfFiles) {
            if ([string]::IsNullOrWhiteSpace($OutputRoot)) {
                $targetDirectory = $Folder.FullName
            }
            else {
                $targetDirectory = Join-Path $OutputRoot $RelativePath
            }

            $outputFile = Join-Path $targetDirectory ($Folder.Name + '-merged.pdf')

            if ((Test-Path $outputFile) -and -not $Overwrite.IsPresent) {
                Write-Warning "Skipping $($Folder.FullName); output already exists. Use -Overwrite to replace it."
            }
            else {
                Merge-PdfFiles -InputFiles $pdfFiles.FullName -OutputPath $outputFile
                Write-Host "Created '$outputFile'" -ForegroundColor Green
            }
        }
        elseif ($PSCmdlet.MyInvocation.BoundParameters['Verbose']) {
            Write-Verbose "Skipping $($Folder.FullName); no PDFs found."
        }
    }

    $subfolders = Get-ChildItem -Path $Folder.FullName -Directory | Sort-Object Name
    foreach ($subfolder in $subfolders) {
        $childRelative = if ([string]::IsNullOrWhiteSpace($RelativePath)) {
            $subfolder.Name
        }
        else {
            Join-Path $RelativePath $subfolder.Name
        }

        Process-Folder -Folder $subfolder -RelativePath $childRelative
    }
}

Ensure-PdfSharp

if (-not (Test-Path $PdfRoot)) {
    throw "PDF root '$PdfRoot' was not found."
}

$rootFolder = Get-Item -Path $PdfRoot
Process-Folder -Folder $rootFolder -RelativePath '' -SkipCurrent
