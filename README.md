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

## Current Features

- Automatic platform detection
- Ethernet support
- Wi-Fi support
- Optional PPPoE over Ethernet or Wi-Fi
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

---

## Documentation

Project planning and future development are maintained in:

- ROADMAP.md

---

## License

MIT License

Copyright (c) 2026 Gabriel Huang (BV5DJ)