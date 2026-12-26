# VPN split tunnel + failover watchdog

How the OpenVPN setup on this router works, and how to reproduce it. This is the design
behind the templates in [`../openvpn/`](../openvpn) and [`../etc/`](../etc).

## Goal

- One Wi-Fi SSID (call it the **VPN SSID**) sends all its traffic through an OpenVPN
  tunnel to a remote exit.
- Every other device on the router uses the normal internet (no VPN).
- If the tunnel dies, a watchdog fails over to a second account and self-heals.

## The pieces

### 1. A dedicated subnet for the VPN SSID
The VPN SSID is bridged onto its own device (`br-vpn`) with its own subnet, e.g.
`10.5.0.0/24`, gateway `10.5.0.1`. See [`../etc/network.vpn.snippet`](../etc/network.vpn.snippet).
Keeping it on a separate subnet is what lets us route it independently.

### 2. Policy routing: only that subnet uses the tunnel
Linux can pick a routing table based on the *source* address:

```
ip rule add from 10.5.0.0/24 lookup 101
ip route replace default dev tun0 table 101
```

- Packets **from** `10.5.0.0/24` consult **table 101**, whose default route is the tunnel.
- Everything else uses the main table (normal WAN).

The rule and the table's default route are installed by the **route-up hook**
([`../openvpn/vpnroute.sh.example`](../openvpn/vpnroute.sh.example)) so they always track
the live tunnel. The client config uses `route-nopull` so the server's own pushed routes
don't override this.

### 3. Firewall
A `vpnzone` masquerades the VPN subnet and enables `mtu_fix` (MSS clamping) so large
packets survive the tunnel MTU. See [`../etc/firewall.vpn.snippet`](../etc/firewall.vpn.snippet).

### 4. Credentials
The client config points `auth-user-pass` at `/etc/openvpn/userpass.txt`
(line 1 = username, line 2 = password, `chmod 600`). The watchdog swaps this file to
switch accounts. Keep two accounts on hand:

```
/etc/openvpn/userpass.A.txt   # primary
/etc/openvpn/userpass.B.txt   # backup
/etc/openvpn/userpass.txt     # the active one (a copy of A or B)
/etc/openvpn/current_account  # "A" or "B"
```

None of these belong in version control — `.gitignore` blocks them.

## The watchdog

[`../openvpn/vpn-watchdog.sh`](../openvpn/vpn-watchdog.sh), from cron every 2 minutes:

```
*/2 * * * * /etc/openvpn/vpn-watchdog.sh
```

**The key lesson it encodes:** a naive health check that just pings `1.1.1.1` from the
VPN subnet is *wrong*. When the tunnel is down, table 101 has no default route, so those
packets fall through to the main table and exit via the **WAN** — the ping succeeds and
the watchdog thinks everything is fine. If it had switched to an account that can't
authenticate, it would stay stranded there forever.

So the probe first requires a **live `default ... dev tun0` route in table 101**, and
only then pings through it. That way:

- Tunnel genuinely up  → healthy, do nothing.
- Tunnel down (no `dev tun0` route) → unhealthy, regardless of WAN fallback.

After **two consecutive** failures it swaps `userpass.txt` to the other account, writes
`current_account`, logs via `logger`, and restarts OpenVPN. Because a dead account also
fails the probe, it will bounce back off it instead of stranding — the setup converges on
whichever account actually works.

## Performance note

On the MT7621 CPU, OpenVPN throughput is roughly 20–30 Mbps — the CPU, not the link, is
the ceiling. Enabling software flow offloading helps general routing; DCO (data-channel
offload), where available, helps OpenVPN. WireGuard is significantly faster if your
provider supports it.
