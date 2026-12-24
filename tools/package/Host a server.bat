@echo off
title Open Fire server
rem Runs a server that people join with this computer's address, on UDP port 27565.
rem It gets new versions by itself. Closing this window stops it.
rem Change the options at the end of the next line as you like: --help lists them all.
"%~dp0OpenFire.exe" --headless -- --server --bots=16 %*
pause
