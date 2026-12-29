#!/usr/bin/env bash
# Run ON THE VPS HOST (not inside the container) before starting vpn-ui.
# Loads the Linux kernel modules that cannot be loaded/created from a container,
# installs host kernel headers/DKMS for AmneziaWG, and persists IP forwarding +
# loose rp_filter needed by TPROXY/policy routing (all vpn-ui cores).
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "Run as root: sudo bash host-prep.sh" >&2
    exit 1
fi

echo "==> Enabling IP forwarding and loose rp_filter"
cat >/etc/sysctl.d/99-vpn-ui.conf <<'EOF'
net.ipv4.ip_forward=1
net.ipv4.conf.all.rp_filter=2
net.ipv4.conf.default.rp_filter=2
EOF
sysctl --system >/dev/null

echo "==> Loading kernel modules required by vpn-ui (best effort)"
MODULES=(
    ppp_generic
    l2tp_ppp
    nf_conntrack_pptp
    ip_gre
    ppp_mppe
    nf_tproxy_ipv4
    tun
    # Optional / autoloaded by the corresponding protocols
    af_key
    esp4
    xfrm_user
    wireguard
    fou
    nf_conntrack
    xt_TCPMSS
)
for m in "${MODULES[@]}"; do
    if modprobe -nq "$m" 2>/dev/null; then
        modprobe "$m" 2>/dev/null && echo "    loaded: $m" || echo "    skipped: $m"
    else
        echo "    not available on this kernel (optional): $m"
    fi
done

# On Debian/Ubuntu, extra modules (e.g. pppol2tp, nf_tproxy_ipv4 on some kernels)
# may live in the linux-modules-extra package matching the running kernel, and
# AmneziaWG (DKMS) needs the matching kernel headers + build tools on the host.
if command -v apt-get >/dev/null 2>&1; then
    extra="linux-modules-extra-$(uname -r)"
    headers="linux-headers-$(uname -r)"
    echo "==> Ensuring ${extra}, ${headers}, build-essential, dkms"
    DEBIAN_FRONTEND=noninteractive apt-get update -qq
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
        "$extra" "$headers" build-essential dkms \
        || echo "    WARNING: could not install all kernel packages; check your kernel/modules"
    for m in "${MODULES[@]}"; do
        modprobe "$m" 2>/dev/null || true
    done
fi

echo "==> Done. Kernel status:"
sysctl net.ipv4.ip_forward net.ipv4.conf.all.rp_filter
echo "Loaded modules:"
for m in ppp_generic l2tp_ppp nf_conntrack_pptp ip_gre ppp_mppe nf_tproxy_ipv4 tun wireguard; do
    if grep -q "^${m} " /proc/modules; then echo "    OK   $m"; else echo "    MISS $m"; fi
done
