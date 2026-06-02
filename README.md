# IP Blocker

A small Windows UI for blocking and unblocking IP addresses on the current PC.

## How to use

1. Double-click `IP Blocker App - Powershell.bat`.
2. Approve the administrator prompt.
3. Enter an IP address, for example `192.168.100.1`.
4. Click **Block**.
5. Select an address in the list and click **Unblock** to remove it.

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

## Notes

- Administrator permission is required because Windows Firewall rules are protected.
- The rules are named with the prefix `Codex IP Blocker`.
- Existing rules with the same prefix and IP are reused when blocking again.
- Footer credit: https://www.facebook.com/ginflorita/
