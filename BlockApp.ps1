# Script to block internet access for a program via Windows Firewall
# Run as Administrator!

param(
    [string]$AppPath = $null
)

function Show-Menu {
    Write-Host "`n=== Block Program Internet Access ===" -ForegroundColor Cyan
    Write-Host "This script will create Inbound and Outbound blocking rules." -ForegroundColor Yellow
    Write-Host "Enter 'quit' to exit the script." -ForegroundColor Gray
}

function Get-ValidPath {
    param([string]$InitialPath)
    
    if (-not [string]::IsNullOrEmpty($InitialPath) -and (Test-Path $InitialPath)) {
        return $InitialPath
    }
    
    do {
        $path = Read-Host "Enter full path to the .exe file (e.g., C:\Program Files\App\app.exe)"
        if ($path -eq 'quit') {
            return $null
        }
        if (-not (Test-Path $path)) {
            Write-Host "❌ File not found! Check the path and try again." -ForegroundColor Red
            continue
        }
        
        # If it's a shortcut (.lnk), resolve it to the target .exe
        if ($path -like "*.lnk") {
            try {
                $shell = New-Object -ComObject WScript.Shell
                $shortcut = $shell.CreateShortcut($path)
                $targetPath = $shortcut.TargetPath
                
                if ([string]::IsNullOrEmpty($targetPath) -or -not (Test-Path $targetPath)) {
                    Write-Host "❌ Shortcut target not found! Enter the .exe path directly." -ForegroundColor Red
                    continue
                }
                
                Write-Host "🔗 Shortcut resolved to: $targetPath" -ForegroundColor Green
                $path = $targetPath
                break
            } catch {
                Write-Host "❌ Could not resolve shortcut: $($_.Exception.Message)" -ForegroundColor Red
                continue
            }
        } else {
            break
        }
    } while ($true)
    
    return $path
}

function Block-Program {
    param([string]$AppPath)
    
    # Extract program name for the rule (without path)
    $programName = Split-Path $AppPath -Leaf
    $ruleName = "Block_$programName"

    Write-Host "`n📁 Detected program: $programName" -ForegroundColor Green
    Write-Host "🔒 Will create rules: $ruleName (Inbound/Outbound)" -ForegroundColor Green

    # Show preview and request confirmation
    Write-Host "`nConfirm: Block internet access for '$programName'?" -ForegroundColor Cyan
    $confirm = Read-Host "Enter Y to confirm, N to cancel, or Q to quit (Y/N/Q)"

    if ($confirm -eq 'Q' -or $confirm -eq 'q') {
        return 'quit'
    }
    
    if ($confirm -ne 'Y' -and $confirm -ne 'y') {
        Write-Host "Cancelled." -ForegroundColor Yellow
        return 'continue'
    }

    # Create Outbound traffic rule
    try {
        New-NetFirewallRule -DisplayName "$ruleName (Outbound)" -Direction Outbound -Program $AppPath -Action Block -Profile Any -ErrorAction Stop
        Write-Host "✅ Outbound rule created!" -ForegroundColor Green
    } catch {
        Write-Host "❌ Error creating Outbound rule: $($_.Exception.Message)" -ForegroundColor Red
    }

    # Create Inbound traffic rule
    try {
        New-NetFirewallRule -DisplayName "$ruleName (Inbound)" -Direction Inbound -Program $AppPath -Action Block -Profile Any -ErrorAction Stop
        Write-Host "✅ Inbound rule created!" -ForegroundColor Green
    } catch {
        Write-Host "❌ Error creating Inbound rule: $($_.Exception.Message)" -ForegroundColor Red
    }

    Write-Host "`n🎉 Done! Program '$programName' is now blocked from internet access." -ForegroundColor Green
    Write-Host "📋 Check rules: firewall.cpl → Advanced Settings" -ForegroundColor Cyan
    Write-Host "🗑️ Delete rules: Remove-NetFirewallRule -DisplayName '$ruleName*'" -ForegroundColor Yellow
    
    return 'continue'
}

# Main loop
$continue = $true

# Handle initial path from parameter
if (-not [string]::IsNullOrEmpty($AppPath)) {
    if (Test-Path $AppPath) {
        $result = Block-Program -AppPath $AppPath
        if ($result -eq 'quit') {
            $continue = $false
        }
    } else {
        Write-Host "❌ Initial path not found: $AppPath" -ForegroundColor Red
    }
}

while ($continue) {
    Show-Menu
    
    $path = Get-ValidPath -InitialPath ""
    
    if ($null -eq $path) {
        $continue = $false
        break
    }
    
    $result = Block-Program -AppPath $path
    
    if ($result -eq 'quit') {
        $continue = $false
    }
}

Write-Host "`n👋 Exiting script. Goodbye!" -ForegroundColor Cyan
