@echo off
setlocal
cd /d "%~dp0..\build"
set "PATH=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer;%PATH%"
if not defined VCToolsInstallDir (
  for /f "usebackq tokens=*" %%i in (`"%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe" -prerelease -all -products * -property installationPath`) do set "VSROOT=%%i"
)
if not defined VCToolsInstallDir call "%VSROOT%\VC\Auxiliary\Build\vcvars64.bat" >nul
cl /nologo /EHsc /std:c++17 ..\tests\shader\Warp.cpp /Fe:warp.exe && .\warp.exe
exit /b %errorlevel%


