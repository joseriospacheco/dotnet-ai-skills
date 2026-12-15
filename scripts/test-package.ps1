#Requires -Version 7.0
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$sourceRoot = Split-Path -Parent $PSScriptRoot
$testRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('skill package ' + [guid]::NewGuid())
[System.IO.Directory]::CreateDirectory($testRoot) | Out-Null

try {
    $zipPath = Join-Path $testRoot 'dotnet-ai-skills.zip'
    & (Join-Path $PSScriptRoot 'package-skill.ps1') -OutputPath $zipPath | Out-Null
    $hashBefore = (Get-FileHash -LiteralPath $zipPath).Hash
    $refusedOverwrite = $false
    try { & (Join-Path $PSScriptRoot 'package-skill.ps1') -OutputPath $zipPath | Out-Null }
    catch { $refusedOverwrite = $true }
    if (-not $refusedOverwrite -or (Get-FileHash -LiteralPath $zipPath).Hash -ne $hashBefore) {
        throw 'El empaquetador debe conservar un ZIP existente salvo que se indique -Force.'
    }
    & (Join-Path $PSScriptRoot 'package-skill.ps1') -OutputPath $zipPath -Force | Out-Null

    $zip = [System.IO.Compression.ZipFile]::OpenRead($zipPath)
    try {
        foreach ($entry in $zip.Entries) {
            if ($entry.FullName -notmatch '^dotnet-ai-skills/(SKILL\.md|README\.md|ESPECIFICACION_BASE_ARQUITECTURA_DOTNET\.md|(?:commands|docs|agents|scripts)/.+)$' -or
                $entry.FullName -match '(^|/)\.\.?(/|$)|\\|(^|/)(\.git|dist)(/|$)') {
                throw "Entrada inesperada: $($entry.FullName)"
            }
        }
    }
    finally { $zip.Dispose() }

    # Simula las rutas de proyecto documentadas sin tocar instalaciones personales.
    foreach ($agentDirectory in @('.agents', '.claude', '.opencode')) {
        $destination = Join-Path $testRoot "$agentDirectory/skills"
        [System.IO.Compression.ZipFile]::ExtractToDirectory($zipPath, $destination)
        $installedRoot = Join-Path $destination 'dotnet-ai-skills'
        & (Join-Path $PSScriptRoot 'validate-repository.ps1') -Root $installedRoot | Out-Null
        $entryPoint = Get-Content -LiteralPath (Join-Path $installedRoot 'SKILL.md') -Raw
        if ($entryPoint -notmatch '(?s)\A---\r?\nname: dotnet-ai-skills\r?\ndescription: .+?\r?\n---') {
            throw 'El nombre de la skill debe coincidir con la carpeta y declarar su descripción.'
        }
        foreach ($file in (Get-ChildItem -LiteralPath $installedRoot -Recurse -File)) {
            $relative = [System.IO.Path]::GetRelativePath($installedRoot, $file.FullName)
            if ((Get-FileHash -LiteralPath $file.FullName).Hash -ne
                (Get-FileHash -LiteralPath (Join-Path $sourceRoot $relative)).Hash) {
                throw "Contenido alterado: $relative"
            }
        }
        if ((Get-ChildItem -LiteralPath (Join-Path $sourceRoot 'docs') -Recurse -File -Filter '*.md').Count -ne
            (Get-ChildItem -LiteralPath (Join-Path $installedRoot 'docs') -Recurse -File -Filter '*.md').Count) {
            throw 'El paquete debe incluir todas las guías.'
        }
        if ((Get-ChildItem -LiteralPath (Join-Path $sourceRoot 'commands') -Recurse -File -Filter '*.md').Count -ne
            (Get-ChildItem -LiteralPath (Join-Path $installedRoot 'commands') -Recurse -File -Filter '*.md').Count) {
            throw 'El paquete debe incluir todos los comandos invocables.'
        }
    }
    Write-Output 'Paquete válido: tres rutas, referencias completas, hashes y protección de sobrescritura.'
}
finally {
    $resolvedTestRoot = [System.IO.Path]::GetFullPath($testRoot)
    $resolvedTempRoot = [System.IO.Path]::GetFullPath([System.IO.Path]::GetTempPath()).TrimEnd('\', '/') + [System.IO.Path]::DirectorySeparatorChar
    if (-not $resolvedTestRoot.StartsWith($resolvedTempRoot, [System.StringComparison]::OrdinalIgnoreCase) -or
        (Split-Path -Leaf $resolvedTestRoot) -notlike 'skill package *') {
        throw 'La carpeta de prueba queda fuera del directorio temporal esperado.'
    }
    Remove-Item -LiteralPath $resolvedTestRoot -Recurse -Force
}
