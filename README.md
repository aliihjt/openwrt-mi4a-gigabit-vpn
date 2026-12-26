# OpenWrt on the Xiaomi Mi Router 4A Gigabit (v1) — US VPN router

Turn a cheap **Xiaomi Mi Router 4A Gigabit Edition (v1)** into an OpenWrt router that
sends selected devices out through an **OpenVPN tunnel**, while the rest of the LAN
uses the normal internet — with an automatic **failover watchdog** that keeps the
tunnel up.

<a href="https://nowpayments.io/donation/aliihjt"><img src="https://img.shields.io/badge/Donate_with-crypto-F7931A?style=for-the-badge&logo=bitcoin&logoColor=white" alt="Donate with crypto" height="35"></a>

- **Device:** Xiaomi Mi Router 4A Gigabit Edition, **v1** (MediaTek MT7621, ramips/mt7621)
- **Firmware:** OpenWrt 25.12.7
- **Pattern:** policy-routed *split tunnel* — one Wi-Fi SSID goes through the VPN, the
  rest of the network does not
- **Resilience:** a cron watchdog that fails over between VPN accounts and recovers a
  dead tunnel automatically

> ⚠️ **This repo contains no secrets.** There are no VPN credentials, certificates,
> private keys, or Wi-Fi passwords here — only documentation and **templates** you fill
> in with your own values. See [Security](#security).

---

## What's here

```
.
├── docs/
│   ├── INSTALL.md          # flashing checklist (wraps the official wiki)
│   └── VPN-SETUP.md        # the split-tunnel + watchdog design, explained
├── openvpn/
│   ├── vpn-watchdog.sh     # failover + self-healing watchdog (real, tested)
│   ├── vpnroute.sh.example # route-up hook that builds the policy route
│   └── client.ovpn.example # OpenVPN client template (no keys/creds)
├── etc/
│   ├── network.vpn.snippet   # UCI example: the VPN bridge/interface
│   └── firewall.vpn.snippet  # UCI example: the VPN firewall zone
├── LICENSE
└── README.md
```

The OpenWrt **firmware images are not committed** (they're ~15 MB and belong to the
OpenWrt project). Download them from the official mirror and verify — see below.

---

## Firmware: download & verify

Get the **v1** images (do **not** use the `-v2-` files — wrong hardware bricks the router):

- Mirror: <https://downloads.openwrt.org/releases/25.12.7/targets/ramips/mt7621/>

Files:

| File | Role |
|---|---|
| `openwrt-25.12.7-ramips-mt7621-xiaomi_mi-router-4a-gigabit-initramfs-kernel.bin` | booted in RAM first |
| `openwrt-25.12.7-ramips-mt7621-xiaomi_mi-router-4a-gigabit-squashfs-sysupgrade.bin` | flashed to keep |

Verify the SHA‑256 after downloading:

```
3390c59e59b84b6f2e50ea1c151e82bd1c2818d9c46d521af53c36dc3c99505f  *...-initramfs-kernel.bin
25195526e51bbceb4d8b2d232011e6ce8c76c7298b83d50141a40cea26c53bba  *...-squashfs-sysupgrade.bin
```

```sh
sha256sum openwrt-25.12.7-ramips-mt7621-xiaomi_mi-router-4a-gigabit-*.bin
```

The authoritative, GPG-signed `sha256sums` for the whole release is on the mirror
alongside the images.

---

## Install

Flashing differs by hardware revision and a wrong step can brick the router, so the
**official wiki is the source of truth**:

- <https://openwrt.org/toh/xiaomi/mi_router_4a_gigabit_edition>

[`docs/INSTALL.md`](docs/INSTALL.md) is a preparation-and-safety checklist that wraps
that procedure (what to back up, cabling, recovery if it goes wrong).

---

## VPN split tunnel + watchdog

The design and all the moving parts are documented in
[`docs/VPN-SETUP.md`](docs/VPN-SETUP.md). In short:

- A dedicated Wi-Fi SSID sits on its own subnet/bridge.
- An `ip rule` sends that subnet to a separate routing table whose default route is the
  VPN `tun` device, so **only that SSID exits through the VPN**.
- `openvpn/vpn-watchdog.sh` runs from cron every couple of minutes. Its health probe
  requires a **live default route via the tunnel** before it considers the link healthy
  — a plain ping isn't enough, because with the tunnel down traffic silently falls back
  to the WAN and masks the outage. If the tunnel is really down it fails over to the
  backup account and restarts OpenVPN, and it will bounce back off a dead account instead
  of stranding on it.

---

## Security

- **Never commit real credentials.** `.gitignore` blocks `userpass*.txt`, `*.key`,
  `*.crt`, `*.pem`, `current_account`, and any `*.ovpn` that isn't a `*.example`.
- The watchdog reads your VPN username/password from local files on the router
  (e.g. `/etc/openvpn/userpass.A.txt`), referenced by the OpenVPN config — those files
  stay on the router and never belong in a repo.
- Set a strong **root password** on OpenWrt immediately after first boot.

---

## License

[MIT](LICENSE). The OpenWrt firmware and the official `sha256sums` are products of the
OpenWrt project and are covered by their own licenses — this repo only links to them.
