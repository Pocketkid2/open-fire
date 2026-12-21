@echo off
rem Open Fire setup for Windows. Double-click this file.
rem It runs install.ps1 from the same folder; see that file for what it does.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" %*
