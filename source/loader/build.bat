@echo off
rem Builds ViseLoader.dll. Install: copy it to <your VODKA folder>\mods\
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" >nul 2>nul
cd /d "%~dp0"
cl /nologo /LD /O2 /W3 /GS ViseLoader.c /Fe:ViseLoader.dll
del ViseLoader.obj ViseLoader.exp ViseLoader.lib 2>nul
