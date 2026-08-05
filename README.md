# DJSpot Node

One installer.

Any node.

Anywhere.

DJSpot Node is an installation and deployment toolkit for Amateur Radio gateway nodes.

Its goal is to provide a simple, repeatable, and safe deployment experience across multiple Linux-based radio node platforms.

Current supported platforms:

- HamVoIP
- AllStarLink 3 (ASL3)

Future platforms:

- SVXLink
- Generic Linux radio nodes

---

## Design Goals

DJSpot Node is designed around several core principles:

- Safe by default
- Never disconnect LAN management access
- Modular architecture
- Distribution independent
- Suitable for unattended deployment
- Portable node friendly

---
## Installation

Clone the repository:

```bash
cd ~
git clone https://github.com/GabeHC/DJSpot-Node.git
cd DJSpot-Node
```

Edit the example configuration:

```bash
nano examples/djspot-setup.conf
```

Set at least:

```text
ENABLE_PPPOE=yes
PPPOE_USERNAME="your-username"
PPPOE_PASSWORD="your-password"

# Optional
PPPOE_INTERFACE=eth0|wlan0
PPPOE_DEFAULT_ROUTE=yes
```

Install:

```bash
chmod +x install.sh
sudo ./install.sh
```

Start PPPoE immediately (or reboot):

```bash
sudo systemctl start djspot-pppoe
```

Verify:

```bash
ip addr show ppp0
ip route
curl ifconfig.me
```

If `PPPOE_DEFAULT_ROUTE=yes` is enabled, the default route should automatically switch to `ppp0`.

---
## Current Features

- Automatic platform detection
- Ethernet support
- Wi-Fi support
- Optional PPPoE over Ethernet or Wi-Fi
- Automatic public route switching
- Cloudflare DDNS integration
- Automatic routing
- Safe LAN management preservation
- Modular installation framework

---

## Portable Node Mode

A portable node automatically behaves differently depending on where it is connected.

### Home

When connected to the configured home network:

- Wi-Fi connects automatically
- PPPoE starts automatically (if configured)
- Cloudflare DDNS updates automatically
- The node receives its own public IPv4
- Normal Internet traffic uses the PPPoE connection

### Away

When connected to another Wi-Fi network or a mobile hotspot:

- PPPoE is disabled automatically
- Existing Internet connection is used
- No configuration changes are required
- The node remains fully operational

This allows the same radio node to operate seamlessly both at home and while traveling.

---

## PPPoE Requirements

The PPPoE feature is **not intended for every ISP**.

It requires an Internet Service Provider that permits multiple simultaneous PPPoE sessions on the same subscriber account.

For example, Chunghwa Telecom (CHT HiNet) business fiber services in Taiwan can provide multiple dynamic public IPv4 addresses using separate PPPoE sessions.

If your ISP allows only a single PPPoE session or provides only NAT/private addressing, this feature cannot be used.

PPPoE has been validated on:

- HamVoIP (Arch Linux ARM)
- AllStarLink 3 (Debian 12)

using Chunghwa Telecom (HiNet) multi-session PPPoE.

---

## PPPoE Configuration

Configure PPPoE in your setup file, typically `/etc/djspot/djspot-setup.conf`.

Required settings:

- `ENABLE_PPPOE=yes`
- `PPPOE_USERNAME="your-pppoe-username"`
- `PPPOE_PASSWORD="your-pppoe-password"`

Optional interface selection:

- `PPPOE_INTERFACE=eth0|wlan0`
- The value can be a single interface or a `|`-separated preference list.
- If `PPPOE_INTERFACE` is set, DJSpot uses the first interface in the list that exists.
- If `PPPOE_INTERFACE` is not set, DJSpot auto-detects in this order:
	- current default-route interface
	- Ethernet interface with carrier
	- Wi-Fi interface with carrier
	- first available non-loopback interface

Routing behavior:

- `PPPOE_DEFAULT_ROUTE=yes` (default)
- With the default, PPPoE automatically installs/replaces the default route to `ppp0` when connected.
- Set `PPPOE_DEFAULT_ROUTE=no` to keep the existing default route.

Service behavior:

- DJSpot installs and enables a systemd service (`djspot-pppoe.service`) for PPPoE.
- No `networkd-dispatcher` dependency is required.

---

## Documentation

Project planning and future development are maintained in:

- ROADMAP.md

---

## License

MIT License

Copyright (c) 2026 Gabriel Huang (BV5DJ)