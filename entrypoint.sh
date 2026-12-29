#!/usr/bin/env bash
# Entrypoint for the vpn-ui container.
# Configures the panel on first boot, then runs it as PID 1 (the panel's procmgr
# supervises Xray and the bundled VPN daemons directly, so systemd is not needed).
set -euo pipefail

BIN="${VPNUI_BIN:-/opt/vpn-ui/vpn-ui-amd64}"
DATA_DIR="${VPNUI_DB_FOLDER:-/data}"
DB_FILE="${DATA_DIR}/vpn-ui.db"
CRED_FILE="${DATA_DIR}/panel-credentials.txt"

mkdir -p "${DATA_DIR}/log" "${VPNUI_BIN_FOLDER:-/opt/vpn-ui/bin}" /opt/vpn-ui/cert /var/log/vpn-ui

# Optional kernel/runtime diagnostics (set VPNUI_DIAG=true).
if [ "${VPNUI_DIAG:-false}" = "true" ]; then
    echo "==> Kernel: $(uname -a)"
    echo "==> /dev/net/tun: $([ -e /dev/net/tun ] && echo present || echo MISSING)"
    echo "==> /lib/modules: $([ -d /lib/modules ] && echo present || echo MISSING)"
    echo "==> sysctl ip_forward: $(cat /proc/sys/net/ipv4/ip_forward 2>/dev/null || echo unavailable)"
    echo "==> loaded kernel modules: $(wc -l < /proc/modules 2>/dev/null || echo 0)"
    echo "==> nft rules: $(nft list ruleset 2>&1 | head -3 | tr '\n' ' ')"
    echo "==> ip rule: $(ip rule 2>&1 | head -5 | tr '\n' ' ')"
    for m in tun ppp_generic l2tp_ppp nf_tproxy_ipv4 wireguard esp4 xfrm_user; do
        if grep -q "^${m} " /proc/modules 2>/dev/null || [ -d "/sys/module/${m}" ]; then
            echo "    module OK: ${m}"
        else
            echo "    module ABSENT: ${m}"
        fi
    done
fi

# Best-effort host sysctl (works when run with --privileged --network=host).
# The host-prep.sh script should also persist these on the VPS.
sysctl -w net.ipv4.ip_forward=1 >/dev/null 2>&1 || true
sysctl -w net.ipv4.conf.all.rp_filter=2 >/dev/null 2>&1 || true
sysctl -w net.ipv4.conf.default.rp_filter=2 >/dev/null 2>&1 || true

if [ ! -f "${DB_FILE}" ]; then
    if [ "${VPNUI_RANDOM:-false}" = "true" ]; then
        echo "==> First run: generating random panel port, username, password and web path"
        "${BIN}" --random | tee "${CRED_FILE}"
    else
        ADMIN_USER="${VPNUI_ADMIN_USER:-admin}"
        ADMIN_PASS="${VPNUI_ADMIN_PASS:-admin}"
        PANEL_PORT="${VPNUI_PORT:-2053}"
        PANEL_PATH="${VPNUI_WEB_PATH:-panel}"

        echo "==> First run: configuring panel (user=${ADMIN_USER}, port=${PANEL_PORT}, path=/${PANEL_PATH})"
        "${BIN}" --user "${ADMIN_USER}" --pass "${ADMIN_PASS}" \
                 --port "${PANEL_PORT}" --path "${PANEL_PATH}" | tee "${CRED_FILE}"
        {
            echo "  Password: ${ADMIN_PASS}"
            echo "  (change it from the panel after logging in)"
        } | tee -a "${CRED_FILE}"
    fi
else
    echo "==> Existing database found at ${DB_FILE}, keeping current panel settings"
fi

# Optional self-signed HTTPS for the panel (VPNUI_TLS=selfsign).
if [ "${VPNUI_TLS:-}" = "selfsign" ] && [ ! -f "${DATA_DIR}/.selfsign.done" ]; then
    echo "==> Generating self-signed TLS certificate for the panel"
    "${BIN}" cert -selfsign
    touch "${DATA_DIR}/.selfsign.done"
fi

echo "==> Panel credentials are saved in ${CRED_FILE}"
echo "==> Starting vpn-ui"
exec "${BIN}"
