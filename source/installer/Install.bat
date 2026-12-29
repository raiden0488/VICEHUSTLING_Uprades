@echo off
setlocal EnableExtensions
title Drug Dealer Mod - install
rem  VICEHUSTLING 1.7.1 (installer 13). Started on its own it installs only from a zip that
rem  holds this very file, so an older download lying beside it is never taken by mistake.

rem  Double-click this. It installs the mod and puts right what would stop it from showing.
rem  Works with CNF (larp) and VODKA. Not found? Drag the CNF folder, or the VODKA folder
rem  (the one with vodka.exe), onto this file instead.
rem  Also: Install.bat "<the CNF folder, its bin folder, or the VODKA folder>" [/q]   (/q asks nothing)
rem  The work is done by tools\install.ps1, which is plain text: open it in Notepad to read it.
rem  Started from inside the zip, this file is on its own (Windows takes only it out of the
rem  zip). It then looks for the zip you downloaded, unpacks it beside itself and installs
rem  from there: that is the plain PowerShell text at the end of this file.

set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if not exist "%PS%" set "PS=powershell.exe"
set "PSModulePath="
if exist "%~dp0tools\install.ps1" goto run

set "VH_SELF=%~f0"
set "VH_A1=%~1"
set "VH_A2=%~2"
"%PS%" -NoProfile -ExecutionPolicy Bypass -Command "& ([scriptblock]::Create(([IO.File]::ReadAllText($env:VH_SELF) -split '(?m)^#UNPACK-PART\r?$', 2)[1]))"
set "RESULT=%ERRORLEVEL%"
if %RESULT% GEQ 0 if %RESULT% LEQ 7 goto done
echo.
echo  Nothing was installed. Install.bat was started on its own: the rest of the mod is not
echo  in the folder it is in. That happens when it is started from inside the zip, or
echo  copied out of its folder. Do this instead:
echo    1. Close this window.
echo    2. Find the zip you downloaded. Its name is VICEHUSTLING, a dash and the version
echo       number, with nothing after the number: not the -source and not the -VODKA one.
echo    3. Right-click it, choose "Extract All", then "Extract".
echo    4. Open the folder that makes and double-click Install.bat in there.
set "RESULT=4"
goto done

:run
"%PS%" -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\install.ps1" %*
set "RESULT=%ERRORLEVEL%"

:done
if /I "%~1"=="/q" goto quiet
if /I "%~2"=="/q" goto quiet
pause
:quiet
exit /b %RESULT%

#UNPACK-PART
# Windows PowerShell from here to the end; Install.bat hands it this part of itself. It runs
# only when tools\install.ps1 is not beside Install.bat. It looks in Downloads, on the Desktop
# and in Documents for the zip that holds this very Install.bat, unpacks it into a folder
# beside the zip (as "Extract All" does) and runs the installer in that folder.
# Exit code: the installer's own (0 to 7), or 40 when it could not: Install.bat then says
# what to do by hand.
$ErrorActionPreference = 'Stop'
function Say([string]$text) { Write-Host " $text" }
function Same([byte[]]$a, [byte[]]$b) {
    if ($a.Length -ne $b.Length) { return $false }
    for ($i = 0; $i -lt $a.Length; $i++) { if ($a[$i] -ne $b[$i]) { return $false } }
    return $true
}
$ps1 = $null
$passOn = @()
try {
    $self = $env:VH_SELF
    $here = Split-Path -Parent $self
    $mine = [System.IO.File]::ReadAllBytes($self)
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    Write-Host ''
    Say 'Install.bat is on its own here, without the rest of the mod: it was started from'
    Say 'inside the zip, or taken out of the zip alone.'
    Say 'Looking for the zip you downloaded, to unpack it for you ...'

    # Where a download lands.
    $dirs = New-Object System.Collections.ArrayList
    $places = @()
    try {
        $shell = Get-ItemProperty -LiteralPath 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders'
        $places += [Environment]::ExpandEnvironmentVariables([string]$shell.'{374DE290-123F-4565-9164-39C4925E467B}')
    } catch { }
    $places += (Join-Path $env:USERPROFILE 'Downloads')
    $places += [Environment]::GetFolderPath('Desktop')
    $places += [Environment]::GetFolderPath('MyDocuments')
    foreach ($d in $places) {
        if (-not $d) { continue }
        $d = $d.TrimEnd('\')
        if ((Test-Path -LiteralPath $d -PathType Container) -and -not ($dirs -contains $d)) { [void]$dirs.Add($d) }
    }

    # Explorer runs a zip's file from a folder it names "Temp1_<the zip's name>".
    $hint = ''
    if ($here -match '\\Temp\d+_([^\\]+\.zip)(\\|$)') { $hint = $Matches[1] }

    $zips = New-Object System.Collections.ArrayList
    $seen = @{}
    foreach ($d in $dirs) {
        foreach ($f in @(Get-ChildItem -LiteralPath $d -Filter '*.zip' -File -Recurse -Depth 1 -ErrorAction SilentlyContinue)) {
            if (($f.Name -ieq $hint -or $f.Name -like '*VICEHUSTLING*') -and -not $seen.ContainsKey($f.FullName.ToLower())) {
                $seen[$f.FullName.ToLower()] = 1
                [void]$zips.Add($f)
            }
        }
    }

    # Is this zip the download this Install.bat came out of? Answers the folder inside the
    # zip that holds it ('' when it is at the top), or nothing.
    function Inside([string]$zip) {
        $z = [System.IO.Compression.ZipFile]::OpenRead($zip)
        try {
            $names = @{}
            foreach ($e in $z.Entries) {
                $n = $e.FullName.Replace('\', '/')
                if ($n.StartsWith('/') -or $n.Contains(':') -or ('/' + $n + '/').Contains('/../')) { return $null }
                $names[$n] = $e
            }
            foreach ($n in @($names.Keys)) {
                if ($n -ne 'Install.bat' -and -not $n.EndsWith('/Install.bat')) { continue }
                $pre = $n.Substring(0, $n.Length - 'Install.bat'.Length)
                if (-not $names.ContainsKey($pre + 'tools/install.ps1')) { continue }
                if (-not $names.ContainsKey($pre + 'bin/plugins/drug-inv.asi')) { continue }
                $e = $names[$n]
                if ($e.Length -ne $mine.Length) { continue }
                $buf = New-Object byte[] $mine.Length
                $got = 0
                $s = $e.Open()
                try {
                    while ($got -lt $buf.Length) {
                        $r = $s.Read($buf, $got, $buf.Length - $got)
                        if ($r -le 0) { break }
                        $got += $r
                    }
                } finally { $s.Dispose() }
                if ($got -eq $buf.Length -and (Same $buf $mine)) { return $pre }
            }
        } finally { $z.Dispose() }
        return $null
    }

    $pick = $null
    $pre = $null
    $order = @($zips | Sort-Object @{ Expression = { $_.Name -ieq $hint }; Descending = $true }, @{ Expression = { $_.LastWriteTime }; Descending = $true })
    foreach ($f in $order) {
        $p = $null
        try { $p = Inside $f.FullName } catch { $p = $null }
        if ($null -ne $p) { $pick = $f; $pre = [string]$p; break }
    }
    if (-not $pick) {
        Say 'It was not found in Downloads, on the Desktop or in Documents.'
        exit 40
    }
    Say "Found it: $($pick.FullName)"

    # Unpack beside the zip, into a folder named after it. A folder of that name which
    # already holds this Install.bat with its tools is used as it is.
    $sub = $pre.Replace('/', '\')
    $base = Join-Path $pick.DirectoryName $pick.BaseName
    $dest = $null
    for ($k = 1; $k -le 30 -and -not $dest; $k++) {
        $try = $base
        if ($k -gt 1) { $try = "$base ($k)" }
        $bat = Join-Path $try ($sub + 'Install.bat')
        if (-not (Test-Path -LiteralPath $try)) {
            # File by file: a file that cannot be written (a virus scanner in the way) is
            # left out, and the installer then names it.
            $z = [System.IO.Compression.ZipFile]::OpenRead($pick.FullName)
            try {
                foreach ($e in $z.Entries) {
                    $to = Join-Path $try $e.FullName.Replace('/', '\')
                    if ($e.FullName.EndsWith('/') -or $e.FullName.EndsWith('\')) {
                        New-Item -ItemType Directory -Force -Path $to | Out-Null
                        continue
                    }
                    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $to) | Out-Null
                    try { [System.IO.Compression.ZipFileExtensions]::ExtractToFile($e, $to, $false) } catch { }
                }
            } finally { $z.Dispose() }
            if (-not (Test-Path -LiteralPath (Join-Path $try ($sub + 'tools\install.ps1')) -PathType Leaf)) {
                Remove-Item -LiteralPath $try -Recurse -Force -ErrorAction SilentlyContinue
                Say "It could not be unpacked into: $try"
                exit 40
            }
            Say "Unpacked it to: $try"
            $dest = $try
        } elseif ((Test-Path -LiteralPath $bat -PathType Leaf) -and
                  (Test-Path -LiteralPath (Join-Path $try ($sub + 'tools\install.ps1')) -PathType Leaf) -and
                  (Same ([System.IO.File]::ReadAllBytes($bat)) $mine)) {
            Say "It is unpacked already: $try"
            $dest = $try
        }
    }
    if (-not $dest) { exit 40 }
    $ps1 = Join-Path $dest ($sub + 'tools\install.ps1')
    Say 'Installing from that folder. Next time, start the Install.bat that is in it.'
    if ($env:VH_A1) { $passOn += $env:VH_A1 }
    if ($env:VH_A2) { $passOn += $env:VH_A2 }
} catch {
    Say "It could not be unpacked for you: $($_.Exception.Message)"
    exit 40
}
& (Get-Process -Id $PID).Path -NoProfile -ExecutionPolicy Bypass -File $ps1 @passOn
exit $LASTEXITCODE
