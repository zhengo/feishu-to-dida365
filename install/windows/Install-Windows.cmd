@echo off
setlocal
pushd "%~dp0"
if errorlevel 1 exit /b 1
powershell.exe -NoLogo -NoProfile -File "%~dp0install.ps1" %*
set "rc=%errorlevel%"
if not "%rc%"=="0" (
  echo If installation is blocked, open Start.html. No admin access is required.
  pause
)
popd
exit /b %rc%
