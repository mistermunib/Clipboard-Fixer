@echo off
:: ========================================
::  UNIVERSAL CLIPBOARD FIXER v2.0
:: ========================================

title Clipboard Fixer by MISTER MUNIB

:: Enable UTF-8 encoding for proper Unicode display
chcp 65001 >nul 2>&1

color 0A
cls
echo.
echo  ███╗   ███╗██╗███████╗████████╗███████╗██████╗ 
echo  ████╗ ████║██║██╔════╝╚══██╔══╝██╔════╝██╔══██╗
echo  ██╔████╔██║██║███████╗   ██║   █████╗  ██████╔╝
echo  ██║╚██╔╝██║██║╚════██║   ██║   ██╔══╝  ██╔══██╗
echo  ██║ ╚═╝ ██║██║███████║   ██║   ███████╗██║  ██║
echo  ╚═╝     ╚═╝╚═╝╚══════╝   ╚═╝   ╚══════╝╚═╝  ╚═╝
echo.
echo  ███╗   ███╗██╗   ██╗███╗   ██╗██╗██████╗      
echo  ████╗ ████║██║   ██║████╗  ██║██║██╔══██╗     
echo  ██╔████╔██║██║   ██║██╔██╗ ██║██║██████╔╝     
echo  ██║╚██╔╝██║██║   ██║██║╚██╗██║██║██╔══██╗     
echo  ██║ ╚═╝ ██║╚██████╔╝██║ ╚████║██║██████╔╝     
echo  ╚═╝     ╚═╝ ╚═════╝ ╚═╝  ╚═══╝╚═╝╚═════╝      
echo.
echo ========================================
echo   CLIPBOARD FIXER v2.0
echo ========================================
echo.
echo This will fix:
echo  - Windows clipboard issues
echo  - RDP clipboard issues
echo  - Copy/Paste not working
echo  - Right-click paste greyed out
echo.
echo ========================================
echo.

:: Check if running as admin
net session >nul 2>&1
if %errorLevel% == 0 (
    echo [ADMIN MODE] Running with full privileges
) else (
    echo [USER MODE] Running without admin
    echo.
    echo For best results, right-click and
    echo 'Run as Administrator'
)

echo.
echo Press any key to start fixing...
pause >nul

echo.
echo Running fix...
echo.

:: Run PowerShell script
powershell -NoProfile -ExecutionPolicy Bypass -Command "& {[Console]::OutputEncoding = [System.Text.Encoding]::UTF8; & '%~dp0FixClipboard.ps1'}"

echo.
echo ========================================
echo.
echo Fix completed!
echo.
echo If you're using RDP:
echo  1. Disconnect from RDP
echo  2. Wait 5 seconds
echo  3. Reconnect
echo.
echo Then test copy/paste!
echo.
echo ========================================
echo.
pause
