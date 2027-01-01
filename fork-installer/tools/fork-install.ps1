# VICEHUSTLING fork - installer. Started by Install-Fork.bat / Uninstall-Fork.bat; written for Windows PowerShell 5.1.
#   fork-install.ps1 ["<the game's folder>"] [/q] [/voices] [/novoices] [/force] [/undo]
# It goes ON TOP of sylvester's VICEHUSTLING 1.7.1, which has to be installed first (its helper plugin
# drug-inv.asi is used as it is). It copies the fork's scripts over 1.7.1's, keeps a copy of every file
# it replaces, and can put everything back (/undo). The recorded voices are optional: without them the
# same lines are shown as subtitles. Saves (scripts\.data) are never touched.
#   /q asks nothing    /voices, /novoices answer the voices question    /force goes on where it would ask
# Exit code: 0 done, 1 stopped by you, 2 the game's folder or VICEHUSTLING 1.7.1 not found, 3 the game is
# running, 4 this folder is not complete, 5 copying failed, 7 what is installed is not a plain 1.7.1 (and
# no /force), 8 nothing to undo.

$ErrorActionPreference = 'Stop'
$Quiet = $false; $Force = $false; $Undo = $false; $Voices = $null; $Target = ''
foreach ($a in $args) {
    $s = "$a"
    if ($s -ieq '/q') { $Quiet = $true } elseif ($s -ieq '/force') { $Force = $true } elseif ($s -ieq '/undo') { $Undo = $true }
    elseif ($s -ieq '/voices') { $Voices = $true } elseif ($s -ieq '/novoices') { $Voices = $false }
    elseif ($Target -eq '') { $Target = $s.Trim().Trim('"') }
}
$Package = Split-Path -Parent $PSScriptRoot
$ForkName = 'VICEHUSTLING fork (raiden0488/VICEHUSTLING_Uprades), on top of VICEHUSTLING 1.7.1'
$KeepName = 'vicehustling-fork-backup'

function Say([string]$text) { Write-Host " $text" }
function Done([int]$code) { Write-Host ''; exit $code }
# A path below a folder, from a name written with / (as the lists of this package have them).
function At([string]$base, [string]$rel) {
    $p = $base
    foreach ($part in ($rel -split '[\\/]')) { if ($part -ne '') { $p = Join-Path $p $part } }
    return $p
}
# The fingerprint of a file's text, whatever its line ends are.
function Mark([string]$file) {
    $bytes = [System.IO.File]::ReadAllBytes($file)
    if ($file -match '\.(luau|txt)$') {
        $latin = [System.Text.Encoding]::GetEncoding(28591)
        $bytes = $latin.GetBytes($latin.GetString($bytes).Replace("`r", ''))
    }
    $sha = [System.Security.Cryptography.SHA256]::Create()
    $hash = $sha.ComputeHash($bytes)
    $sha.Dispose()
    return (($hash | ForEach-Object { $_.ToString('x2') }) -join '')
}
# A list of this package: lines of "<fingerprint> <name>".
function Read-List([string]$file) {
    $t = [ordered]@{}
    foreach ($line in [System.IO.File]::ReadAllLines($file)) {
        $m = [regex]::Match($line, '^([0-9a-f]{64})\s+(\S.*)$')
        if ($m.Success) { $t[$m.Groups[2].Value.Trim()] = $m.Groups[1].Value }
    }
    return $t
}
function Find-Bin([string]$p) {
    if ($p -eq '') { return $null }
    $p = $p.TrimEnd('\', '/')
    foreach ($c in @($p, (Join-Path $p 'bin'))) {
        if ((Test-Path -LiteralPath (Join-Path $c 'scripts') -PathType Container) -and
            (Test-Path -LiteralPath (Join-Path $c 'plugins') -PathType Container)) { return $c }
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
    $held = @(Get-ChildItem -LiteralPath $bin -Filter '*.exe' -File -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName })
    $held += (At $bin 'plugins/drug-inv.asi')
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
function Copy-To([string]$from, [string]$to) {
    $dir = Split-Path -Parent $to
    if (-not (Test-Path -LiteralPath $dir -PathType Container)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    Copy-Item -LiteralPath $from -Destination $to -Force
}
function Save-Record($rec, [string]$file) {
    $json = $rec | ConvertTo-Json -Depth 4
    [System.IO.File]::WriteAllText($file, $json, (New-Object System.Text.UTF8Encoding($false)))
}

Write-Host ''
if ($Undo) { Say 'VICEHUSTLING fork - undo' } else { Say 'VICEHUSTLING fork - install' }
Say '----------------------------'

# 0. This folder itself.
$payload = Join-Path $Package 'payload'
$listFile = Join-Path $payload 'files.txt'
$baseFile = Join-Path $payload 'base-1.7.1.txt'
$Files = $null
if (-not $Undo) {
    if (-not ((Test-Path -LiteralPath $listFile) -and (Test-Path -LiteralPath $baseFile))) {
        Say 'This folder is not complete: the fork''s files are not in it.'
        Say 'Unpack the whole zip into a new folder (right-click it, Extract All) and run the'
        Say 'Install-Fork.bat in that folder. Do not move Install-Fork.bat out of it.'
        Done 4
    }
    $Files = Read-List $listFile
    $gone = @($Files.Keys | Where-Object { -not (Test-Path -LiteralPath (At $payload $_) -PathType Leaf) })
    if ($gone.Count -gt 0 -or $Files.Count -eq 0) {
        Say "This folder is not complete: $($gone.Count) of the fork's $($Files.Count) files are missing, for one $($gone[0])."
        Say 'Unpack the whole zip again into a new folder and run the Install-Fork.bat in there.'
        Done 4
    }
}
$voiceDir = Join-Path $payload 'voices'
$voiceFiles = @()
if (Test-Path -LiteralPath $voiceDir -PathType Container) { $voiceFiles = @(Get-ChildItem -LiteralPath $voiceDir -Filter '*.wav' -File) }

# 1. Where the game's mod folder is: the one that holds "scripts" and "plugins".
$bin = Find-Bin $Target
if (-not $bin -and $Target -eq '') {
    $found = New-Object System.Collections.ArrayList
    foreach ($name in 'larp-more-better', 'CNF-Larp-Community') {
        if (-not $env:LOCALAPPDATA) { continue }
        $c = Find-Bin (Join-Path $env:LOCALAPPDATA $name)
        if ($c -and (Test-Path -LiteralPath (At $c 'plugins/drug-inv.asi')) -and -not ($found -contains $c)) { [void]$found.Add($c) }
    }
    if ($found.Count -eq 1 -or ($found.Count -gt 1 -and $Quiet)) {
        $bin = $found[0]
    } elseif ($found.Count -gt 1) {
        Say 'VICEHUSTLING was found in more than one place:'
        for ($i = 0; $i -lt $found.Count; $i++) { Say "  $($i + 1). $($found[$i])" }
        $pick = Read-Host ' Type the number of the one to use and press Enter'
        $k = 0
        if ([int]::TryParse($pick, [ref]$k) -and $k -ge 1 -and $k -le $found.Count) { $bin = $found[$k - 1] }
    }
}
while (-not $bin) {
    Write-Host ''
    if ($Target -ne '') { Say "No folder with ""scripts"" and ""plugins"" in it: $Target" } else { Say 'The game''s folder was not found.' }
    Say 'It is the folder that holds the folders "scripts" and "plugins" (the one VICEHUSTLING 1.7.1 was installed into).'
    if ($Quiet) { Done 2 }
    $Target = "$(Read-Host ' Drag that folder into this window (or paste its path) and press Enter; just Enter stops')".Trim().Trim('"')
    if ($Target -eq '') { Say 'Nothing was changed.'; Done 1 }
    $bin = Find-Bin $Target
}
$bin = (Resolve-Path -LiteralPath $bin).Path.TrimEnd('\', '/')
$scripts = Join-Path $bin 'scripts'
$keep = Join-Path $bin $KeepName
$recFile = Join-Path $keep 'installed.json'
$orig = Join-Path $keep 'original'
Say "The game's folder: $bin"

$rec = $null
if (Test-Path -LiteralPath $recFile) {
    try { $rec = [System.IO.File]::ReadAllText($recFile) | ConvertFrom-Json } catch { $rec = $null }
}

# 2. The game must be closed.
$asked = 0
while (Game-Runs $bin) {
    Write-Host ''
    Say 'The game is running. Close it first.'
    $asked++
    if ($Quiet -or $asked -gt 30) { Done 3 }
    $go = Read-Host ' Press Enter when it is closed (S and Enter stops)'
    if ($go -ieq 'S') { Say 'Nothing was changed.'; Done 1 }
}

# ---- undo: everything back as it was before the fork ----------------------------------------
if ($Undo) {
    if (-not $rec) {
        Say 'Nothing to undo: the fork was not installed into this folder by this installer'
        Say "(there is no $KeepName\installed.json in it)."
        Done 8
    }
    $back = 0; $off = 0; $lost = @()
    try {
        foreach ($r in @($rec.added)) {
            $f = At $scripts $r
            if (Test-Path -LiteralPath $f -PathType Leaf) { Remove-Item -LiteralPath $f -Force; $off++ }
        }
        foreach ($r in @($rec.replaced)) {
            $from = At $orig $r
            if (Test-Path -LiteralPath $from -PathType Leaf) { Copy-To $from (At $scripts $r); $back++ } else { $lost += $r }
        }
        if ($rec.voices) {
            $rob = At $scripts 'drug_sounds/rob'
            foreach ($v in @($rec.voice_files)) {
                $f = Join-Path $rob $v
                if (Test-Path -LiteralPath $f -PathType Leaf) { Remove-Item -LiteralPath $f -Force }
            }
            if ((Test-Path -LiteralPath $rob -PathType Container) -and @(Get-ChildItem -LiteralPath $rob -Force).Count -eq 0) { Remove-Item -LiteralPath $rob -Force }
        }
    } catch {
        Say "Undo failed part way: $($_.Exception.Message)"
        Say "Is the game still running? Run Uninstall-Fork.bat again. The copies are still in $keep."
        Done 5
    }
    if ($lost.Count -gt 0) {
        Say "$($lost.Count) of the kept files were no longer in $orig, for one $($lost[0])."
        Say 'Run the Install.bat of VICEHUSTLING 1.7.1 again to put those right.'
    }
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    Remove-Item -LiteralPath $recFile -Force
    try { Rename-Item -LiteralPath $keep -NewName "$KeepName-undone-$stamp" } catch { }
    Say "Undone: $back files of 1.7.1 put back, $off files of the fork removed$(if ($rec.voices) { ', the voices removed' })."
    Say 'Your saves (scripts\.data) were not touched. The copies are kept in the folder'
    Say "$KeepName-undone-$stamp; delete it when you like."
    Done 0
}

# 3. VICEHUSTLING 1.7.1 has to be there, and be 1.7.1.
$plugin = At $bin 'plugins/drug-inv.asi'
if (-not ((Test-Path -LiteralPath $plugin) -and (Test-Path -LiteralPath (Join-Path $scripts 'drug_dealer.luau')))) {
    Write-Host ''
    Say 'VICEHUSTLING is not installed in this folder (no plugins\drug-inv.asi, or no scripts\drug_dealer.luau).'
    Say 'Install sylvester''s VICEHUSTLING 1.7.1 first:  https://github.com/Sylvester404/VICEHUSTLING/releases'
    Say 'Then run Install-Fork.bat again. Nothing was changed.'
    Done 2
}
$Base = Read-List $baseFile
$tracked = @{}
if ($rec) { foreach ($r in (@($rec.replaced) + @($rec.added))) { $tracked["$r"] = $true } }
$other = @()
foreach ($r in $Base.Keys) {
    $f = At $scripts $r
    if ($tracked.ContainsKey($r)) { continue }
    if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { $other += "$r (missing)"; continue }
    $m = Mark $f
    if ($m -ne $Base[$r] -and -not ($Files.Contains($r) -and $m -eq $Files[$r])) { $other += $r }
}
if ($rec) {
    Say 'The fork is installed here already: its files are put in again (nothing is kept twice).'
} elseif ($other.Count -eq 0) {
    Say 'VICEHUSTLING 1.7.1 found.'
} else {
    Write-Host ''
    Say "What is installed here is not a plain VICEHUSTLING 1.7.1: $($other.Count) of its $($Base.Count) files are different,"
    Say "for one $($other[0]). It is another version, or the files were changed by hand or by another mod."
    Say 'The fork is made for 1.7.1. You can go on: every file that is replaced is kept, and'
    Say 'Uninstall-Fork.bat puts them back.'
    if (-not $Force) {
        if ($Quiet) { Say 'Nothing was changed (start it with /force to go on).'; Done 7 }
        $go = Read-Host ' Type Y and press Enter to go on (anything else stops)'
        if ($go -ine 'Y') { Say 'Nothing was changed.'; Done 1 }
    }
}

# 4. The voices: optional.
$rob = At $scripts 'drug_sounds/rob'
$hasVoices = $voiceFiles.Count -gt 0
if ($hasVoices -and $null -eq $Voices) {
    if ($Quiet) { $Voices = $true } else {
        Write-Host ''
        Say "Install the recorded voices too ($($voiceFiles.Count) sound files, about 60 MB)?"
        Say 'Robbers and customers then speak. Without them the same lines are shown as subtitles.'
        $go = Read-Host ' Y and Enter: with voices.  N and Enter: text only'
        $Voices = ($go -ieq 'Y')
    }
}
if (-not $hasVoices) {
    if ($Voices -eq $true) { Say 'This download has no voices in it: take the one with "voices" in its name for them.' }
    $Voices = $null          # (what is there stays as it is)
}

# 5. Keep what is replaced, then copy.
$replaced = New-Object System.Collections.ArrayList
$added = New-Object System.Collections.ArrayList
if ($rec) {
    foreach ($r in @($rec.replaced)) { [void]$replaced.Add("$r") }
    foreach ($r in @($rec.added)) { [void]$added.Add("$r") }
}
$voiceNames = @()
$voicesIn = $false
if ($rec -and $rec.voices) { $voicesIn = $true; $voiceNames = @($rec.voice_files) }
try {
    New-Item -ItemType Directory -Force -Path $orig | Out-Null
    foreach ($r in $Files.Keys) {
        $to = At $scripts $r
        if (-not $tracked.ContainsKey($r)) {
            if (Test-Path -LiteralPath $to -PathType Leaf) {
                Copy-To $to (At $orig $r)
                [void]$replaced.Add($r)
            } else {
                [void]$added.Add($r)
            }
            $tracked[$r] = $true
            # (written down before the copy, so an undo knows of it even if the copy stops half way)
            Save-Record ([ordered]@{ fork = $ForkName; replaced = @($replaced); added = @($added); voices = $voicesIn; voice_files = @($voiceNames) }) $recFile
        }
        Copy-To (At $payload $r) $to
    }
} catch {
    Write-Host ''
    Say "Copying failed: $($_.Exception.Message)"
    Say 'Is the game still running, or is the folder write-protected? Uninstall-Fork.bat puts back what was changed.'
    Done 5
}
foreach ($r in $Files.Keys) {
    if ((Mark (At $scripts $r)) -ne $Files[$r]) { Say "Copying failed: $r is not the same after the copy."; Done 5 }
}
Say "Copied the fork's $($Files.Count) files: $($replaced.Count) of 1.7.1 replaced (kept in $KeepName\original), $($added.Count) new."

try {
    if ($Voices -eq $true) {
        New-Item -ItemType Directory -Force -Path $rob | Out-Null
        $mine = New-Object System.Collections.ArrayList
        foreach ($v in $voiceNames) { [void]$mine.Add("$v") }
        foreach ($v in $voiceFiles) {
            $to = Join-Path $rob $v.Name
            # (a sound file that was there before is kept like any other file that is replaced)
            $r = "drug_sounds/rob/$($v.Name)"
            if (-not (Test-Path -LiteralPath $to)) { if (-not ($mine -contains $v.Name)) { [void]$mine.Add($v.Name) } }
            elseif (-not ($mine -contains $v.Name) -and -not ($replaced -contains $r)) { Copy-To $to (At $orig $r); [void]$replaced.Add($r) }
            Copy-Item -LiteralPath $v.FullName -Destination $to -Force
        }
        $voicesIn = $true; $voiceNames = @($mine)
        Say "Voices: $($voiceFiles.Count) sound files installed."
    } elseif ($Voices -eq $false) {
        if ($voicesIn) {
            foreach ($v in $voiceNames) {
                $f = Join-Path $rob $v
                if (Test-Path -LiteralPath $f -PathType Leaf) { Remove-Item -LiteralPath $f -Force }
            }
            if ((Test-Path -LiteralPath $rob -PathType Container) -and @(Get-ChildItem -LiteralPath $rob -Force).Count -eq 0) { Remove-Item -LiteralPath $rob -Force }
            Say 'Voices: removed. The lines are shown as subtitles.'
        } else {
            Say 'Voices: not installed. The lines are shown as subtitles.'
        }
        $voicesIn = $false; $voiceNames = @()
    } elseif ($voicesIn -or (Test-Path -LiteralPath (Join-Path $rob 'chris_bye1.wav'))) {
        Say 'Voices: left as they are (installed).'
    } else {
        Say 'Voices: not in this download. The lines are shown as subtitles.'
    }
} catch {
    Say "The voices could not be copied: $($_.Exception.Message)"
    Say 'The fork itself is installed; the lines are shown as subtitles. Run Install-Fork.bat again for the voices.'
}
Save-Record ([ordered]@{ fork = $ForkName; replaced = @($replaced); added = @($added); voices = $voicesIn; voice_files = @($voiceNames) }) $recFile

# 6. VISE's limits. Nothing is changed here; it only says what to look at.
$Left = New-Object System.Collections.ArrayList
$ini = Join-Path $bin 'vise.ini'
$text = ''
if (Test-Path -LiteralPath $ini) { $text = [System.IO.File]::ReadAllText($ini) }
$count = @(Get-ChildItem -LiteralPath $scripts -Filter '*.luau' -File).Count
$m = [regex]::Match($text, '(?im)^[ \t]*max_scripts[ \t]*=[ \t]*(\d+)')
$limit = 32
if ($m.Success) { $limit = [int]$m.Groups[1].Value }
if ($count -gt $limit) { [void]$Left.Add("There are $count script files in $scripts, and VISE loads $limit (max_scripts in vise.ini, 32 unless set; 64 at most). The fork adds two: drug_badge and drug_calls. Set max_scripts = $([Math]::Min(64, $count)) under [vise] in vise.ini.") }

Write-Host ''
Say 'This is installed on top of VICEHUSTLING 1.7.1 and uses its helper plugin (drug-inv.asi) as it is.'
Say 'One fix of the fork is in that plugin and so is not included: cash that sits in two stacks in the'
Say 'wallet ("you need $150 in cash" although you have it). See README.txt.'
if ($Left.Count -gt 0) {
    Write-Host ''
    Say 'Left for you to do:'
    foreach ($l in $Left) { Say " - $l" }
}
Write-Host ''
Say 'Done. Start the game and load your save. To put 1.7.1 back as it was: Uninstall-Fork.bat.'
Done 0
