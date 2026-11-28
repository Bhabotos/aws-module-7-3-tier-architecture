<#
.SYNOPSIS
  Builds the two application bundles (backend + frontend) from an explicit allowlist.

.DESCRIPTION
  - Reads ONLY the files listed in $bundles below from the Module 4 source folder.
  - Never reads backend\.env and never copies node_modules or any other file.
  - Writes flat zips (no sub-folders) so entry names are Linux-compatible.
  - Re-opens each zip and fails if its entries differ from the allowlist.
  - Does not modify the source folder and does not call AWS or Terraform.

.EXAMPLE
  .\scripts\build-bundles.ps1
#>
[CmdletBinding()]
param(
  [string]$SourceRoot = 'D:\AWS-3Tier-Todo-App',
  [string]$OutputDir  = (Join-Path $PSScriptRoot '..\app-bundle')
)

$ErrorActionPreference = 'Stop'

# Explicit allowlist: zip name -> files relative to $SourceRoot.
$bundles = [ordered]@{
  'backend-bundle.zip'  = @(
    'backend\server.js',
    'backend\db.js',
    'backend\package.json',
    'backend\package-lock.json',
    'database\schema.sql'
  )
  'frontend-bundle.zip' = @(
    'frontend\index.html',
    'frontend\style.css',
    'frontend\app.js'
  )
}

# Defense in depth: no entry may look like a secret or dependency folder.
$forbidden = '(^|[\\/])(\.env.*|node_modules|\.git|\.aws)([\\/]|$)|\.(pem|key|ppk)$|credential'

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

if (-not (Test-Path -LiteralPath $SourceRoot -PathType Container)) {
  throw "Source folder not found: $SourceRoot"
}
New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null
$OutputDir = (Resolve-Path -LiteralPath $OutputDir).Path

$summary = foreach ($zipName in $bundles.Keys) {
  $zipPath  = Join-Path $OutputDir $zipName
  $expected = @()
  if (Test-Path -LiteralPath $zipPath) { Remove-Item -LiteralPath $zipPath -Force }

  $zip = [System.IO.Compression.ZipFile]::Open($zipPath, [System.IO.Compression.ZipArchiveMode]::Create)
  try {
    foreach ($rel in $bundles[$zipName]) {
      $src = Join-Path $SourceRoot $rel
      if (-not (Test-Path -LiteralPath $src -PathType Leaf)) { throw "Missing allowlisted file: $src" }
      $entryName = Split-Path -Leaf $rel          # flat entry name, no folders
      [void][System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
        $zip, $src, $entryName, [System.IO.Compression.CompressionLevel]::Optimal)
      $expected += $entryName
    }
  }
  finally { $zip.Dispose() }

  # Verify what is actually inside the archive.
  $zip = [System.IO.Compression.ZipFile]::OpenRead($zipPath)
  try { $actual = @($zip.Entries | ForEach-Object { $_.FullName }) }
  finally { $zip.Dispose() }

  $diff = Compare-Object -ReferenceObject $expected -DifferenceObject $actual
  if ($diff) { throw "$zipName entries differ from the allowlist: $($diff | Out-String)" }
  foreach ($name in $actual) {
    if ($name -match '[\\/]')     { throw "$zipName entry is not flat (Linux path problem): $name" }
    if ($name -match $forbidden)  { throw "$zipName contains a forbidden entry: $name" }
  }

  [pscustomobject]@{
    Bundle  = $zipName
    Entries = ($actual -join ', ')
    Bytes   = (Get-Item -LiteralPath $zipPath).Length
    SHA256  = (Get-FileHash -LiteralPath $zipPath -Algorithm SHA256).Hash
  }
}

$summary | Format-List
Write-Host "Bundles written to: $OutputDir"
