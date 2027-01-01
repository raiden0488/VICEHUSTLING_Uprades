@echo off
setlocal EnableExtensions
title VICEHUSTLING fork - install
rem  Double-click this. It puts the fork on top of VICEHUSTLING 1.7.1 (install that first).
rem  Not found? Drag the game's folder (the one with "scripts" and "plugins" in it) onto this file.
rem  Also: Install-Fork.bat "<folder>" [/q] [/voices] [/novoices] [/force]
rem  The work is done by tools\fork-install.ps1, which is plain text: open it in Notepad to read it.
set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if not exist "%PS%" set "PS=powershell.exe"
set "PSModulePath="
if exist "%~dp0tools\fork-install.ps1" goto run
echo.
echo  Nothing was installed: the rest of the download is not in this folder.
echo  Unpack the whole zip first (right-click it, Extract All), then run Install-Fork.bat
echo  in the folder that makes.
set "RESULT=4"
goto done
:run
"%PS%" -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\fork-install.ps1" %*
set "RESULT=%ERRORLEVEL%"
:done
echo %* | find /I "/q" >nul
if not errorlevel 1 goto quiet
pause
:quiet
exit /b %RESULT%
