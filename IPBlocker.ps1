#requires -version 5.1
<#
IP Blocker
Simple Windows UI for blocking or unblocking remote IP addresses with Windows Firewall.

Run with administrator rights. If launched without elevation, the script relaunches itself
as administrator because firewall rules cannot be changed by a standard user.
#>

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$ErrorActionPreference = 'Stop'
$RulePrefix = 'Codex IP Blocker'
$CreditUrl = 'https://www.facebook.com/ginflorita/'

function Test-IsAdministrator {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Start-Elevated {
    $scriptPath = $PSCommandPath
    if (-not $scriptPath) {
        [System.Windows.Forms.MessageBox]::Show(
            'Please save this script before running it as administrator.',
            'IP Blocker',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Warning
        ) | Out-Null
        exit 1
    }

    $arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$scriptPath`""
    Start-Process -FilePath 'powershell.exe' -ArgumentList $arguments -Verb RunAs
    exit
}

function Convert-ToSafeRuleNamePart {
    param([Parameter(Mandatory)][string]$RemoteAddress)

    return ($RemoteAddress -replace '[^a-zA-Z0-9._-]', '_')
}

function Test-RemoteAddress {
    param([Parameter(Mandatory)][string]$RemoteAddress)

    $RemoteAddress = $RemoteAddress.Trim()
    if ([string]::IsNullOrWhiteSpace($RemoteAddress)) {
        return $false
    }

    if ($RemoteAddress -match '/') {
        $parts = $RemoteAddress.Split('/')
        if ($parts.Count -ne 2) {
            return $false
        }

        $ip = $null
        if (-not [System.Net.IPAddress]::TryParse($parts[0], [ref]$ip)) {
            return $false
        }

        $prefix = 0
        if (-not [int]::TryParse($parts[1], [ref]$prefix)) {
            return $false
        }

        if ($ip.AddressFamily -eq [System.Net.Sockets.AddressFamily]::InterNetwork) {
            return ($prefix -ge 0 -and $prefix -le 32)
        }

        if ($ip.AddressFamily -eq [System.Net.Sockets.AddressFamily]::InterNetworkV6) {
            return ($prefix -ge 0 -and $prefix -le 128)
        }

        return $false
    }

    $parsedAddress = $null
    return [System.Net.IPAddress]::TryParse($RemoteAddress, [ref]$parsedAddress)
}

function Get-RuleName {
    param(
        [Parameter(Mandatory)][string]$RemoteAddress,
        [Parameter(Mandatory)][ValidateSet('Inbound', 'Outbound')][string]$Direction
    )

    $safeAddress = Convert-ToSafeRuleNamePart -RemoteAddress $RemoteAddress
    return "$RulePrefix - $Direction - $safeAddress"
}

function Get-BlockedIpRules {
    $rules = Get-NetFirewallRule -ErrorAction SilentlyContinue |
        Where-Object { $_.DisplayName -like "$RulePrefix - *" }

    foreach ($rule in $rules) {
        $addressFilter = $rule | Get-NetFirewallAddressFilter
        [PSCustomObject]@{
            DisplayName   = $rule.DisplayName
            Enabled       = $rule.Enabled
            Direction     = $rule.Direction
            Action        = $rule.Action
            RemoteAddress = ($addressFilter.RemoteAddress -join ', ')
        }
    }
}

function Get-BlockedAddresses {
    Get-BlockedIpRules |
        Where-Object { $_.Action -eq 'Block' } |
        Select-Object -ExpandProperty RemoteAddress -Unique |
        Sort-Object
}

function Block-RemoteAddress {
    param([Parameter(Mandatory)][string]$RemoteAddress)

    $RemoteAddress = $RemoteAddress.Trim()
    if (-not (Test-RemoteAddress -RemoteAddress $RemoteAddress)) {
        throw 'Enter a valid IP address or CIDR range, for example 192.168.100.1 or 192.168.100.0/24.'
    }

    foreach ($direction in @('Outbound', 'Inbound')) {
        $ruleName = Get-RuleName -RemoteAddress $RemoteAddress -Direction $direction
        $existingRule = Get-NetFirewallRule -DisplayName $ruleName -ErrorAction SilentlyContinue

        if ($existingRule) {
            Set-NetFirewallRule -DisplayName $ruleName -Enabled True -Action Block -Direction $direction
            $existingRule | Get-NetFirewallAddressFilter | Set-NetFirewallAddressFilter -RemoteAddress $RemoteAddress
        } else {
            New-NetFirewallRule `
                -DisplayName $ruleName `
                -Direction $direction `
                -Action Block `
                -RemoteAddress $RemoteAddress `
                -Profile Any `
                -Enabled True `
                -Description "Blocks traffic to or from $RemoteAddress. Created by IPBlocker.ps1." |
                Out-Null
        }
    }
}

function Unblock-RemoteAddress {
    param([Parameter(Mandatory)][string]$RemoteAddress)

    $RemoteAddress = $RemoteAddress.Trim()
    if (-not (Test-RemoteAddress -RemoteAddress $RemoteAddress)) {
        throw 'Select or enter a valid blocked IP address or CIDR range.'
    }

    $removed = 0
    foreach ($direction in @('Outbound', 'Inbound')) {
        $ruleName = Get-RuleName -RemoteAddress $RemoteAddress -Direction $direction
        $rules = Get-NetFirewallRule -DisplayName $ruleName -ErrorAction SilentlyContinue
        foreach ($rule in $rules) {
            Remove-NetFirewallRule -Name $rule.Name
            $removed++
        }
    }

    if ($removed -eq 0) {
        throw "No firewall rule was found for $RemoteAddress."
    }
}

function Show-Message {
    param(
        [Parameter(Mandatory)][string]$Message,
        [string]$Title = 'IP Blocker',
        [System.Windows.Forms.MessageBoxIcon]$Icon = [System.Windows.Forms.MessageBoxIcon]::Information
    )

    [System.Windows.Forms.MessageBox]::Show(
        $Message,
        $Title,
        [System.Windows.Forms.MessageBoxButtons]::OK,
        $Icon
    ) | Out-Null
}

if (-not (Test-IsAdministrator)) {
    Start-Elevated
}

$form = New-Object System.Windows.Forms.Form
$form.Text = 'IP Blocker'
$form.StartPosition = 'CenterScreen'
$form.Size = New-Object System.Drawing.Size(560, 510)
$form.MinimumSize = New-Object System.Drawing.Size(500, 460)
$form.Font = New-Object System.Drawing.Font('Segoe UI', 10)

$titleLabel = New-Object System.Windows.Forms.Label
$titleLabel.Text = 'Block or unblock an IP address on this PC'
$titleLabel.AutoSize = $true
$titleLabel.Font = New-Object System.Drawing.Font('Segoe UI', 13, [System.Drawing.FontStyle]::Bold)
$titleLabel.Location = New-Object System.Drawing.Point(18, 16)
$form.Controls.Add($titleLabel)

$hintLabel = New-Object System.Windows.Forms.Label
$hintLabel.Text = 'This creates Windows Firewall deny rules. Use a single IP or CIDR range.'
$hintLabel.AutoSize = $true
$hintLabel.Location = New-Object System.Drawing.Point(20, 47)
$form.Controls.Add($hintLabel)

$ipLabel = New-Object System.Windows.Forms.Label
$ipLabel.Text = 'IP address'
$ipLabel.AutoSize = $true
$ipLabel.Location = New-Object System.Drawing.Point(20, 86)
$form.Controls.Add($ipLabel)

$ipTextBox = New-Object System.Windows.Forms.TextBox
$ipTextBox.Location = New-Object System.Drawing.Point(20, 112)
$ipTextBox.Size = New-Object System.Drawing.Size(340, 28)
$ipTextBox.Anchor = 'Top,Left,Right'
$form.Controls.Add($ipTextBox)

$toolTip = New-Object System.Windows.Forms.ToolTip
$toolTip.AutoPopDelay = 10000
$toolTip.InitialDelay = 400
$toolTip.ReshowDelay = 150
$toolTip.ShowAlways = $true
$ipExampleToolTip = "Examples:`nIP: 192.168.100.1`nCIDR: 192.168.100.0/24"
$toolTip.SetToolTip($ipTextBox, $ipExampleToolTip)
$toolTip.SetToolTip($ipLabel, $ipExampleToolTip)
$toolTip.SetToolTip($hintLabel, $ipExampleToolTip)

$blockButton = New-Object System.Windows.Forms.Button
$blockButton.Text = 'Block'
$blockButton.Location = New-Object System.Drawing.Point(382, 110)
$blockButton.Size = New-Object System.Drawing.Size(70, 32)
$blockButton.Anchor = 'Top,Right'
$form.Controls.Add($blockButton)

$unblockButton = New-Object System.Windows.Forms.Button
$unblockButton.Text = 'Unblock'
$unblockButton.Location = New-Object System.Drawing.Point(462, 110)
$unblockButton.Size = New-Object System.Drawing.Size(82, 32)
$unblockButton.Anchor = 'Top,Right'
$form.Controls.Add($unblockButton)

$listLabel = New-Object System.Windows.Forms.Label
$listLabel.Text = 'Blocked IPs and ranges'
$listLabel.AutoSize = $true
$listLabel.Location = New-Object System.Drawing.Point(20, 162)
$form.Controls.Add($listLabel)

$blockedList = New-Object System.Windows.Forms.ListBox
$blockedList.Location = New-Object System.Drawing.Point(20, 188)
$blockedList.Size = New-Object System.Drawing.Size(524, 155)
$blockedList.Anchor = 'Top,Bottom,Left,Right'
$form.Controls.Add($blockedList)

$refreshButton = New-Object System.Windows.Forms.Button
$refreshButton.Text = 'Refresh'
$refreshButton.Location = New-Object System.Drawing.Point(455, 158)
$refreshButton.Size = New-Object System.Drawing.Size(89, 28)
$refreshButton.Anchor = 'Top,Right'
$form.Controls.Add($refreshButton)

$statusLabel = New-Object System.Windows.Forms.Label
$statusLabel.Text = 'Ready'
$statusLabel.AutoSize = $false
$statusLabel.Location = New-Object System.Drawing.Point(20, 365)
$statusLabel.Size = New-Object System.Drawing.Size(524, 24)
$statusLabel.Anchor = 'Bottom,Left,Right'
$form.Controls.Add($statusLabel)

$descriptionLabel = New-Object System.Windows.Forms.Label
$descriptionLabel.Text = "What: Blocks the entered IP address on this PC only.`nHow: Creates Windows Firewall deny rules for inbound and outbound traffic.`nWhy: Useful when you do not have a router or router access to block that IP for everyone."
$descriptionLabel.AutoSize = $false
$descriptionLabel.Location = New-Object System.Drawing.Point(20, 350)
$descriptionLabel.Size = New-Object System.Drawing.Size(524, 72)
$descriptionLabel.Anchor = 'Bottom,Left,Right'
$descriptionLabel.ForeColor = [System.Drawing.Color]::FromArgb(70, 70, 70)
$form.Controls.Add($descriptionLabel)

$footerLink = New-Object System.Windows.Forms.LinkLabel
$footerLink.Text = 'by ginflorita'
$footerLink.AutoSize = $true
$footerLink.Location = New-Object System.Drawing.Point(20, 365)
$footerLink.Anchor = 'Bottom,Left'
$footerLink.Links.Add(3, 10, $CreditUrl) | Out-Null
$footerLink.Add_LinkClicked({
    param($sender, $eventArgs)
    Start-Process $eventArgs.Link.LinkData
})
$form.Controls.Add($footerLink)

function Update-Layout {
    $clientWidth = $form.ClientSize.Width
    $clientHeight = $form.ClientSize.Height

    $unblockButton.Left = $clientWidth - $unblockButton.Width - 20
    $blockButton.Left = $unblockButton.Left - $blockButton.Width - 10
    $ipTextBox.Width = [Math]::Max(160, $blockButton.Left - $ipTextBox.Left - 16)

    $refreshButton.Left = $clientWidth - $refreshButton.Width - 20
    $blockedList.Width = [Math]::Max(260, $clientWidth - 40)
    $descriptionLabel.Width = [Math]::Max(260, $clientWidth - 40)
    $statusLabel.Top = $clientHeight - $statusLabel.Height - 10
    $footerLink.Top = $statusLabel.Top
    $statusLabel.Left = $footerLink.Right + 16
    $statusLabel.Width = [Math]::Max(160, $clientWidth - $statusLabel.Left - 20)
    $descriptionLabel.Top = $statusLabel.Top - $descriptionLabel.Height - 10
    $blockedList.Height = [Math]::Max(90, $descriptionLabel.Top - $blockedList.Top - 10)
}

function Update-BlockedList {
    $blockedList.Items.Clear()
    $addresses = @(Get-BlockedAddresses)

    foreach ($address in $addresses) {
        [void]$blockedList.Items.Add($address)
    }

    $statusLabel.Text = "Loaded $($addresses.Count) blocked address item(s)."
}

function Get-SelectedOrEnteredAddress {
    if ($blockedList.SelectedItem) {
        return [string]$blockedList.SelectedItem
    }

    return $ipTextBox.Text.Trim()
}

$blockedList.Add_SelectedIndexChanged({
    if ($blockedList.SelectedItem) {
        $ipTextBox.Text = [string]$blockedList.SelectedItem
    }
})

$blockButton.Add_Click({
    try {
        $address = $ipTextBox.Text.Trim()
        Block-RemoteAddress -RemoteAddress $address
        Update-BlockedList
        $statusLabel.Text = "Blocked $address."
        Show-Message -Message "Blocked $address on this PC."
    } catch {
        Show-Message -Message $_.Exception.Message -Icon ([System.Windows.Forms.MessageBoxIcon]::Error)
    }
})

$unblockButton.Add_Click({
    try {
        $address = Get-SelectedOrEnteredAddress
        Unblock-RemoteAddress -RemoteAddress $address
        Update-BlockedList
        $statusLabel.Text = "Unblocked $address."
        Show-Message -Message "Unblocked $address on this PC."
    } catch {
        Show-Message -Message $_.Exception.Message -Icon ([System.Windows.Forms.MessageBoxIcon]::Error)
    }
})

$refreshButton.Add_Click({
    try {
        Update-BlockedList
    } catch {
        Show-Message -Message $_.Exception.Message -Icon ([System.Windows.Forms.MessageBoxIcon]::Error)
    }
})

$form.Add_Resize({
    Update-Layout
})

$ipTextBox.Add_KeyDown({
    param($sender, $eventArgs)
    if ($eventArgs.KeyCode -eq [System.Windows.Forms.Keys]::Enter) {
        $blockButton.PerformClick()
        $eventArgs.SuppressKeyPress = $true
    }
})

$form.Add_Shown({
    Update-Layout
    $ipTextBox.Focus()
    try {
        Update-BlockedList
    } catch {
        Show-Message -Message $_.Exception.Message -Icon ([System.Windows.Forms.MessageBoxIcon]::Error)
    }
})

[void]$form.ShowDialog()
