# Drug Dealer Mod - installer. Started by Install.bat; written for Windows PowerShell 5.1.
#   install.ps1 ["<the CNF folder, its bin folder, or the VODKA folder>"] [/q]      /q asks nothing
# It works with CNF (larp, VISE in CNF's bin folder beside larp.exe) and with VODKA (VISE in
# the folder beside vodka.exe, mods in its mods folder).
# It copies the mod's files and then puts right what would stop the mod from showing:
# the overlay switched off, VISE's script limits set too low, VISE not being started.
# VICEHUSTLING 1.7.1 needs VISE 0.5.0 or newer (the phone tile, and scripts over 64 KB).
# Exit code: 0 installed and nothing left to do, 1 stopped by you, 2 VISE or its folder not
# found, 3 the game is running, 4 this folder is not complete (it names the files that are
# missing and says why; also: this is the source-code download), 5 copying failed,
# 6 installed but something is left for you to do (it says what), 7 VISE is older than 0.5.0.

$ErrorActionPreference = 'Stop'
$Quiet = $false
$Target = ''
foreach ($a in $args) {
    if ("$a" -ieq '/q') { $Quiet = $true } elseif ($Target -eq '') { $Target = "$a".Trim().Trim('"') }
}
$Package = Split-Path -Parent $PSScriptRoot
$Names = @('drug_cook', 'drug_dealer', 'drug_dropoff', 'drug_grow', 'drug_menu', 'drug_orders', 'drug_phone',
           'drug_plug', 'drug_plugs', 'drug_streets', 'drug_tile', 'drug_trap', 'drug_ui', 'drug_badge', 'drug_calls')
$Pictures = @('drug_badge_contact.png', 'drug_call_badge.png', 'drug_call_card.png', 'drug_call_phone.png', 'drug_call_plug.png',     # the fork's
              'drug_plug_contact.png', 'drug_tile.png', 'drug_tile_round.png', 'drug_wallpaper.png', 'drug_wallpaper_blurred.png',
              'drug_icon_cook.png', 'drug_icon_lab.png', 'drug_icon_leader.png', 'drug_icon_order.png', 'drug_icon_package.png',
              'drug_icon_plug.png', 'drug_icon_port.png', 'drug_icon_rival.png', 'drug_icon_rumour.png', 'drug_icon_trap.png',     # 1.5.0: the map markers' own icons
              'drug_ring.wav')                                              # 1.5.0: the ring when a customer texts (beside the scripts)
$SoundFiles = @('call.wav', 'text.wav', 'plug_owe_hit.wav', 'plug_owe_last.wav', 'plug_owe_up.wav', 'plug_raid_corner.wav', 'plug_raid_lab.wav', 'plug_raid_watch.wav', 'plug_rep2.wav', 'plug_rep3.wav', 'plug_rep4.wav')
$Modules = @('drug_turf', 'drug_spot', 'drug_doors', 'drug_pack', 'drug_map',
             'drug_select', 'drug_wheel', 'drug_ring', 'drug_border', 'drug_arrest', 'drug_burner', 'drug_corners',
             'drug_crew', 'drug_drought', 'drug_loyalty', 'drug_poach', 'drug_raids', 'drug_reach', 'drug_risk',
             'drug_slow', 'drug_snitch', 'drug_tick', 'drug_carside', 'drug_badge_help', 'drug_inbox', 'drug_plugcall', 'drug_say', 'drug_shake', 'drug_street', 'drug_unseen', 'drug_voice', 'drug_area', 'drug_callbox', 'drug_driveup', 'drug_hail', 'drug_stickup', 'drug_locals', 'drug_rivals', 'drug_setup', 'drug_voices', 'drug_voice_text', 'drug_regulars')     # scripts\lib (1.7.1: 23 modules)
$Title = 'VICEHUSTLING 1.7.1 needs VISE 0.5.0 or newer'     # the version number is read from this line
$Version = ($Title -split ' ')[1]
$Left = New-Object System.Collections.ArrayList     # what is left for the user to do

function Say([string]$text) { Write-Host " $text" }
function Done([int]$code) {
    Write-Host ''
    exit $code
}

# VISE's folder (the one with scripts and plugins: CNF's bin beside larp.exe, or VODKA's own
# folder beside vodka.exe) from what was given: that folder itself or the folder above it.
function Find-Bin([string]$p) {
    if ($p -eq '') { return $null }
    $p = $p.TrimEnd('\')
    foreach ($c in @($p, (Join-Path $p 'bin'))) {
        if ((Test-Path -LiteralPath (Join-Path $c 'scripts') -PathType Container) -and
            (Test-Path -LiteralPath (Join-Path $c 'plugins') -PathType Container)) { return $c }
    }
    foreach ($c in @($p, (Join-Path $p 'bin'))) {
        if ((Test-Path -LiteralPath (Join-Path $c 'larp.exe')) -or (Test-Path -LiteralPath (Join-Path $c 'vodka.exe')) -or
            (Test-Path -LiteralPath (Join-Path $c 'vise_core.dll'))) { return $c }
    }
    return $null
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

function Has-Bytes([string]$file, [string]$word) {
    $bytes = [System.IO.File]::ReadAllBytes($file)
    $text = [System.Text.Encoding]::GetEncoding(28591).GetString($bytes)
    $wide = [System.Text.Encoding]::GetEncoding(28591).GetString([System.Text.Encoding]::Unicode.GetBytes($word))
    return ($text.Contains($word) -or $text.Contains($wide))
}

Write-Host ''
Say 'Drug Dealer Mod - install'
Say '-------------------------'

# 0. This folder itself: every file of the mod has to be here, in the bin folder beside
#    Install.bat. Installer 11: what is missing is named, and the likely reason said.
$srcScripts = Join-Path $Package 'bin\scripts'
$srcPlugin = Join-Path $Package 'bin\plugins\drug-inv.asi'
$srcTurf = Join-Path $srcScripts 'lib\drug_turf.luau'     # the turf, a module of drug_dropoff (not a script of its own)
$srcSpot = Join-Path $srcScripts 'lib\drug_spot.luau'     # 1.0.22: where customers meet you, a module of drug_orders
$srcDoors = Join-Path $srcScripts 'lib\drug_doors.luau'   # 1.2.0: the game's door models, a module of drug_trap
$srcPack = Join-Path $srcScripts 'lib\drug_pack.luau'     # 1.4.0: the hand-over (packages, cash, clips), a module of drug_dropoff and drug_orders
$srcMap = Join-Path $srcScripts 'lib\drug_map.luau'       # 1.5.0: the map's filter row and the story-mission check, a module of most scripts
$Need = New-Object System.Collections.ArrayList     # every file of the mod, from this folder
[void]$Need.Add('bin\plugins\drug-inv.asi')
foreach ($n in $Names) { [void]$Need.Add("bin\scripts\$n.luau") }
foreach ($n in $Modules) { [void]$Need.Add("bin\scripts\lib\$n.luau") }
foreach ($n in $Pictures) { [void]$Need.Add("bin\scripts\$n") }
foreach ($n in $SoundFiles) { [void]$Need.Add("bin\scripts\drug_sounds\$n") }
$Missing = @($Need | Where-Object { -not (Test-Path -LiteralPath (Join-Path $Package $_) -PathType Leaf) })
if ($Missing.Count -gt 0) {
    $up = Split-Path -Parent $Package
    if ($Missing.Count -eq $Need.Count -and $up -and (Test-Path -LiteralPath (Join-Path $up 'plugin\drug_inv.c')) -and
        (Test-Path -LiteralPath (Join-Path $up 'scripts\drug_dealer.luau'))) {
        Say 'This is the source-code download. It cannot be installed as it is: it holds the'
        Say 'source of the helper plugin, not the plugin itself.'
        Say "Download VICEHUSTLING-$Version.zip from the same page (the one without -source in its"
        Say 'name), unpack it, and run the Install.bat in that folder.'
        Done 4
    }
    if ($Missing.Count -eq $Need.Count) {
        Say 'This folder is not complete: the mod''s files are not in it.'
        Say 'Install.bat looks for them in the bin folder beside it, here:'
        Say "  $(Join-Path $Package 'bin')"
        Say 'Install.bat only works where the zip was unpacked, with the folders bin and tools'
        Say 'beside it. Unpack the whole zip again (right-click it, Extract All) and run the'
        Say 'Install.bat in the folder that makes. Do not move Install.bat out of that folder.'
        Done 4
    }
    Say "This folder is not complete: $($Missing.Count) of the mod's $($Need.Count) files are missing from"
    Say "  $Package"
    $shown = 0
    foreach ($m in $Missing) {
        if ($shown -lt 12) { Say "  - $m" }
        $shown++
    }
    if ($shown -gt 12) { Say "  ... and $($shown - 12) more." }
    Write-Host ''
    if ($Missing.Count -eq 1 -and $Missing[0] -eq 'bin\plugins\drug-inv.asi') {
        Say 'drug-inv.asi is the mod''s helper plugin, and it is the only file that is missing.'
        Say 'A virus scanner has most likely taken it away as the zip was unpacked: they often do'
        Say 'that with plugins for games. Look in the scanner''s history (Windows Security: Virus &'
        Say 'threat protection, Protection history), let drug-inv.asi through, then unpack the zip'
        Say 'again and run Install.bat.'
    } else {
        Say 'The zip was not unpacked whole, or files were moved or removed afterwards.'
        Say 'Unpack the whole zip again into a new folder (right-click it, Extract All) and run'
        Say 'the Install.bat in that folder.'
        if ($Missing -contains 'bin\plugins\drug-inv.asi') {
            Say 'Should drug-inv.asi be missing again after that, a virus scanner is taking it away:'
            Say 'let it through in the scanner''s history, then unpack the zip once more.'
        }
    }
    Done 4
}

# 1. Where the game's mod folder is.
$bin = Find-Bin $Target
if (-not $bin -and $Target -eq '') {
    # CNF in its usual place, and VODKA (unpacked anywhere: a few likely places are looked in).
    $found = New-Object System.Collections.ArrayList
    $cnf = Find-Bin (Join-Path $env:LOCALAPPDATA 'CNF-Larp-Community')
    if ($cnf) { [void]$found.Add($cnf) }
    # Installer 7: VODKA from the Americas launcher sits deeper than the search below goes.
    $al = Join-Path $env:LOCALAPPDATA 'AmericasLauncher\sources\vodka\target\release'
    if ((Test-Path -LiteralPath (Join-Path $al 'vodka.exe')) -and (Test-Path -LiteralPath (Join-Path $al 'vise_core.dll'))) { [void]$found.Add($al.TrimEnd('\')) }
    $roots = @($env:LOCALAPPDATA, (Join-Path $env:USERPROFILE 'Desktop'), (Join-Path $env:USERPROFILE 'Downloads'),
               (Join-Path $env:USERPROFILE 'Documents'), $env:USERPROFILE, 'C:\Games', 'D:\Games', 'E:\Games', 'C:\', 'D:\', 'E:\')
    foreach ($r in $roots) {
        if (-not $r -or -not (Test-Path -LiteralPath $r -PathType Container)) { continue }
        Get-ChildItem -LiteralPath $r -Filter 'vodka.exe' -File -Recurse -Depth 2 -ErrorAction SilentlyContinue | ForEach-Object {
            $d = $_.DirectoryName.TrimEnd('\')
            if ((Test-Path -LiteralPath (Join-Path $d 'vise_core.dll')) -and -not ($found -contains $d)) { [void]$found.Add($d) }
        }
    }
    if ($found.Count -eq 1 -or ($found.Count -gt 1 -and $Quiet)) {
        $bin = $found[0]
    } elseif ($found.Count -gt 1) {
        Write-Host ''
        Say 'The game was found in more than one place:'
        for ($i = 0; $i -lt $found.Count; $i++) { Say "  $($i + 1). $($found[$i])" }
        $pick = Read-Host ' Type the number of the one to install into and press Enter'
        $k = 0
        if ([int]::TryParse($pick, [ref]$k) -and $k -ge 1 -and $k -le $found.Count) { $bin = $found[$k - 1] }
    }
}
while (-not $bin) {
    Write-Host ''
    if ($Target -ne '') { Say "Not a CNF (larp) or VODKA folder with VISE in it: $Target" } else { Say 'Neither CNF (larp) nor VODKA with VISE in it was found.' }
    Say 'For CNF it is the folder that holds "bin" (and in it larp.exe); for VODKA, the folder with vodka.exe.'
    if ($Quiet) { Done 2 }
    $Target = "$(Read-Host ' Drag that folder into this window (or paste its path) and press Enter; just Enter stops')".Trim().Trim('"')
    if ($Target -eq '') { Say 'Nothing was installed.'; Done 1 }
    $bin = Find-Bin $Target
}
$bin = (Resolve-Path -LiteralPath $bin).Path.TrimEnd('\')
$root = Split-Path -Parent $bin
Say "Installing into: $bin"

# 2. VISE, the script runtime the mod runs on.
function Vise-There { return ((Test-Path -LiteralPath (Join-Path $bin 'vise_core.dll')) -and (Test-Path -LiteralPath (Join-Path $bin 'plugins\vise-luau.asi'))) }
# Its version, from vise-bundle.json ("version": "0.5.0"); $null when it cannot be read.
function Vise-Version {
    $f = Join-Path $bin 'vise-bundle.json'
    if (-not (Test-Path -LiteralPath $f)) { return $null }
    $m = [regex]::Match([System.IO.File]::ReadAllText($f), '"version"\s*:\s*"(\d+)\.(\d+)\.(\d+)')
    if (-not $m.Success) { return $null }
    return New-Object Version ([int]$m.Groups[1].Value), ([int]$m.Groups[2].Value), ([int]$m.Groups[3].Value)
}
if (-not (Vise-There)) {
    Write-Host ''
    Say 'VISE (the script extender this mod runs on) is not installed in that folder.'
    $own = Join-Path $bin 'Install-VISE.cmd'
    if ((Test-Path -LiteralPath $own) -and -not $Quiet) {
        Say 'CNF brings its installer along: Install-VISE.cmd in that bin folder.'
        $go = Read-Host ' Type Y and press Enter to run it now (anything else stops)'
        if ($go -ieq 'Y') {
            Start-Process -FilePath $env:ComSpec -ArgumentList '/c', "`"$own`"" -WorkingDirectory $bin -Wait
        }
    }
    if (-not (Vise-There)) {
        Say 'Install VISE 0.5.0 first (its Install-VISE.cmd, pointed at this folder), then run Install.bat again.'
        Done 2
    }
}
$vv = Vise-Version
if ($vv -and $vv -lt (New-Object Version 0, 5, 0)) {
    Write-Host ''
    Say "This VISE is version $vv. ${Title}: with an older one most"
    Say 'of the mod does not load. Install VISE 0.5.0 (its Install-VISE.cmd, pointed at this folder),'
    Say 'then run Install.bat again. Nothing was installed.'
    Done 7
}
if (-not $vv) { [void]$Left.Add('VISE''s version could not be read (vise-bundle.json). The mod needs VISE 0.5.0 or newer.') }
if ($vv -and $vv -lt (New-Object Version 0, 9, 1)) {     # 1.7.0: runs, without the parts that need 0.9.1
    Say "This VISE is version $vv. The mod runs on it; with VISE 0.9.1 or newer you also get Select on the"
    Say 'phone for the app''s rows, a ringtone for texts, and the officers and police car at the toll plazas.'
    Write-Host ''
}

# 3. The game must be closed: it holds on to the plugin while it runs.
$asked = 0
while (Game-Runs $bin) {
    Write-Host ''
    Say 'The game is running. Close it first: it holds on to the plugin while it runs.'
    $asked++
    if ($Quiet -or $asked -gt 30) { Done 3 }
    $go = Read-Host ' Press Enter when it is closed (S and Enter stops)'
    if ($go -ieq 'S') { Say 'Nothing was installed.'; Done 1 }
}

# 4. Keep what is there now, then copy.
$scripts = Join-Path $bin 'scripts'
$plugins = Join-Path $bin 'plugins'
New-Item -ItemType Directory -Force -Path $scripts, $plugins | Out-Null
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$old = @()
foreach ($f in @(Get-ChildItem -LiteralPath $scripts -Filter 'drug_*.luau' -File)) { $old += $f.FullName }
$oldPlugin = Join-Path $plugins 'drug-inv.asi'
foreach ($n in $Modules) {     # 1.7.0: every module of scripts\lib
    $f = Join-Path $scripts "lib\$n.luau"
    if (Test-Path -LiteralPath $f) { $old += $f }
}
if ($old.Count -gt 0 -or (Test-Path -LiteralPath $oldPlugin)) {
    try {
        $keep = Join-Path $Package "backup\$stamp"
        New-Item -ItemType Directory -Force -Path (Join-Path $keep 'scripts'), (Join-Path $keep 'plugins') | Out-Null
        foreach ($f in $old) { Copy-Item -LiteralPath $f -Destination (Join-Path $keep 'scripts') -Force }
        if (Test-Path -LiteralPath $oldPlugin) { Copy-Item -LiteralPath $oldPlugin -Destination (Join-Path $keep 'plugins') -Force }
        Say "The version that was installed is kept in: backup\$stamp"
    } catch {
        Say 'Could not keep a copy of the version that was installed (this folder cannot be written to).'
    }
}
try {
    foreach ($n in $Names) { Copy-Item -LiteralPath (Join-Path $srcScripts "$n.luau") -Destination $scripts -Force }
    New-Item -ItemType Directory -Force -Path (Join-Path $scripts 'lib') | Out-Null
    foreach ($n in $Modules) { Copy-Item -LiteralPath (Join-Path $srcScripts "lib\$n.luau") -Destination (Join-Path $scripts 'lib') -Force }
    Copy-Item -LiteralPath $srcPlugin -Destination $plugins -Force
    # The phone tile's icon, the Plug's contact picture, the wallpaper; the text tone and the ring.
    foreach ($n in $Pictures) { Copy-Item -LiteralPath (Join-Path $srcScripts $n) -Destination $scripts -Force }
    $sounds = Join-Path $scripts 'drug_sounds'
    New-Item -ItemType Directory -Force -Path $sounds | Out-Null
    foreach ($n in $SoundFiles) { Copy-Item -LiteralPath (Join-Path $srcScripts "drug_sounds\$n") -Destination $sounds -Force }
} catch {
    Write-Host ''
    Say "Copying failed: $($_.Exception.Message)"
    Say 'Is the game still running, or is the folder write-protected?'
    Done 5
}
foreach ($n in $Names) {
    if ((Get-FileHash -LiteralPath (Join-Path $srcScripts "$n.luau")).Hash -ne (Get-FileHash -LiteralPath (Join-Path $scripts "$n.luau")).Hash) { Say "Copying failed: $n.luau is not the same after the copy."; Done 5 }
}
foreach ($n in $Modules) {
    if ((Get-FileHash -LiteralPath (Join-Path $srcScripts "lib\$n.luau")).Hash -ne (Get-FileHash -LiteralPath (Join-Path $scripts "lib\$n.luau")).Hash) { Say "Copying failed: lib\$n.luau is not the same after the copy."; Done 5 }
}
if ((Get-FileHash -LiteralPath $srcPlugin).Hash -ne (Get-FileHash -LiteralPath $oldPlugin).Hash) { Say 'Copying failed: the plugin is not the same after the copy.'; Done 5 }
Say "Copied: $($Names.Count) scripts, $($Modules.Count) modules in scripts\lib, the pictures and sounds, and the helper plugin."
# 5. VISE's limits (vise.ini): how many script files it loads (max_scripts, 32 unless set) and
#    how big one may be (max_source_bytes). drug_dealer.luau is over 64 KB. A limit set too low is raised.
$ini = Join-Path $bin 'vise.ini'
$text = ''
if (Test-Path -LiteralPath $ini) { $text = [System.IO.File]::ReadAllText($ini) }
$iniBefore = $text
$count = @(Get-ChildItem -LiteralPath $scripts -Filter '*.luau' -File).Count
$biggest = 0
foreach ($n in $Names) { $l = (Get-Item -LiteralPath (Join-Path $scripts "$n.luau")).Length; if ($l -gt $biggest) { $biggest = $l } }
$m = [regex]::Match($text, '(?im)^[ \t]*max_scripts[ \t]*=[ \t]*(\d+)')
if ($m.Success -and [int]$m.Groups[1].Value -lt $count) {
    $to = [Math]::Min(64, [Math]::Max(32, $count))
    $text = [regex]::Replace($text, '(?im)^([ \t]*max_scripts[ \t]*=[ \t]*)\d+', ('${1}' + $to))
    Say "Raised max_scripts in vise.ini from $($m.Groups[1].Value) to $to (there are $count script files)."
}
if ($count -gt 64) { [void]$Left.Add("There are $count script files in $scripts; VISE loads 64 at most. Move the ones you do not use out of it.") }
elseif (-not $m.Success -and $count -gt 32) { [void]$Left.Add("There are $count script files in $scripts; VISE loads 32 unless vise.ini says more (max_scripts = 64 under [vise]).") }
foreach ($m in [regex]::Matches($text, '(?im)^[ \t]*max_source_bytes[ \t]*=[ \t]*(\d+)')) {
    if ([int]$m.Groups[1].Value -lt $biggest) {
        $text = [regex]::Replace($text, '(?im)^([ \t]*max_source_bytes[ \t]*=[ \t]*)' + $m.Groups[1].Value + '\b', '${1}262144')
        Say "Raised max_source_bytes in vise.ini from $($m.Groups[1].Value) to 262144 (the biggest script is $biggest bytes)."
    }
}

# 6. The overlay: without it the mod works but shows nothing.
if ($text -notmatch '(?im)^[ \t]*enable_overlay[ \t]*=[ \t]*(true|1|on|yes)[ \t]*\r?$') {
    $nl = "`r`n"
    if ($text -ne '' -and $text -notmatch "`r`n") { $nl = "`n" }
    if ($text -match '(?im)^[ \t;#]*enable_overlay[ \t]*=.*$') {
        $text = [regex]::Replace($text, '(?im)^[ \t;#]*enable_overlay[ \t]*=[^\r\n]*', 'enable_overlay = true', 1)
    } elseif ($text -match '(?im)^[ \t]*\[vise\][ \t]*\r?$') {
        $text = [regex]::Replace($text, '(?im)^([ \t]*\[vise\][ \t]*)(\r?\n|$)', ('$1' + $nl + 'enable_overlay = true' + $nl), 1)
    } else {
        $text = '[vise]' + $nl + 'enable_overlay = true' + $nl + $text
    }
    Say 'Switched the overlay on in vise.ini (enable_overlay = true), so the mod can draw.'
}
if ($text -ne $iniBefore) {
    if (Test-Path -LiteralPath $ini) {
        $copy = "$ini.before-drug-mod"
        if (-not (Test-Path -LiteralPath $copy)) { Copy-Item -LiteralPath $ini -Destination $copy }
    }
    [System.IO.File]::WriteAllText($ini, $text, (New-Object System.Text.UTF8Encoding($false)))
}

# 7. Something has to start VISE. Its own xinput1_4.dll does; another mod loader (ViceHook) may
# have taken that file's place. Then the small loader in tools\ starts VISE from the runner's
# mods folder: CNF's (beside bin) or VODKA's (beside vodka.exe).
$proxy = Join-Path $bin 'xinput1_4.dll'
$mods = Join-Path $root 'mods'
$vodka = Test-Path -LiteralPath (Join-Path $bin 'vodka.exe')
if ($vodka) { $mods = Join-Path $bin 'mods' }
$loader = Join-Path $mods 'ViseLoader.dll'
$starts = (Test-Path -LiteralPath $proxy) -and (Has-Bytes $proxy 'vise_core')
if (-not $starts -and -not (Test-Path -LiteralPath $loader)) {
    $mine = Join-Path $PSScriptRoot 'ViseLoader.dll'
    if (((Test-Path -LiteralPath (Join-Path $bin 'larp.exe')) -or $vodka) -and (Test-Path -LiteralPath $mine)) {
        try {
            New-Item -ItemType Directory -Force -Path $mods | Out-Null
            Copy-Item -LiteralPath $mine -Destination $loader -Force
            Say 'VISE was not being started (another loader has its xinput1_4.dll): put ViseLoader.dll'
            Say "in $mods, which starts it. Nothing of the other loader was changed."
        } catch {
            [void]$Left.Add("VISE is not being started, and ViseLoader.dll could not be copied to $mods. Copy tools\ViseLoader.dll there by hand.")
        }
    } else {
        [void]$Left.Add('VISE does not seem to be started by anything in this folder (its xinput1_4.dll is missing or another mod''s). Run VISE''s own installer again.')
    }
}

# 7b. Installer 7, VODKA only: VISE's mouse-and-keyboard plugin (plugins\vise-mnk.asi) gets in
#     the mod's way there. It is moved to plugins-off\ (put it back by hand to use it again).
$mnk = Join-Path $bin 'plugins\vise-mnk.asi'
if ($vodka -and (Test-Path -LiteralPath $mnk)) {
    try {
        $off = Join-Path $bin 'plugins-off'
        New-Item -ItemType Directory -Force -Path $off | Out-Null
        Move-Item -LiteralPath $mnk -Destination (Join-Path $off 'vise-mnk.asi') -Force
        Say 'Moved plugins\vise-mnk.asi to plugins-off\ (it gets in the way of the mod in VODKA).'
    } catch {
        [void]$Left.Add("Move plugins\vise-mnk.asi out of the plugins folder by hand (it gets in the way of the mod in VODKA).")
    }
}

Write-Host ''
# 8. VISE's own helper modules the mod uses (they come with VISE 0.5.0): the game's list menu
#    and world prompts. Without them the mod falls back to its own drawn menus and prompts.
foreach ($h in 'list_menu_helpers', 'prompt_helpers') {
    if (-not (Test-Path -LiteralPath (Join-Path $bin "scripts\lib\$h.luau"))) {
        [void]$Left.Add("VISE's scripts\lib\$h.luau is missing (it comes with VISE 0.5.0): run VISE's Install-VISE.cmd again, or the mod uses its own simpler menus and prompts.")
    }
}

if ($Left.Count -gt 0) {
    Say 'Installed, but this is left for you to do:'
    foreach ($l in $Left) { Say " - $l" }
    Done 6
}
Say 'Done: everything is in place. Start the game and load your save. The TRAP app is the round plug icon'
Say 'on your phone''s home screen.'
Say 'If it ever stops showing (after an update of VISE, say), run Install.bat again: it repairs it.'
Done 0
