# Fabrique la version Windows de BUTIN, à envoyer à des amis (ils n'ont pas besoin de Godot).
#
# Usage, depuis le dossier du projet :
#   powershell -ExecutionPolicy Bypass -File tools\exporter_windows.ps1
#
# La première fois, il télécharge les « modèles d'exportation » officiels de Godot 4.7.2
# (1,28 Go, depuis github.com/godotengine/godot), vérifie leur empreinte, et les installe.
# Résultat : build\BUTIN-windows.zip (le jeu complet, un seul fichier BUTIN.exe dedans).

param(
    [string]$Godot = "$env:USERPROFILE\Desktop\Godot_4.7.2\Godot_v4.7.2-stable_win64_console.exe"
)
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue" # Sans barre de progression, le téléchargement va bien plus vite.
$projet = Split-Path -Parent $PSScriptRoot
$version = "4.7.2-stable"
$modeles = Join-Path $env:APPDATA "Godot\export_templates\4.7.2.stable"

if (-not (Test-Path (Join-Path $modeles "windows_release_x86_64.exe"))) {
    Write-Host "Modèles d'exportation absents : téléchargement (1,28 Go)…"
    $tpz = Join-Path $env:TEMP "godot_export_templates_$version.tpz"
    $base = "https://github.com/godotengine/godot/releases/download/$version"
    $fichier = "Godot_v$version`_export_templates.tpz"
    # Déjà téléchargé lors d'un essai précédent ? On le garde (l'empreinte dira s'il est complet).
    if (-not (Test-Path $tpz)) { Invoke-WebRequest "$base/$fichier" -OutFile $tpz }
    $sommes = (Invoke-WebRequest "$base/SHA512-SUMS.txt" -UseBasicParsing).Content
    if ($sommes -is [byte[]]) { $sommes = [Text.Encoding]::UTF8.GetString($sommes) } # GitHub l'envoie en binaire.
    $ligne = $sommes -split "`n" | Where-Object { $_.Trim().EndsWith(" $fichier") } | Select-Object -First 1
    $attendu = ($ligne -split "\s+")[0]
    $obtenu = (Get-FileHash $tpz -Algorithm SHA512).Hash.ToLower()
    if ($obtenu -ne $attendu.Trim().ToLower()) {
        Remove-Item -Force $tpz
        throw "Empreinte incorrecte : le téléchargement est abîmé (relance le script pour réessayer)."
    }
    Write-Host "Empreinte vérifiée. Installation…"
    # Un .tpz est un zip : on n'en sort que ce qu'il faut pour Windows (le reste fait plusieurs Go).
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    New-Item -ItemType Directory -Force $modeles | Out-Null
    $archive = [System.IO.Compression.ZipFile]::OpenRead($tpz)
    try {
        foreach ($entree in $archive.Entries) {
            if ($entree.Name -like "windows_*" -or $entree.Name -eq "version.txt") {
                [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entree, (Join-Path $modeles $entree.Name), $true)
            }
        }
    } finally { $archive.Dispose() }
    Remove-Item -Force $tpz
}

$sortie = Join-Path $projet "build\windows"
New-Item -ItemType Directory -Force $sortie | Out-Null
Write-Host "Export de BUTIN.exe…"
& $Godot --headless --path $projet --export-release "Windows" (Join-Path $sortie "BUTIN.exe")
$zip = Join-Path $projet "build\BUTIN-windows.zip"
if (Test-Path $zip) { Remove-Item $zip }
Compress-Archive -Path (Join-Path $sortie "*") -DestinationPath $zip
Write-Host "Fini : $zip"
Write-Host "Envoie ce zip à tes amis : ils le décompressent et lancent BUTIN.exe."
