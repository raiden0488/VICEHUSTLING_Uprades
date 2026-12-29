@echo off
rem Builds the helper plugin for the VISE drug dealer script. Install: copy drug-inv.asi to bin\plugins\
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" >nul 2>nul
cd /d "%~dp0"
cl /nologo /LD /O2 /W3 drug_inv.c /Fe:drug-inv.asi
del drug_inv.obj drug-inv.exp drug-inv.lib 2>nul
