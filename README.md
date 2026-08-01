# DJSpot Setup

DJSpot Setup is an installation and configuration toolkit for AllStarLink nodes.

Its goal is to make deploying and maintaining an AllStarLink node as simple as possible by automating common networking and system configuration tasks.

Initially the project targets:

- HamVoIP (Arch Linux ARM)
- AllStarLink 3 (Debian)

Future releases will also support:

- SVXLink
- Generic Linux radio nodes

---

## Design Goals 

- Safe by default
- Never disconnect LAN management access
- Modular architecture
- Reusable across multiple AllStarLink nodes
- Suitable for unattended deployment

---

## Current Features

- Automatic platform detection
- Ethernet and Wi-Fi support
- Optional PPPoE over Ethernet or Wi-Fi
- Cloudflare DDNS integration
- Safe routing that preserves LAN management access
- Modular installation framework

---

## Why PPPoE?

Some Internet Service Providers (ISPs) assign a public IP address only through PPPoE authentication.

This project can establish a PPPoE session on an AllStarLink node while preserving normal LAN connectivity.

A typical use case is:

```
Wi-Fi
        │
        ▼
Home Router (LAN)
        │
        ▼
PPPoE
        │
        ▼
Dedicated Public IPv4
```

This allows an AllStarLink node to remain accessible from the local LAN while using its own public IP address.

---

## ISP Requirements

The PPPoE feature is **not intended for every ISP**.

It requires an ISP that allows multiple simultaneous PPPoE sessions on the same subscriber account.

For example, in Taiwan, Chunghwa Telecom (CHT HiNet) business fiber services that provide multiple dynamic public IPv4 addresses can support this deployment.

If your ISP only permits a single PPPoE session, or only provides NAT/private addressing, this feature cannot be used.

---

## Portable Nodes

Portable nodes can operate in two modes.

### Home

When connected to the configured home network:

- Wi-Fi connects normally
- PPPoE is established automatically
- Cloudflare DDNS is updated
- The node receives its own public IPv4

### Away

When connected to another Wi-Fi network or a mobile hotspot:

- PPPoE is not started
- The node simply uses the existing Internet connection

This allows the same configuration to work both at home and while traveling.

---

## Project Status

Current version:

**Early Development**

This repository is under active development.