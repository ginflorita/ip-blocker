# IP Blocker

A small Windows UI for blocking and unblocking IP addresses on the current PC.

## How to use

1. Download and run `dist/Ginflorita-IP-Blocker-Setup.exe`.
2. Approve the administrator prompt.
3. Open **Ginflorita IP Blocker** from the desktop or Start Menu.
4. Enter an IP address, for example `192.168.100.1`.
5. Click **Block**.
6. Select an address in the list and click **Unblock** to remove it.

You can also run the portable script version by double-clicking
`IP Blocker App - Powershell.bat`.

The tool creates Windows Firewall block rules for both inbound and outbound traffic.
For preventing employees from opening an internal IP from this PC, the outbound rule is
the important one.

Blocked IPs continue to appear after closing the app or restarting the PC because the
app reads saved Windows Firewall rules each time it opens.

## Supported input

- Single IPv4 address: `192.168.100.1`
- IPv4 CIDR range: `192.168.100.0/24`
- Single IPv6 address
- IPv6 CIDR range

## Tutorial

Watch `TUTORIAL.mp4` for a quick walkthrough.

## Build the installer

Run this from PowerShell:

```powershell
.\Build-Installer.ps1
```

The installer will be created at `dist/Ginflorita-IP-Blocker-Setup.exe`.

## Notes

- Administrator permission is required because Windows Firewall rules are protected.
- The rules are named with the prefix `Codex IP Blocker`.
- Existing rules with the same prefix and IP are reused when blocking again.
- Uninstalling the app does not remove existing firewall block rules. Open the app and
  unblock IPs first if you want to remove the rules.
- Footer credit: https://www.facebook.com/ginflorita/
