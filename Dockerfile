# syntax=docker/dockerfile:1
#
# Ultra-light vpn-ui image (https://github.com/Sir-MmD/vpn-ui).
#   FROM alpine:latest  ->  apk add minimal prerequisites  ->  download latest
#   official vpn-ui-amd64 release binary (bundles Xray, geo files and all VPN
#   daemons, extracted on first run).
#
# No environment variables are required: default panel login is admin / admin,
# port 2053, path /panel, database in /data (like bigbugcc/3x-ui).
# Run with --privileged (and --network=host on a Linux VPS), or as a privileged
# /container on MikroTik RouterOS 7 with a veth on the containers bridge.
# Only amd64 is published upstream.

FROM debian:12-slim AS glibc

FROM alpine:latest

ARG VPNUI_VERSION=latest
ARG VPNUI_SHA256=""
ARG TARGETARCH=amd64

ENV TZ=Asia/Tehran \
    LD_LIBRARY_PATH=/lib \
    VPNUI_BIN=/opt/vpn-ui/vpn-ui-amd64 \
    VPNUI_DB_FOLDER=/data \
    VPNUI_LOG_FOLDER=/data/log \
    VPNUI_BIN_FOLDER=/opt/vpn-ui/bin \
    VPNUI_ADMIN_USER=admin \
    VPNUI_ADMIN_PASS=admin \
    VPNUI_PORT=2053 \
    VPNUI_WEB_PATH=panel

# Minimal glibc ABI (2.9 MB) for the official CGO-linked vpn-ui-amd64 binary.
# gcompat alone fails with "fcntl64: symbol not found"; Alpine's own musl tools
# use their native ld-musl interpreter and are unaffected by these files.
COPY --from=glibc /lib/x86_64-linux-gnu/libc.so.6 /lib/libc.so.6
COPY --from=glibc /lib/x86_64-linux-gnu/libresolv.so.2 /lib/libresolv.so.2
COPY --from=glibc /lib/x86_64-linux-gnu/libm.so.6 /lib/libm.so.6
COPY --from=glibc /lib/x86_64-linux-gnu/libpthread.so.0 /lib/libpthread.so.0
COPY --from=glibc /lib/x86_64-linux-gnu/libdl.so.2 /lib/libdl.so.2
COPY --from=glibc /lib/x86_64-linux-gnu/librt.so.1 /lib/librt.so.1
COPY --from=glibc /lib/x86_64-linux-gnu/libnsl.so.1 /lib/libnsl.so.1
COPY --from=glibc /lib/x86_64-linux-gnu/libnss_dns.so.2 /lib/libnss_dns.so.2
COPY --from=glibc /lib/x86_64-linux-gnu/libnss_files.so.2 /lib/libnss_files.so.2
COPY --from=glibc /lib64/ld-linux-x86-64.so.2 /lib64/ld-linux-x86-64.so.2
COPY --from=glibc /etc/nsswitch.conf /etc/nsswitch.conf

# Only the small host tools vpn-ui uses (~35 MB): network/firewall CLI, TUN/PPP
# helpers and TLS/cron utilities. All major VPN daemons (openvpn, ocserv,
# xl2tpd, pptpd, accel-ppp, strongswan/libreswan, telemt, ...) are bundled
# inside the vpn-ui binary and extracted at first start.
RUN apk add --no-cache \
        bash \
        ca-certificates \
        curl \
        wget \
        openssl \
        tzdata \
        libgcc \
        libstdc++ \
        zlib \
        nftables \
        iptables \
        ip6tables \
        iproute2 \
        kmod \
        procps \
        psmisc \
        coreutils \
        findutils \
        grep \
        sed \
        cronie \
        socat \
        net-tools \
        ppp \
        ppp-pppoe \
        xl2tpd \
        openvpn \
        wireguard-tools

RUN if [ -n "${TARGETARCH}" ] && [ "${TARGETARCH}" != "amd64" ]; then \
        echo "ERROR: Sir-MmD/vpn-ui publishes only an amd64 binary; got TARGETARCH=${TARGETARCH}" >&2; \
        exit 1; \
    fi

RUN set -eux; \
    mkdir -p "$(dirname "${VPNUI_BIN}")"; \
    if [ "${VPNUI_VERSION}" = "latest" ]; then \
        URL="https://github.com/Sir-MmD/vpn-ui/releases/latest/download/vpn-ui-amd64"; \
    else \
        URL="https://github.com/Sir-MmD/vpn-ui/releases/download/${VPNUI_VERSION}/vpn-ui-amd64"; \
    fi; \
    curl -fL --retry 3 --connect-timeout 30 -o "${VPNUI_BIN}" "${URL}"; \
    if [ -n "${VPNUI_SHA256}" ]; then \
        echo "${VPNUI_SHA256}  ${VPNUI_BIN}" | sha256sum -c -; \
    fi; \
    chmod 0755 "${VPNUI_BIN}"; \
    "${VPNUI_BIN}" -v

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod 0755 /usr/local/bin/entrypoint.sh \
    && mkdir -p /data/log /opt/vpn-ui/bin /opt/vpn-ui/cert /var/log/vpn-ui

VOLUME ["/data"]

EXPOSE 2053/tcp 2054/tcp 80/tcp 443/tcp 1194/udp 1194/tcp 51820/udp 500/udp 4500/udp 1701/udp 1723/tcp

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
