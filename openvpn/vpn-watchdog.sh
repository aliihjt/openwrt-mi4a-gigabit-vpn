#!/bin/sh
# OpenVPN failover + self-healing watchdog for OpenWrt.
#
# Fails over between two VPN accounts when the active one cannot connect, and
# recovers automatically if it ever lands on a dead account.
#
#   Primary = account A (userpass.A.txt)
#   Backup  = account B (userpass.B.txt)
#
# The active credentials file (userpass.txt) is whichever account is current;
# the OpenVPN client config points its `auth-user-pass` at that file.
#
# Install: copy to /etc/openvpn/vpn-watchdog.sh, `chmod +x`, and run from cron,
# e.g.  */2 * * * * /etc/openvpn/vpn-watchdog.sh
#
# Adjust TABLE and SRC below to match your split-tunnel setup (see VPN-SETUP.md).

TABLE=101            # routing table that holds the VPN default route
SRC=10.5.0.1         # an address that is routed into TABLE (the VPN bridge IP)

LOCK=/tmp/vpn-watchdog.lock
[ -f "$LOCK" ] && exit 0
touch "$LOCK"
trap 'rm -f "$LOCK"' EXIT

cd /etc/openvpn || exit 0
STRIKE=/tmp/vpn-watchdog.strike

# Health probe: the tunnel is healthy only if the VPN routing table has a live
# default route via tun0 AND the internet is reachable through it.
#
# A bare ping is NOT enough on its own: when the tunnel is down, the VPN table is
# empty and traffic from $SRC falls back to the WAN, so the ping would still
# succeed and mask a dead tunnel (this can otherwise strand the router on an
# account that never authenticates). Requiring the tun0 default route first
# closes that gap, so a dead account fails the probe and we fail over.
ok=0
if ip route show table "$TABLE" 2>/dev/null | grep -q "dev tun0"; then
    for i in 1 2 3; do
        if ping -c1 -W4 -I "$SRC" 1.1.1.1 >/dev/null 2>&1; then
            ok=1
            break
        fi
        sleep 2
    done
fi

if [ "$ok" = "1" ]; then
    rm -f "$STRIKE"          # healthy, reset strikes
    exit 0
fi

# unhealthy: count consecutive failures, switch only after 2 in a row
n=$(cat "$STRIKE" 2>/dev/null || echo 0)
n=$((n + 1))
echo "$n" > "$STRIKE"
[ "$n" -lt 2 ] && exit 0

# switch to the other account
cur=$(cat current_account 2>/dev/null || echo A)
if [ "$cur" = "A" ]; then
    cp userpass.B.txt userpass.txt
    echo B > current_account
    newacct="B"
else
    cp userpass.A.txt userpass.txt
    echo A > current_account
    newacct="A"
fi
chmod 600 userpass.txt
rm -f "$STRIKE"
logger -t vpn-watchdog "VPN unreachable; switched to account $newacct; restarting openvpn"
/etc/init.d/openvpn restart
exit 0
