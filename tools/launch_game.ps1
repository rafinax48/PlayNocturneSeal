param(
    [ValidateSet("play", "editor")]
    [string]$Mode = "play"
)

$ErrorActionPreference = "SilentlyContinue"
$projectDir = Split-Path -Parent $PSScriptRoot
$cacheFile = Join-Path $projectDir ".godot_exe_path.txt"

function Find-GodotExe {
    if (Test-Path $cacheFile) {
        $cached = (Get-Content $cacheFile -Raw).Trim()
        if ($cached -and (Test-Path $cached)) {
            return $cached
        }
    }

    if ($env:GODOT_BIN -and (Test-Path $env:GODOT_BIN)) {
        return $env:GODOT_BIN
    }

    foreach ($cmdName in @("godot", "godot4", "godot_win64")) {
        $cmd = Get-Command $cmdName -ErrorAction SilentlyContinue
        if ($cmd -and $cmd.Source -and (Test-Path $cmd.Source)) {
            return $cmd.Source
        }
    }

    $searchRoots = @(
        (Join-Path $env:USERPROFILE "Downloads"),
        (Join-Path $env:USERPROFILE "Desktop"),
        (Join-Path $env:USERPROFILE "Documents"),
        $env:LOCALAPPDATA,
        (Join-Path $env:LOCALAPPDATA "Programs"),
        "C:\Program Files",
        "C:\Program Files (x86)",
        "C:\Godot",
        "C:\Program Files (x86)\Steam\steamapps\common\Godot Engine",
        "D:\Godot",
        "D:\Games",
        "D:\Downloads",
        (Join-Path $env:USERPROFILE "scoop\apps\godot\current")
    )

    $candidates = @()
    foreach ($root in $searchRoots) {
        if ($root -and (Test-Path $root)) {
            $found = Get-ChildItem -Path $root -Filter "*Godot*.exe" -Recurse -Depth 3 -File -ErrorAction SilentlyContinue
            if ($found) {
                $candidates += $found
            }
        }
    }

    if ($candidates.Count -gt 0) {
        $preferred = $candidates | Where-Object { $_.Name -match "Godot.*4" -and $_.Name -notmatch "console" } | Select-Object -First 1
        if (-not $preferred) {
            $preferred = $candidates | Where-Object { $_.Name -notmatch "console" } | Select-Object -First 1
        }
        if (-not $preferred) {
            $preferred = $candidates | Select-Object -First 1
        }
        if ($preferred) {
            return $preferred.FullName
        }
    }

    Add-Type -AssemblyName System.Windows.Forms | Out-Null
    [System.Windows.Forms.Application]::EnableVisualStyles()
    $dialog = New-Object System.Windows.Forms.OpenFileDialog
    $dialog.Title = "Pilih file Godot 4 (.exe) - hanya sekali saja"
    $dialog.Filter = "Godot Executable (*.exe)|*Godot*.exe|All Executables (*.exe)|*.exe"
    $dialog.InitialDirectory = Join-Path $env:USERPROFILE "Downloads"

    if ($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        if (Test-Path $dialog.FileName) {
            return $dialog.FileName
        }
    }

    return $null
}

$godotExe = Find-GodotExe
if (-not $godotExe) {
    Write-Host "Godot 4 executable tidak ditemukan atau pemilihan dibatalkan." -ForegroundColor Red
    Write-Host "Pastikan Godot 4 sudah terinstall, lalu jalankan ulang launcher ini." -ForegroundColor Yellow
    pause
    exit 1
}

Set-Content -Path $cacheFile -Value $godotExe -Encoding UTF8

if ($Mode -eq "play") {
    $assetsDir = Join-Path $projectDir "assets"
    $needsImport = $false
    if (Test-Path $assetsDir) {
        $assetFiles = Get-ChildItem -Path $assetsDir -Recurse -File -Include *.png,*.wav -ErrorAction SilentlyContinue
        foreach ($af in $assetFiles) {
            $impPath = "$($af.FullName).import"
            if (-not (Test-Path $impPath)) {
                $needsImport = $true
                break
            }
            if ($af.LastWriteTimeUtc -gt (Get-Item $impPath).LastWriteTimeUtc) {
                $needsImport = $true
                break
            }
        }
    }

    if ($needsImport) {
        Write-Host "Importing pixel-art and audio assets..." -ForegroundColor Cyan
        Start-Process -FilePath $godotExe -ArgumentList "--headless --path `"$projectDir`" --import" -Wait -NoNewWindow
    }

    Start-Process -FilePath $godotExe -ArgumentList "--path `"$projectDir`""
} else {
    Start-Process -FilePath $godotExe -ArgumentList "--editor --path `"$projectDir`""
}
