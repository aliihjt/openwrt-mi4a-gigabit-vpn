# Install OpenWrt — Xiaomi Mi Router 4A Gigabit (v1)

Firmware: OpenWrt 25.12.7 · chip: ramips/mt7621

**The exact flashing method lives on the official wiki. Follow it as the source of
truth. This checklist is the wrapper around it — preparation, safety, and what to do if
it goes wrong. Do not use random third-party guides; the method differs by hardware
version and a wrong step bricks the router.**

Official page: <https://openwrt.org/toh/xiaomi/mi_router_4a_gigabit_edition>

---

## The two files

| File | When it's used |
|---|---|
| `...-4a-gigabit-initramfs-kernel.bin` | Booted temporarily to get OpenWrt running in RAM |
| `...-4a-gigabit-squashfs-sysupgrade.bin` | Written to flash — this is the firmware that stays |

Order is always: **boot the initramfs image first → then flash the sysupgrade image from
inside it.** Download and verify both first (see the README).

---

## 0. Before you touch anything

- [ ] Set aside 30–60 minutes with nothing else running on the connection.
- [ ] Connect your computer to the router with an **Ethernet cable** (a LAN port).
      Do not do this over Wi-Fi.
- [ ] Make sure the router stays powered the whole time. **Never unplug it mid-flash.**
- [ ] Confirm the label says **v1** (no "V2"). These files are v1 only.
- [ ] Both `.bin` files are downloaded and their SHA‑256 verified.

## 1. Save what you'll need to re-enter later

OpenWrt wipes all Xiaomi settings. Write these down now:

- [ ] Wi-Fi name (SSID) you want to use
- [ ] Wi-Fi password you want to set
- [ ] Internet type (most home setups: **DHCP** — the router gets its WAN IP
      automatically from the upstream modem)

## 2. Get shell access and flash (follow the wiki)

Do this strictly from the wiki's **Installation** section for this model:

- [ ] Follow the wiki to gain shell/SSH access to the stock firmware.
- [ ] Transfer the **initramfs-kernel** image and boot it, as the wiki describes.
- [ ] Once OpenWrt is running in RAM, flash the **squashfs-sysupgrade** image using
      `sysupgrade` (or the LuCI web interface), exactly as the wiki says.
- [ ] Wait for it to finish and reboot on its own. This can take several minutes and the
      lights will blink. **Leave it alone until it settles.**

> If the wiki's wording on any step is unclear, stop and re-read it — don't guess.

## 3. First boot into OpenWrt

- [ ] Browse to **http://192.168.1.1**.
- [ ] Set a strong **root password** immediately.
- [ ] WAN / internet: leave as **DHCP** (default). You should get internet right away.
- [ ] Wi-Fi is **off by default** — turn the radios on and set the SSID and password from
      step 1 so your devices reconnect.
- [ ] Confirm you can browse the internet.

## 4. If something goes wrong

- **Router unreachable / unexpected light pattern:** don't panic, don't keep
  power-cycling. The wiki has a **TFTP recovery** procedure that reflashes over a cable —
  this recovers most failed flashes.
- **TFTP doesn't work (true brick):** recovery needs a USB-to-serial (UART) adapter on
  the board. This is the real-risk scenario — weigh it before starting.
- Either way: save the error and stop before trying more.

## 5. Next: the VPN

Once OpenWrt is up, continue with [VPN-SETUP.md](VPN-SETUP.md):

1. Install the VPN packages (`openvpn-openssl` + `luci-app-openvpn`, or
   `luci-proto-wireguard` if your provider offers WireGuard).
2. Load your provider's config — prefer the **UDP** server over TCP.
3. Add policy routing so only the chosen SSID uses the VPN.
4. Speed-test the VPN on the router.

---

### Reality check before you start

Running a VPN on this router will likely be **slower** (~20–30 Mbps on OpenVPN) than a
direct connection, because the CPU is the limit. It's worth it mainly to cover devices
that can't run a VPN themselves, or if your provider supports WireGuard. If that's not
your goal, flashing may not be worth the brick risk.
