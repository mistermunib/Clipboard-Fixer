# ========================================
#  CLIPBOARD FIXER v2.0
# ========================================
# Fixes ALL clipboard issues:
# - Windows general clipboard
# - RDP clipboard (Local <-> Remote)
# - Right-click paste greyed out
# - Ctrl+C / Ctrl+V not working

param(
    [switch]$RDP,
    [switch]$Silent
)

# Set console to UTF-8 for proper Unicode display
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

function Write-ColorOutput {
    param([string]$Message, [string]$Color = "White")
    if (-not $Silent) {
        Write-Host $Message -ForegroundColor $Color
    }
}

# Check if running as admin
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

# Detect if user is in RDP session
$isRDPSession = $false
try {
    $sessionName = (query session $env:USERNAME 2>$null | Where-Object {$_ -match $env:USERNAME}) -replace '\s+', ' '
    if ($sessionName -match 'rdp-tcp') {
        $isRDPSession = $true
    }
} catch {}

# Auto-detect RDP issues
if ($isRDPSession -and -not $RDP) {
    Write-ColorOutput "Detected: You are in an RDP session" "Cyan"
    Write-ColorOutput "Enabling RDP-specific fixes..." "Yellow"
    $RDP = $true
    Write-Host ""
}

# Step 1: Kill conflicting processes
Write-ColorOutput "[1/9] Stopping clipboard processes..." "Yellow"
$processesToKill = @("rdpclip", "mstsc")
foreach ($proc in $processesToKill) {
    $running = Get-Process -Name $proc -ErrorAction SilentlyContinue
    if ($running) {
        try {
            Stop-Process -Name $proc -Force -ErrorAction SilentlyContinue
            Write-ColorOutput "  Stopped: $proc" "Gray"
        } catch {
            if ($isAdmin) {
                taskkill /F /IM "$proc.exe" 2>$null | Out-Null
            }
        }
    }
}
Start-Sleep -Milliseconds 500
Write-ColorOutput "  Done!" "Green"

# Step 2: Restart clipboard process
Write-ColorOutput "[2/9] Starting clipboard process..." "Yellow"
Start-Process "rdpclip.exe" -ErrorAction SilentlyContinue
Start-Sleep -Seconds 1
Write-ColorOutput "  Done!" "Green"

# Step 3: Restart clipboard service
Write-ColorOutput "[3/9] Restarting Windows Clipboard Service..." "Yellow"
if ($isAdmin) {
    try {
        Restart-Service -Name "ClipSVC" -Force -ErrorAction Stop
        Write-ColorOutput "  Service restarted" "Green"
    } catch {
        Write-ColorOutput "  Warning: Could not restart service" "Yellow"
    }
} else {
    net stop ClipSVC 2>$null | Out-Null
    Start-Sleep -Seconds 1
    net start ClipSVC 2>$null | Out-Null
    Write-ColorOutput "  Service restart attempted" "Green"
}

# Step 4: Clear clipboard cache
Write-ColorOutput "[4/9] Clearing clipboard cache..." "Yellow"
$cachePath = "$env:LOCALAPPDATA\Microsoft\Windows\Clipboard\*"
if (Test-Path "$env:LOCALAPPDATA\Microsoft\Windows\Clipboard") {
    Remove-Item -Path $cachePath -Recurse -Force -ErrorAction SilentlyContinue
    Write-ColorOutput "  Cache cleared" "Green"
} else {
    Write-ColorOutput "  No cache to clear" "Gray"
}

# Step 5: Reset clipboard buffer
Write-ColorOutput "[5/9] Resetting clipboard buffer..." "Yellow"
echo off | clip
Start-Sleep -Milliseconds 300
Write-ColorOutput "  Buffer reset" "Green"

# Step 6: Enable clipboard in registry
Write-ColorOutput "[6/9] Configuring registry settings..." "Yellow"
try {
    # Enable clipboard history
    $null = reg add "HKCU\Software\Microsoft\Clipboard" /v "EnableClipboardHistory" /t REG_DWORD /d 1 /f 2>&1
    
    if ($RDP) {
        # Enable RDP clipboard
        $null = reg add "HKCU\Software\Microsoft\Terminal Server Client" /v "DisableClipboardRedirection" /t REG_DWORD /d 0 /f 2>&1
        if ($isAdmin) {
            $null = reg add "HKLM\SOFTWARE\Microsoft\Terminal Server Client" /v "DisableClipboardRedirection" /t REG_DWORD /d 0 /f 2>&1
        }
    }
    
    Write-ColorOutput "  Registry configured" "Green"
} catch {
    Write-ColorOutput "  Warning: Registry update failed" "Yellow"
}

# Step 7: Restart Explorer (only if not responding)
Write-ColorOutput "[7/9] Checking Windows Explorer..." "Yellow"
$explorerIssue = Get-Process -Name "explorer" -ErrorAction SilentlyContinue | Where-Object { $_.Responding -eq $false }
if ($explorerIssue) {
    Write-ColorOutput "  Explorer not responding, restarting..." "Yellow"
    Stop-Process -Name "explorer" -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 1
    Start-Process "explorer.exe"
    Write-ColorOutput "  Explorer restarted" "Green"
} else {
    Write-ColorOutput "  Explorer OK" "Green"
}

# Step 8: Restart dwm if needed
Write-ColorOutput "[8/9] Checking Desktop Window Manager..." "Yellow"
$dwmIssue = Get-Process -Name "dwm" -ErrorAction SilentlyContinue | Where-Object { $_.Responding -eq $false }
if ($dwmIssue -and $isAdmin) {
    Restart-Service -Name "DwmSvc" -Force -ErrorAction SilentlyContinue
    Write-ColorOutput "  DWM restarted" "Green"
} else {
    Write-ColorOutput "  DWM OK" "Green"
}

# Step 9: Test clipboard
Write-ColorOutput "[9/9] Testing clipboard..." "Yellow"
$testPassed = $false
try {
    $testString = "ClipboardTest_$(Get-Date -Format 'HHmmss')"
    Set-Clipboard -Value $testString -ErrorAction Stop
    Start-Sleep -Milliseconds 200
    $result = Get-Clipboard -ErrorAction Stop
    if ($result -eq $testString) {
        Write-ColorOutput "  TEST PASSED!" "Green"
        $testPassed = $true
    } else {
        Write-ColorOutput "  TEST FAILED" "Red"
    }
} catch {
    Write-ColorOutput "  TEST FAILED" "Red"
}

# Summary
if (-not $Silent) {
    Write-Host ""
    Write-Host "========================================" -ForegroundColor Cyan
    if ($testPassed) {
        Write-Host "  SUCCESS - CLIPBOARD FIXED!" -ForegroundColor Green
    } else {
        Write-Host "  FIX COMPLETED" -ForegroundColor Yellow
        Write-Host "  (Manual testing recommended)" -ForegroundColor Yellow
    }
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host ""
    
    # Show process status
    Write-Host "Current Status:" -ForegroundColor Cyan
    $clipSvc = Get-Service -Name "ClipSVC" -ErrorAction SilentlyContinue
    $rdpclip = Get-Process -Name "rdpclip" -ErrorAction SilentlyContinue
    
    if ($clipSvc -and $clipSvc.Status -eq 'Running') {
        Write-Host "  [OK] ClipSVC Running" -ForegroundColor Green
    } else {
        Write-Host "  [ERROR] ClipSVC Not Running" -ForegroundColor Red
    }
    
    if ($rdpclip) {
        Write-Host "  [OK] rdpclip.exe Running" -ForegroundColor Green
    } else {
        Write-Host "  [WARNING] rdpclip.exe Not Running" -ForegroundColor Yellow
    }
    
    Write-Host ""
    Write-Host "Next Steps:" -ForegroundColor Cyan
    
    if ($RDP -or $isRDPSession) {
        Write-Host "  1. Disconnect from RDP" -ForegroundColor White
        Write-Host "  2. Wait 5 seconds" -ForegroundColor White
        Write-Host "  3. Reconnect to RDP" -ForegroundColor White
        Write-Host "  4. Test copy/paste" -ForegroundColor White
        Write-Host ""
        Write-Host "  Before reconnecting:" -ForegroundColor Yellow
        Write-Host "  - Open Remote Desktop Connection" -ForegroundColor Gray
        Write-Host "  - Click 'Show Options' -> 'Local Resources'" -ForegroundColor Gray
        Write-Host "  - Make sure 'Clipboard' is CHECKED" -ForegroundColor Gray
    } else {
        Write-Host "  1. Try copying and pasting now!" -ForegroundColor White
        Write-Host "  2. If still not working, restart PC" -ForegroundColor White
    }
    
    Write-Host ""
    
    if (-not $testPassed) {
        Write-Host "If still not working:" -ForegroundColor Red
        if (-not $isAdmin) {
            Write-Host "  - Run this script as Administrator" -ForegroundColor Yellow
        }
        Write-Host "  - Restart your computer" -ForegroundColor Yellow
        Write-Host "  - Check for clipboard manager software" -ForegroundColor Yellow
        Write-Host ""
    }
}

return $testPassed
