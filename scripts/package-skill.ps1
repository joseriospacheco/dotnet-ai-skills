#Requires -Version 7.0
[CmdletBinding()]
param(
    [string] $OutputPath = (Join-Path (Split-Path -Parent $PSScriptRoot) 'dist/dotnet-ai-skills.zip'),
    [switch] $Force
)

$ErrorActionPreference = 'Stop'
$sourceRoot = Split-Path -Parent $PSScriptRoot
$archivePath = [System.IO.Path]::GetFullPath($OutputPath)
if ([System.IO.Path]::GetExtension($archivePath) -ne '.zip') {
    throw 'OutputPath debe terminar en .zip.'
}

& (Join-Path $PSScriptRoot 'validate-repository.ps1') -Root $sourceRoot | Write-Verbose

# Lista explícita: no distribuir .git, configuración local ni salidas anteriores.
$rootFiles = @('SKILL.md', 'README.md', 'ESPECIFICACION_BASE_ARQUITECTURA_DOTNET.md')
$files = @($rootFiles | ForEach-Object { Get-Item -LiteralPath (Join-Path $sourceRoot $_) })
foreach ($directory in @('commands', 'docs', 'agents', 'scripts')) {
    $files += Get-ChildItem -LiteralPath (Join-Path $sourceRoot $directory) -Recurse -File |
        Where-Object { $_.Extension -in @('.md', '.yaml', '.ps1') }
}

[System.IO.Directory]::CreateDirectory([System.IO.Path]::GetDirectoryName($archivePath)) | Out-Null
$mode = if ($Force) { [System.IO.FileMode]::Create } else { [System.IO.FileMode]::CreateNew }
$stream = [System.IO.File]::Open($archivePath, $mode)
try {
    $archive = [System.IO.Compression.ZipArchive]::new(
        $stream, [System.IO.Compression.ZipArchiveMode]::Create, $true)
    try {
        foreach ($file in ($files | Sort-Object FullName)) {
            $relative = [System.IO.Path]::GetRelativePath($sourceRoot, $file.FullName).Replace('\', '/')
            [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
                $archive, $file.FullName, "dotnet-ai-skills/$relative",
                [System.IO.Compression.CompressionLevel]::Optimal) | Out-Null
        }
    }
    finally { $archive.Dispose() }
}
finally { $stream.Dispose() }

Write-Output $archivePath
