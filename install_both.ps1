param(
    [switch]$SkipLaunch,
    [switch]$ForceUpdateClack
)

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$suiteRoot = $PSScriptRoot
$desktopDir = [Environment]::GetFolderPath('Desktop')
$ssqShortcutName = "$([char]0x53CC)$([char]0x8272)$([char]0x7403)3D$([char]0x6447)$([char]0x5956)$([char]0x7B3C).lnk"

function New-DesktopLink {
    param(
        [string]$LinkPath,
        [string]$TargetExe,
        [string]$Desc
    )
    if (-not (Test-Path $TargetExe)) { return }
    $wsh = New-Object -ComObject WScript.Shell
    $sc = $wsh.CreateShortcut($LinkPath)
    $sc.TargetPath = $TargetExe
    $sc.WorkingDirectory = (Split-Path $TargetExe -Parent)
    $sc.IconLocation = "$TargetExe,0"
    $sc.Description = $Desc
    $sc.Save()
}

function Find-ClackExecutable {
    # 1. Check Start Menu shortcuts created by official Clack Clack NSIS installer
    $startDirs = @(
        (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'),
        (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs')
    )
    foreach ($sd in $startDirs) {
        if (Test-Path $sd) {
            $lnks = Get-ChildItem -Path $sd -Filter '*Clack*.lnk' -Recurse -ErrorAction SilentlyContinue
            foreach ($lnk in $lnks) {
                try {
                    $wsh = New-Object -ComObject WScript.Shell
                    $tp = $wsh.CreateShortcut($lnk.FullName).TargetPath
                    if ($tp -and (Test-Path $tp) -and ($tp -notmatch 'uninst')) {
                        return $tp
                    }
                } catch {}
            }
        }
    }

    # 2. Check Windows Uninstall Registry keys (Current User & Local Machine)
    $regRoots = @(
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )
    foreach ($rk in $regRoots) {
        $items = Get-ItemProperty -Path $rk -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -match 'Clack' }
        foreach ($it in $items) {
            if ($it.DisplayIcon) {
                $icoExe = ($it.DisplayIcon -split ',')[0].Trim('"')
                if ((Test-Path $icoExe) -and ($icoExe -match '\.exe$') -and ($icoExe -notmatch 'uninst')) {
                    return $icoExe
                }
            }
            if ($it.InstallLocation -and (Test-Path $it.InstallLocation)) {
                $found = Get-ChildItem -Path $it.InstallLocation -Filter '*.exe' -ErrorAction SilentlyContinue |
                         Where-Object { $_.Name -notmatch 'uninst' } | Select-Object -First 1
                if ($found) { return $found.FullName }
            }
        }
    }

    # 3. Check standard Tauri / NSIS per-user and per-machine install folders
    $candidates = @(
        (Join-Path $env:LOCALAPPDATA 'Clack Clack\Clack Clack.exe'),
        (Join-Path $env:LOCALAPPDATA 'Clack Clack\clack-clack.exe'),
        (Join-Path $env:LOCALAPPDATA 'Programs\Clack Clack\Clack Clack.exe'),
        (Join-Path $env:LOCALAPPDATA 'Programs\Clack Clack\clack-clack.exe'),
        (Join-Path $env:ProgramFiles 'Clack Clack\Clack Clack.exe'),
        (Join-Path $env:ProgramFiles 'Clack Clack\clack-clack.exe')
    )
    foreach ($c in $candidates) {
        if (Test-Path $c) { return $c }
    }
    return $null
}

Write-Host "[1/2] Deploying Project 1: SsqLottoPet (3D Double Color Ball Cage Pet)..."
$ssqExe = Join-Path $suiteRoot 'ssq-cage-pet\dist\SsqLottoPet.exe'
$ssqBuild = Join-Path $suiteRoot 'ssq-cage-pet\src\build.ps1'
if (-not (Test-Path $ssqExe)) {
    powershell -NoProfile -ExecutionPolicy Bypass -File $ssqBuild
}
if (-not (Test-Path $ssqExe)) {
    throw "Failed to locate or build SsqLottoPet.exe"
}

$ssqLnk = Join-Path $desktopDir $ssqShortcutName
New-DesktopLink -LinkPath $ssqLnk -TargetExe $ssqExe -Desc '3D Double Color Ball Physics Cage Desktop Pet'
Write-Host "  -> Desktop shortcut created: $ssqLnk"

if (-not $SkipLaunch) {
    $runningSsq = Get-Process -Name 'SsqLottoPet' -ErrorAction SilentlyContinue
    if (-not $runningSsq) {
        Start-Process -FilePath $ssqExe
    }
    Write-Host "  -> SsqLottoPet launched."
}

Write-Host "[2/2] Deploying Project 2: Clack Clack (Official upstream release by @Chingyim)..."
# Baseline pinned to official v0.2.44 metadata from Chingyim/Clack-Clack/latest.json
$ver = '0.2.44'
$assetFile = 'Clack-Clack-0.2.44-Windows-x64-setup.exe'
$expectedSha256 = '375e23b0d2eafa8419914f1c77fb1b22bb997dede13b207eb899ca4633f146d5'

# Attempt to check official latest.json for any newer upstream release from Chingyim/Clack-Clack
$manifestUrls = @(
    'https://raw.githubusercontent.com/Chingyim/Clack-Clack/main/latest.json',
    'https://ghfast.top/https://raw.githubusercontent.com/Chingyim/Clack-Clack/main/latest.json'
)
foreach ($mUrl in $manifestUrls) {
    try {
        $resp = Invoke-WebRequest -Uri $mUrl -UseBasicParsing -TimeoutSec 5
        $json = $resp.Content | ConvertFrom-Json
        if ($json.version -and $json.assets.'windows-x64'.file -and $json.assets.'windows-x64'.sha256) {
            $ver = $json.version
            $assetFile = $json.assets.'windows-x64'.file
            $expectedSha256 = $json.assets.'windows-x64'.sha256.ToLower()
            Write-Host "  -> Resolved official upstream Clack Clack manifest: v$ver"
            break
        }
    } catch {}
}

$clackExe = Find-ClackExecutable
$needInstall = $ForceUpdateClack -or (-not $clackExe)

if (-not $needInstall -and $clackExe) {
    try {
        $instVer = [System.Diagnostics.FileVersionInfo]::GetVersionInfo($clackExe).ProductVersion
        if ($instVer -and ([version]($instVer -replace '[^0-9.]','') -lt [version]($ver -replace '[^0-9.]',''))) {
            $needInstall = $true
        }
    } catch {}
}

if ($needInstall) {
    $dlDir = Join-Path $env:TEMP 'clack-clack-official-setup'
    New-Item -ItemType Directory -Force -Path $dlDir | Out-Null
    $setupPath = Join-Path $dlDir $assetFile

    $validCached = $false
    if (Test-Path $setupPath) {
        $curHash = (Get-FileHash -Path $setupPath -Algorithm SHA256).Hash.ToLower()
        if ($curHash -eq $expectedSha256) { $validCached = $true }
        else { Remove-Item $setupPath -Force -ErrorAction SilentlyContinue }
    }

    if (-not $validCached) {
        $officialUrl = "https://github.com/Chingyim/Clack-Clack/releases/download/v$ver/$assetFile"
        $downloadCandidates = @(
            $officialUrl,
            "https://ghfast.top/$officialUrl",
            "https://gh-proxy.com/$officialUrl"
        )

        $downloaded = $false
        foreach ($u in $downloadCandidates) {
            try {
                Write-Host "  -> Downloading official Clack Clack v$ver installer..."
                Invoke-WebRequest -Uri $u -OutFile $setupPath -UseBasicParsing -TimeoutSec 60
                if (Test-Path $setupPath) {
                    $actualHash = (Get-FileHash -Path $setupPath -Algorithm SHA256).Hash.ToLower()
                    if ($actualHash -eq $expectedSha256) {
                        Write-Host "  -> Official SHA-256 checksum verified: $actualHash"
                        $downloaded = $true
                        break
                    } else {
                        Write-Warning "Checksum mismatch from endpoint ($actualHash != $expectedSha256), trying next..."
                        Remove-Item $setupPath -Force -ErrorAction SilentlyContinue
                    }
                }
            } catch {
                Remove-Item $setupPath -Force -ErrorAction SilentlyContinue
            }
        }

        if (-not $downloaded) {
            throw "Could not download official Clack-Clack installer from GitHub Releases. Please check network connection."
        }
    }

    Write-Host "  -> Running official Clack Clack NSIS installer..."
    Start-Process -FilePath $setupPath -ArgumentList '/S' -Wait
    Start-Sleep -Milliseconds 800
    $clackExe = Find-ClackExecutable

    if (-not $clackExe) {
        # Fallback to interactive setup wizard if WebView2 bootstrapper requires user confirmation
        Start-Process -FilePath $setupPath -Wait
        $clackExe = Find-ClackExecutable
    }
}

if ($clackExe -and (Test-Path $clackExe)) {
    $clackLnk = Join-Path $desktopDir 'Clack Clack.lnk'
    New-DesktopLink -LinkPath $clackLnk -TargetExe $clackExe -Desc 'Clack Clack Keyboard & Mouse Cat Desktop Pet (by @Chingyim)'
    Write-Host "  -> Desktop shortcut created: $clackLnk"

    if (-not $SkipLaunch) {
        $procName = [System.IO.Path]::GetFileNameWithoutExtension($clackExe)
        $runningClack = Get-Process -Name $procName -ErrorAction SilentlyContinue
        if (-not $runningClack) {
            Start-Process -FilePath $clackExe
        }
        Write-Host "  -> Clack Clack launched."
    }
} else {
    Write-Warning "Clack Clack executable was not detected automatically after setup."
}

Write-Host "ALL DONE: Both [SsqLottoPet] and [Clack Clack] are installed with Desktop shortcuts!"
