@echo off
setlocal EnableExtensions
title Drug Dealer Mod - uninstall

rem  Double-click this. It takes the mod's 13 scripts, its five modules (scripts\lib), its
rem  pictures and sounds and its helper plugin out of the game's folder.
rem  Your progress (stash, kitchens, earnings) is left where it is.
rem  Works with CNF (larp) and VODKA: it looks for the game itself. Not found? It asks for the
rem  folder: drag the VODKA folder (the one with vodka.exe) or the CNF folder into its window,
rem  or onto this file.
rem  Also: Uninstall.bat "<that folder>" [/q]   (/q asks nothing)
rem  The work is done by the plain PowerShell text at the end of this file.

set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if not exist "%PS%" set "PS=powershell.exe"
set "PSModulePath="
set "VH_SELF=%~f0"
set "VH_A1=%~1"
set "VH_A2=%~2"
"%PS%" -NoProfile -ExecutionPolicy Bypass -Command "& ([scriptblock]::Create(([IO.File]::ReadAllText($env:VH_SELF) -split '(?m)^#UNINSTALL-PART\r?$', 2)[1]))"
set "RESULT=%ERRORLEVEL%"
if %RESULT% GEQ 0 if %RESULT% LEQ 5 goto done
echo.
echo  Nothing was removed: Windows PowerShell, which does the work, did not start.
echo  To remove the mod by hand, close the game and delete these from the game's folder
echo  (VODKA: the folder with vodka.exe; CNF: its bin folder):
echo    - in scripts: every file whose name starts with drug_, and the folder drug_sounds
echo    - in scripts\lib: every file whose name starts with drug_
echo    - in plugins: drug-inv.asi
echo    - in mods\stream\addon: vh_brick_01a and vh_crack_bag_01a (.zdr and .ztyp), if they are there
echo  Leave the folder scripts\.data alone: your progress is in it.
set "RESULT=2"

:done
echo.
if /I "%~1"=="/q" goto quiet
if /I "%~2"=="/q" goto quiet
pause
:quiet
exit /b %RESULT%

#UNINSTALL-PART
# Drug Dealer Mod - uninstaller. Plain PowerShell text, run by the lines above it; written
# for Windows PowerShell 5.1.
# Exit code: 0 removed (or the mod was not there), 1 stopped by you, 2 the game's folder was
# not found, 3 the game is running, 5 some files could not be removed (it names them).

$ErrorActionPreference = 'Stop'
$Quiet = $false
$Target = ''
foreach ($a in @($env:VH_A1, $env:VH_A2)) {
    if (-not $a) { continue }
    if ("$a" -ieq '/q') { $Quiet = $true } elseif ($Target -eq '') { $Target = "$a".Trim().Trim('"') }
}
$Names = @('drug_cook', 'drug_dealer', 'drug_dropoff', 'drug_grow', 'drug_menu', 'drug_orders', 'drug_phone',
           'drug_plug', 'drug_plugs', 'drug_streets', 'drug_tile', 'drug_trap', 'drug_ui', 'drug_badge', 'drug_calls')
$Pictures = @('drug_badge_contact.png', 'drug_call_badge.png', 'drug_call_card.png', 'drug_call_phone.png', 'drug_call_plug.png',     # the fork's
              'drug_plug_contact.png', 'drug_tile.png', 'drug_tile_round.png', 'drug_wallpaper.png', 'drug_wallpaper_blurred.png',
              'drug_icon_cook.png', 'drug_icon_lab.png', 'drug_icon_leader.png', 'drug_icon_order.png', 'drug_icon_package.png',
              'drug_icon_plug.png', 'drug_icon_port.png', 'drug_icon_rival.png', 'drug_icon_rumour.png', 'drug_icon_trap.png',
              'drug_lab.png',                                               # a picture of older versions
              'drug_ring.wav')
$SoundFiles = @('call.wav', 'text.wav', 'plug_owe_hit.wav', 'plug_owe_last.wav', 'plug_owe_up.wav', 'plug_raid_corner.wav', 'plug_raid_lab.wav', 'plug_raid_watch.wav', 'plug_rep2.wav', 'plug_rep3.wav', 'plug_rep4.wav')
$Addon = @('vh_brick_01a.zdr', 'vh_brick_01a.ztyp', 'vh_crack_bag_01a.zdr', 'vh_crack_bag_01a.ztyp')     # mods\stream\addon: only these four
$Modules = @('drug_turf', 'drug_spot', 'drug_doors', 'drug_pack', 'drug_map',
             'drug_select', 'drug_wheel', 'drug_ring', 'drug_border', 'drug_arrest', 'drug_burner', 'drug_corners',
             'drug_crew', 'drug_drought', 'drug_loyalty', 'drug_poach', 'drug_raids', 'drug_reach', 'drug_risk',
             'drug_slow', 'drug_snitch', 'drug_tick', 'drug_carside', 'drug_badge_help', 'drug_inbox', 'drug_plugcall', 'drug_say', 'drug_shake', 'drug_street', 'drug_unseen', 'drug_voice', 'drug_area', 'drug_callbox', 'drug_driveup', 'drug_hail', 'drug_stickup', 'drug_locals', 'drug_rivals', 'drug_setup', 'drug_voices', 'drug_voice_text', 'drug_regulars')     # scripts\lib (1.7.1: 23 modules)

function Say([string]$text) { Write-Host " $text" }

# The game's mod folder (the one with scripts and plugins: CNF's bin beside larp.exe, or
# VODKA's own folder beside vodka.exe) from what was given: that folder, the folder above
# it, its scripts or plugins folder, or a file in it such as vodka.exe.
function Find-Bin([string]$p) {
    try {
        if ($p -eq '') { return $null }
        $p = $p.TrimEnd('\')
        if (Test-Path -LiteralPath $p -PathType Leaf) { $p = Split-Path -Parent $p }
        $tries = @($p, (Join-Path $p 'bin'))
        if (@('scripts', 'plugins', 'mods') -contains (Split-Path -Leaf $p)) { $tries += (Split-Path -Parent $p) }
        foreach ($c in $tries) {
            if ((Test-Path -LiteralPath (Join-Path $c 'scripts') -PathType Container) -and
                (Test-Path -LiteralPath (Join-Path $c 'plugins') -PathType Container)) { return $c }
        }
        foreach ($c in $tries) {
            if ((Test-Path -LiteralPath (Join-Path $c 'larp.exe')) -or (Test-Path -LiteralPath (Join-Path $c 'vodka.exe')) -or
                (Test-Path -LiteralPath (Join-Path $c 'vise_core.dll'))) { return $c }
        }
    } catch {
    }
    return $null
}

# The mod's files that are in a mod folder now.
function Mod-Files([string]$bin) {
    $all = @((Join-Path $bin 'plugins\drug-inv.asi'))
    foreach ($n in $Names) { $all += (Join-Path $bin "scripts\$n.luau") }
    foreach ($n in $Modules) { $all += (Join-Path $bin "scripts\lib\$n.luau") }
    foreach ($n in $Pictures) { $all += (Join-Path $bin "scripts\$n") }
    foreach ($n in $SoundFiles) { $all += (Join-Path $bin "scripts\drug_sounds\$n") }
    foreach ($n in $Addon) { $all += (Join-Path $bin "mods\stream\addon\$n") }
    return @($all | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf })
}

function Game-Runs([string]$bin) {
    $inside = $bin.TrimEnd('\') + '\'
    foreach ($p in (Get-Process)) {
        $path = $null
        try { $path = $p.Path } catch { $path = $null }
        if ($path -and $path.StartsWith($inside, [System.StringComparison]::OrdinalIgnoreCase)) { return $true }
    }
    # A program's path cannot always be read. A running program's file, and a plugin the game
    # has loaded, cannot be opened for writing: that tells it for this folder and no other.
    $held = @(Get-ChildItem -LiteralPath $bin -Filter '*.exe' -File -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName })
    $held += (Join-Path $bin 'plugins\drug-inv.asi')
    foreach ($f in $held) {
        if (-not (Test-Path -LiteralPath $f)) { continue }
        try {
            $h = [System.IO.File]::Open($f, [System.IO.FileMode]::Open, [System.IO.FileAccess]::ReadWrite, [System.IO.FileShare]::None)
            $h.Close()
        } catch [System.IO.IOException] {
            return $true
        } catch {
        }
    }
    return $false
}

Write-Host ''
Say 'Drug Dealer Mod - uninstall'
Say '---------------------------'

# 1. Where the mod is.
$bin = Find-Bin $Target
$seen = New-Object System.Collections.ArrayList     # the game's folders found by looking
if (-not $bin -and $Target -eq '') {
    Say 'Looking for the game ...'
    # CNF in its usual place, VODKA from the Americas launcher, and either one unpacked in a
    # few likely places.
    $cnf = Find-Bin (Join-Path $env:LOCALAPPDATA 'CNF-Larp-Community')
    if ($cnf) { [void]$seen.Add($cnf.TrimEnd('\')) }
    $al = Join-Path $env:LOCALAPPDATA 'AmericasLauncher\sources\vodka\target\release'
    if ((Test-Path -LiteralPath (Join-Path $al 'vodka.exe')) -and -not ($seen -contains $al)) { [void]$seen.Add($al) }
    $roots = @($env:LOCALAPPDATA, (Join-Path $env:USERPROFILE 'Desktop'), (Join-Path $env:USERPROFILE 'Downloads'),
               (Join-Path $env:USERPROFILE 'Documents'), $env:USERPROFILE, 'C:\Games', 'D:\Games', 'E:\Games', 'C:\', 'D:\', 'E:\')
    foreach ($r in $roots) {
        if (-not $r -or -not (Test-Path -LiteralPath $r -PathType Container)) { continue }
        Get-ChildItem -LiteralPath $r -Filter '*.exe' -File -Recurse -Depth 2 -ErrorAction SilentlyContinue | ForEach-Object {
            if (@('vodka.exe', 'larp.exe') -contains $_.Name) {
                $d = $_.DirectoryName.TrimEnd('\')
                if (-not ($seen -contains $d)) { [void]$seen.Add($d) }
            }
        }
    }
    $with = @($seen | Where-Object { @(Mod-Files $_).Count -gt 0 })
    if ($with.Count -eq 1 -or ($with.Count -gt 1 -and $Quiet)) {
        $bin = $with[0]
    } elseif ($with.Count -gt 1) {
        Write-Host ''
        Say 'The mod is in more than one place:'
        for ($i = 0; $i -lt $with.Count; $i++) { Say "  $($i + 1). $($with[$i])" }
        $pick = Read-Host ' Type the number of the one to remove it from and press Enter'
        $k = 0
        if ([int]::TryParse("$pick".Trim(), [ref]$k) -and $k -ge 1 -and $k -le $with.Count) { $bin = $with[$k - 1] }
    } elseif ($seen.Count -gt 0) {
        Write-Host ''
        Say 'The game was found, but the mod is not in it:'
        foreach ($s in $seen) { Say "  $s" }
        if ($Quiet) { Say 'Nothing was removed.'; exit 0 }
    }
}
while (-not $bin) {
    Write-Host ''
    if ($Target -ne '') { Say "Not a CNF (larp) or VODKA folder: $Target" }
    elseif ($seen.Count -eq 0) { Say 'Neither CNF (larp) nor VODKA was found in the usual places.' }
    Say 'Which folder is the mod in? For VODKA it is the folder with vodka.exe; for CNF, the'
    Say 'folder that holds "bin" (and in it larp.exe).'
    if ($Quiet) { exit 2 }
    $Target = "$(Read-Host ' Drag that folder into this window (or paste its path) and press Enter; just Enter stops')".Trim().Trim('"')
    if ($Target -eq '') { Say 'Nothing was removed.'; exit 1 }
    $bin = Find-Bin $Target
}
$bin = (Resolve-Path -LiteralPath $bin).Path.TrimEnd('\')
$files = @(Mod-Files $bin)
Write-Host ''
if ($files.Count -eq 0) {
    Say "The mod is not in: $bin"
    Say 'Nothing was removed. If the game is in another folder as well, drag that folder onto'
    Say 'Uninstall.bat.'
    exit 0
}
Say "Removing the mod from: $bin"
Say "($($files.Count) files: the scripts, modules, pictures, sounds and the helper plugin)"

# 2. The game must be closed: it holds on to the plugin while it runs.
$asked = 0
while (Game-Runs $bin) {
    Write-Host ''
    Say 'The game is running. Close it first: it holds on to the plugin while it runs.'
    $asked++
    if ($Quiet -or $asked -gt 30) { Say 'Nothing was removed.'; exit 3 }
    $go = Read-Host ' Press Enter when it is closed (S and Enter stops)'
    if ("$go".Trim() -ieq 'S') { Say 'Nothing was removed.'; exit 1 }
}

# 3. Ask, then remove.
if (-not $Quiet) {
    $go = Read-Host ' Type Y and press Enter to remove it (anything else stops)'
    if ("$go".Trim() -ine 'Y') { Say 'Nothing was removed.'; exit 1 }
}
$stuck = @()
foreach ($f in $files) {
    try {
        Remove-Item -LiteralPath $f -Force
    } catch {
        $stuck += $f
    }
}
$sounds = Join-Path $bin 'scripts\drug_sounds'
if ((Test-Path -LiteralPath $sounds -PathType Container) -and @(Get-ChildItem -LiteralPath $sounds -Force).Count -eq 0) {
    try { Remove-Item -LiteralPath $sounds -Force } catch { }
}
$data = Join-Path $bin 'scripts\.data'
$kept = (Test-Path -LiteralPath $data -PathType Container) -and @(Get-ChildItem -LiteralPath $data -Filter 'drug_*.json' -File -ErrorAction SilentlyContinue).Count -gt 0
if ($stuck.Count -gt 0) {
    Say "Removed $($files.Count - $stuck.Count) of $($files.Count) files. These could not be removed:"
    foreach ($f in $stuck) { Say "  $f" }
    Say 'Something holds on to them: the game still running, or a virus scanner. Close the game'
    Say 'and run Uninstall.bat again.'
    exit 5
}
Say 'Removed.'
if ($kept) {
    Say "Your progress is still in $data (the drug_*.json files):"
    Say 'install the mod again and it carries on; delete those files to start over.'
} else {
    Say 'Your progress is left where it is: install the mod again and it carries on.'
}
exit 0
