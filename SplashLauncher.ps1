# ============================================================
# SPLASH LAUNCHER v0.1.0
# A dedicated Roblox launcher by Splash Inc.
# Windows PowerShell 5.1+ / Windows Terminal recommended
# ============================================================

$ErrorActionPreference = "Stop"
$Host.UI.RawUI.WindowTitle = "Splash Launcher"

# ANSI colors: blue + yellow Splash branding
$ESC    = [char]27
$Blue   = "$ESC[38;2;45;130;255m"
$Yellow = "$ESC[38;2;255;210;35m"
$White  = "$ESC[97m"
$Gray   = "$ESC[90m"
$Red    = "$ESC[38;2;255;90;90m"
$Reset  = "$ESC[0m"

$RobloxVersionsPath = Join-Path $env:LOCALAPPDATA "Roblox\Versions"

function Write-Centered {
    param([string]$Text)

    $width = 80
    try { $width = $Host.UI.RawUI.WindowSize.Width } catch {}
    $plain = $Text -replace "$ESC\[[0-9;]*m", ""
    $left = [Math]::Max(0, [int](($width - $plain.Length) / 2))
    Write-Host ((" " * $left) + $Text)
}

function Show-SplashLogo {
    # Splash Inc. custom ASCII wordmark supplied by the user.
    Write-Host "${Yellow}   _____ ____  __    ___   ________  __${Reset}"
    Write-Host "${Blue}  / ___// __ \/ /   /   | / ____/ / / /${Reset}"
    Write-Host "${Blue}  \__ \/ /_/ / /   / /| |/ /   / /_/ /${Reset}"
    Write-Host "${Blue} ___/ / ____/ /___/ ___ / /___/ __  /${Reset}"
    Write-Host "${Yellow}/____/_/   /_____/_/  |_\____/_/ /_/${Reset}"
    Write-Host ""
    Write-Centered "${Yellow}S P L A S H   L A U N C H E R${Reset}"
    Write-Centered "${Blue}POWERED BY SPLASH INC.${Reset}"
}
function Get-RobloxVersion {
    if (-not (Test-Path -LiteralPath $RobloxVersionsPath)) {
        return $null
    }

    return Get-ChildItem -LiteralPath $RobloxVersionsPath -Directory -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 1
}

function Show-LoadingScreen {
    Clear-Host
    Show-SplashLogo
    Write-Host ""
    Write-Centered "${White}Starting up Splash Launcher...${Reset}"
    Write-Host ""

    $steps = @(
        "Initializing Splash Core",
        "Checking Roblox installation",
        "Loading launcher interface",
        "Preparing file browser"
    )

    foreach ($step in $steps) {
        Write-Host "  ${Blue}>>${Reset} $step"
        Start-Sleep -Milliseconds 280
    }

    Write-Host ""
    $barWidth = 30
    for ($i = 0; $i -le $barWidth; $i++) {
        $percent = [int](($i / $barWidth) * 100)
        $filled = "#" * $i
        $empty = "-" * ($barWidth - $i)
        $bar = "${Yellow}[$filled${Gray}$empty${Reset}]"
        Write-Host "`r  $bar ${Blue}$($percent.ToString().PadLeft(3))%${Reset}" -NoNewline
        Start-Sleep -Milliseconds 35
    }

    Write-Host "`n"
    Start-Sleep -Milliseconds 350
}

function Pause-Launcher {
    Write-Host ""
    [void](Read-Host "Press Enter to continue")
}

function Launch-Roblox {
    Clear-Host
    Write-Host "${Yellow}LAUNCH ROBLOX${Reset}"
    Write-Host ""

    $version = Get-RobloxVersion
    if (-not $version) {
        Write-Host "${Red}Roblox installation was not found.${Reset}"
        Write-Host "${Gray}Expected folder: $RobloxVersionsPath${Reset}"
        Pause-Launcher
        return
    }

    try {
        # Uses the Roblox Player protocol registered by the official installer.
        Start-Process "roblox-player:"
        Write-Host "${Blue}Roblox launch request sent.${Reset}"
    }
    catch {
        Write-Host "${Red}Could not start Roblox: $($_.Exception.Message)${Reset}"
    }

    Pause-Launcher
}

function Browse-RobloxFiles {
    $version = Get-RobloxVersion
    if (-not $version) {
        Clear-Host
        Write-Host "${Red}Roblox installation was not found.${Reset}"
        Pause-Launcher
        return
    }

    $root = [IO.Path]::GetFullPath($version.FullName)
    $current = $root

    while ($true) {
        Clear-Host
        Write-Host "${Yellow}ROBLOX FILE EXPLORER${Reset}"
        Write-Host "${Blue}$current${Reset}"
        Write-Host ("-" * 70)

        try {
            $items = @(Get-ChildItem -LiteralPath $current -Force -ErrorAction Stop |
                Sort-Object @{Expression = { -not $_.PSIsContainer }}, Name)
        }
        catch {
            Write-Host "${Red}Unable to read this folder.${Reset}"
            Pause-Launcher
            return
        }

        if ($items.Count -eq 0) {
            Write-Host "${Gray}(This folder is empty.)${Reset}"
        }
        else {
            for ($i = 0; $i -lt $items.Count; $i++) {
                $item = $items[$i]
                $number = ($i + 1).ToString().PadLeft(3)
                if ($item.PSIsContainer) {
                    Write-Host " ${Blue}$number [DIR] ${White}$($item.Name)${Reset}"
                }
                else {
                    $size = if ($item.Length -ge 1MB) {
                        "{0:N1} MB" -f ($item.Length / 1MB)
                    } elseif ($item.Length -ge 1KB) {
                        "{0:N1} KB" -f ($item.Length / 1KB)
                    } else {
                        "$($item.Length) B"
                    }
                    Write-Host " ${Gray}$number [FILE]${Reset} $($item.Name) ${Gray}($size)${Reset}"
                }
            }
        }

        Write-Host ""
        Write-Host "${Yellow}[number]${Reset} Open folder / display file path"
        Write-Host "${Yellow}[B]${Reset} Parent folder    ${Yellow}[Q]${Reset} Back to menu"
        $choice = Read-Host "Select"

        if ($choice -match '^(q|Q)$') { break }

        if ($choice -match '^(b|B)$') {
            if ($current -ne $root) {
                $parent = Split-Path -LiteralPath $current -Parent
                if ($parent -and $parent.StartsWith($root, [StringComparison]::OrdinalIgnoreCase)) {
                    $current = $parent
                }
            }
            continue
        }

        $number = 0
        if ([int]::TryParse($choice, [ref]$number) -and
            $number -ge 1 -and $number -le $items.Count) {
            $selected = $items[$number - 1]

            if ($selected.PSIsContainer) {
                $candidate = [IO.Path]::GetFullPath($selected.FullName)
                if ($candidate.StartsWith($root, [StringComparison]::OrdinalIgnoreCase)) {
                    $current = $candidate
                }
            }
            else {
                Write-Host ""
                Write-Host "${Yellow}FILE PATH${Reset}"
                Write-Host $selected.FullName
                Pause-Launcher
            }
        }
    }
}

function Show-Installation {
    Clear-Host
    Write-Host "${Yellow}ROBLOX INSTALLATION${Reset}"
    Write-Host ""

    $version = Get-RobloxVersion
    if ($version) {
        Write-Host "${Blue}Status:${Reset} Installed"
        Write-Host "${Blue}Version folder:${Reset} $($version.Name)"
        Write-Host "${Blue}Location:${Reset} $($version.FullName)"
        Write-Host "${Blue}Last modified:${Reset} $($version.LastWriteTime)"
    }
    else {
        Write-Host "${Red}Roblox installation not found.${Reset}"
        Write-Host "${Gray}Checked: $RobloxVersionsPath${Reset}"
    }

    Pause-Launcher
}

function Show-About {
    Clear-Host
    Show-SplashLogo
    Write-Host ""
    Write-Centered "${Yellow}VERSION 0.1.0${Reset}"
    Write-Centered "${White}A dedicated Roblox launcher for Windows.${Reset}"
    Write-Centered "${Blue}Developed by Splash Inc.${Reset}"
    Pause-Launcher
}

function Show-MainMenu {
    while ($true) {
        Clear-Host
        Write-Host "${Yellow}============================================================${Reset}"
        Write-Host "                       ${Yellow}SPLASH LAUNCHER${Reset}"
        Write-Host "                       ${Blue}Powered by Splash Inc.${Reset}"
        Write-Host "${Yellow}============================================================${Reset}"
        Write-Host ""
        Write-Host "   ${Yellow}[1]${Reset}  Launch Roblox"
        Write-Host "   ${Yellow}[2]${Reset}  Browse Roblox Files"
        Write-Host "   ${Yellow}[3]${Reset}  View Roblox Installation"
        Write-Host "   ${Yellow}[4]${Reset}  About Splash Launcher"
        Write-Host "   ${Yellow}[5]${Reset}  Exit"
        Write-Host ""
        Write-Host "${Yellow}============================================================${Reset}"

        $choice = Read-Host "   ${Blue}Select an option${Reset}"

        switch ($choice) {
            "1" { Launch-Roblox }
            "2" { Browse-RobloxFiles }
            "3" { Show-Installation }
            "4" { Show-About }
            "5" {
                Clear-Host
                Write-Host "${Blue}Thanks for using Splash Launcher.${Reset}"
                Write-Host "${Yellow}Splash Inc. - End of session.${Reset}"
                return
            }
            default {
                Write-Host "${Red}Invalid option. Choose 1-5.${Reset}"
                Start-Sleep -Milliseconds 900
            }
        }
    }
}

try {
    Show-LoadingScreen
    Show-MainMenu
}
catch {
    Write-Host ""
    Write-Host "${Red}Splash Launcher encountered an error:${Reset}"
    Write-Host $_.Exception.Message
    Pause-Launcher
}
