@echo off
cd /d "%~dp0"
set "RUNTIME="
for /d %%G in ("%LOCALAPPDATA%\hermes\tools\node-*") do if exist "%%G\node.exe" set "RUNTIME=%%G\node.exe"
if not defined RUNTIME set "RUNTIME=node"
"%RUNTIME%" serve.cjs
if errorlevel 1 pause
