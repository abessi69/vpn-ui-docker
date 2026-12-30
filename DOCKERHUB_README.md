# abess69/vpn-ui — پنل فوق‌سبک VPN (Ubuntu 24.04) / Ultralight VPN Panel

> **فارسی** | **English** (نسخه انگلیسی در ادامه / English version below)

---

## 🇮🇷 توضیحات (فارسی)

ایمیج **فوق‌سبک** [`vpn-ui`](https://github.com/Sir-MmD/vpn-ui) بر پایه **`ubuntu:24.04`** (فقط بسته‌های ضروری با `--no-install-recommends`) با آخرین باینری رسمی **v1.9.4** (شامل Xray-core و دیمون‌های VPN باندل‌شده). **Ubuntu 24.04 در لیست رسمی تست‌شدهٔ vpn-ui است و glibc بومی دارد** (بدون هشدار distro و بدون لایه سازگاری). حجم فشرده حدود **178 MB** (بازشده ~670 MB)، **amd64**، و **کاملاً بدون نیاز به Environment Variable** است.

> تگ قدیمی Alpine هنوز برای بازگشت به عقب Available است: `abess69/vpn-ui:alpine` (حدود 150 MB فشرده).

### ✨ امکانات و پروتکل‌ها

**پروتکل‌های سرویس VPN (۱۷ سرویس در پنل):**

| دسته | پروتکل‌ها |
| --- | --- |
| Xray-core و تونل‌های مدرن | **Xray** (VLESS، VMess، Trojan، Shadowsocks، Hysteria/Hysteria2، HTTP/SOCKS/Mixed، WireGuard)، **AnyTLS**، **TUIC**، **NaiveProxy** |
| dial-in و تونل‌های کلاسیک | **L2TP/IPsec**، **IPsec**، **PPTP**، **OpenVPN** (TCP/UDP)، **OpenConnect (Cisco/AnyConnect)**، **SSTP**، **IKEv2 (EAP-MSCHAPv2)** |
| تونل کرنلی و پروکسی‌ها | **WireGuard (C)**، **AmneziaWG**، **GRE**، **MTProto Proxy**، **SSH** |
| احراز هویت مرکزی | **RADIUS** (سرور تعبیه‌شده برای L2TP/PPTP/OpenVPN/OpenConnect/SSTP/IKEv2) |

**امکانات پنل:**

- نصب/حذف جداگانه هر Core از بخش **Core Settings** و راه‌اندازی خودکار دیمون‌ها بدون نصب بسته اضافی روی هاست
- مدیریت Inbound و Client، آمار ترافیک لحظه‌ای و تاریخی، محدودیت ترافیک، تاریخ انقضا و خط‌مشی‌های مسیریابی (Routing Rules / Balancers / Basic Routing)
- لینک و فرمت‌های اشتراک (**Subscription**: Clash، V2Ray، Shadowrocket، …) و تنظیمات Subscription Formats
- چند ادمین و **Reseller** با تفکیک دسترسی، احراز هویت دو مرحله‌ای (**2FA**) و **LDAP**
- ربات **Telegram**، اعلان‌ها، **SSL Manager** و گواهی self-signed، **External Traffic**، GeoIP/GeoSite سفارشی
- **Backup / Restore**، بررسی و به‌روزرسانی پنل، لاگ‌ها و تشخیص وضعیت کرنل (`VPNUI_DIAG`)
- باینری واحد شامل Xray 26.x، داده‌های Geo و دیمون‌های باندل‌شده (استخراج خودکار در اولین اجرا)

### 🔑 اطلاعات پیش‌فرض ورود (مهم)

| مورد | مقدار |
| --- | --- |
| پورت پنل | **`2053`** (TCP) |
| آدرس پنل | **`http://<SERVER_IP>:2053/panel/`** |
| نام کاربری | **`admin`** |
| رمز عبور | **`admin`** |
| تنظیمات از پیش تعریف‌شده | نیاز به هیچ `-e` / env ندارد |
| مسیر دیتابیس | `/data/vpn-ui.db` (با ولوم ذخیره شود) |

> ⚠️ **حتماً پس از اولین ورود رمز `admin/admin` را تغییر دهید** و در صورت دسترسی از اینترنت، HTTPS/TLS فعال کنید.

### 🚀 راه‌اندازی سریع (VPS لینوکسی)

پیش‌نیاز: Docker روی لینوکس `x86_64` + باز بودن پورت `2053` در فایروال.

**گزینه ۱ — توصیه‌شده (تمام قابلیت‌های VPN، شبکه هاست):**

```bash
docker pull abess69/vpn-ui:latest

docker run -d --name vpn-ui \
  --privileged --network host \
  -v vpn-ui-data:/data \
  --restart unless-stopped \
  abess69/vpn-ui:latest

docker logs -f vpn-ui
```

سپس باز کنید: `http://<SERVER_IP>:2053/panel/` و با `admin` / `admin` وارد شوید.

**گزینه ۲ — شبکه ایزوله (فقط پنل، بدون `--network host`):**

```bash
docker run -d --name vpn-ui \
  --privileged -p 2053:2053 \
  -v vpn-ui-data:/data \
  --restart unless-stopped \
  abess69/vpn-ui:latest
```

**Docker Compose (`docker-compose.yml`):**

```yaml
services:
  vpn-ui:
    image: abess69/vpn-ui:latest
    container_name: vpn-ui
    privileged: true
    network_mode: host
    restart: unless-stopped
    volumes:
      - vpn-ui-data:/data
      - /lib/modules:/lib/modules:ro
      - /usr/src:/usr/src:ro
volumes:
  vpn-ui-data:
```

```bash
docker compose up -d && docker compose logs -f
```

### 🧩 متغیرهای اختیاری (غیرضروری)

تمام موارد بالا درون ایمیج پیش‌فرض شده‌اند؛ فقط برای شخصی‌سازی از آن‌ها استفاده کنید:

| متغیر | پیش‌فرض | توضیح |
| --- | --- | --- |
| `VPNUI_PORT` | `2053` | پورت پنل (فقط در **اولین** اجرا اعمال می‌شود) |
| `VPNUI_WEB_PATH` | `panel` | مسیر وب پنل (`/panel/`) |
| `VPNUI_ADMIN_USER` | `admin` | نام کاربری ادمین (اولین اجرا) |
| `VPNUI_ADMIN_PASS` | `admin` | رمز ادمین (اولین اجرا) |
| `VPNUI_RANDOM` | `false` | `true` = ساخت تصادفی پورت/یوزر/پسورد/مسیر (در `/data/panel-credentials.txt`) |
| `VPNUI_TLS` | — | `selfsign` = فعال‌سازی HTTPS با گواهی خود امضا |
| `VPNUI_DIAG` | `false` | `true` = چاپ وضعیت کرنل و ماژول‌ها در لاگ |

تغییر رمز پس از نصب:

```bash
docker exec -it vpn-ui /opt/vpn-ui/vpn-ui-amd64 --user admin --pass 'NEW_PASSWORD'
```

### 📦 نصب روی MikroTik RouterOS 7 (`/container`)

RouterOS 7.25+ مستقیم از Docker Hub پول می‌کند (نیازی به آپلود tar نیست):

```routeros
/interface/bridge/add name=containers
/ip/address/add address=10.11.4.1/24 interface=containers

/interface/veth/add name=vpn-ui address=10.11.4.3/24 gateway=10.11.4.1
/interface/bridge/port/add bridge=containers interface=vpn-ui

/container/add name=vpn-ui remote-image=abess69/vpn-ui:latest \
    root-dir=/vpn-ui interface=vpn-ui privileged=yes logging=yes start-on-boot=yes
/container/start vpn-ui

/ip/firewall/nat/add chain=dstnat action=dst-nat protocol=tcp \
    dst-port=2053 to-addresses=10.11.4.3 to-ports=2053
```

آدرس پنل: `http://<ROUTER_PUBLIC_IP>:2053/panel/` — `admin` / `admin`.
اگر پورت `2053` روی-router قبلاً اشغال است (مثلاً `s-ui`)، قبل از `/container/add` یک envlist بسازید:

```routeros
/container/envs/add list=vpn-ui-env key=VPNUI_PORT value=2054
/container/add name=vpn-ui remote-image=abess69/vpn-ui:latest \
    root-dir=/vpn-ui interface=vpn-ui privileged=yes envlists=vpn-ui-env logging=yes
```

وNAT را به پورت `2054` هدایت کنید.

### ⚙️ نکات کرنل و پروتکل‌ها

- کانتینر باید **`--privileged`** باشد تا به `nftables`، TPROXY، policy routing و `/dev/net/tun` دسترسی داشته باشد.
- برای فعال‌سازی **تمام ۱۷ پروتکل** (ویژه WireGuard(C)، AmneziaWG، GRE، L2TP/IPsec) روی **VPS لینوکسی واقعی** اجرا کنید و ماژول‌های کرنل را بارگذاری نمایید (`modprobe wireguard ip_gre l2tp_ppp ...` یا `host-prep.sh`)، سپس در پنل: **Core Settings → Re-run Setup**.
- کرنل MikroTik CHR `5.6.3` فاقد `wireguard` / `ip_gre` / `l2tp_ppp` است و DKMS قابل ساخت نیست؛ بنابراین سه پروتکل WireGuard(C)، AmneziaWG و GRE روی CHR در دسترس نخواهند بود (سایر پروتکل‌ها کار می‌کنند).
- نسخه Ubuntu 24.04 توسط vpn-ui رسماً تست شده است و هشدار «unsupported distro» چاپ نمی‌کند.

### 🛡️ امنیت

1. بلافاصله رمز `admin/admin` را عوض کنید.
2. از `VPNUI_TLS=selfsign` یا Reverse Proxy + گواهی معتبر استفاده کنید.
3. پنل را مستقیماً در معرض اینترنت قرار ندهید (فایروال / محدودسازی IP).

### 🏷️ تگ‌ها

`abess69/vpn-ui:latest` · `abess69/vpn-ui:ubuntu` · `abess69/vpn-ui:v1.9.4` (Ubuntu 24.04) · `abess69/vpn-ui:alpine` (نسخه قبلی / previous Alpine build)

---

## 🇬🇧 Description (English)

An **ultralight** [`vpn-ui`](https://github.com/Sir-MmD/vpn-ui) Docker image based on **`ubuntu:24.04`** (minimal packages via `--no-install-recommends`) with the latest official **v1.9.4** binary (Xray-core + bundled VPN daemons included). **Ubuntu 24.04 is on vpn-ui's officially tested distro list and provides native glibc** (no distro warning, no compatibility shim). Compressed size ≈ **178 MB** (~670 MB uncompressed), **amd64**, and **no environment variables are required** — it works out of the box.

> The previous Alpine build is still available for rollback as `abess69/vpn-ui:alpine` (~150 MB compressed).

### ✨ Features & Supported Protocols

**VPN services (17 in the panel):**

| Category | Protocols |
| --- | --- |
| Xray-core & modern tunnels | **Xray** (VLESS, VMess, Trojan, Shadowsocks, Hysteria/Hysteria2, HTTP/SOCKS/Mixed, WireGuard), **AnyTLS**, **TUIC**, **NaiveProxy** |
| Dial-in & classic tunnels | **L2TP/IPsec**, **IPsec**, **PPTP**, **OpenVPN** (TCP/UDP), **OpenConnect (Cisco/AnyConnect)**, **SSTP**, **IKEv2 (EAP-MSCHAPv2)** |
| Kernel tunnels & proxies | **WireGuard (C)**, **AmneziaWG**, **GRE**, **MTProto Proxy**, **SSH** |
| Central authentication | **RADIUS** (embedded server shared by L2TP/PPTP/OpenVPN/OpenConnect/SSTP/IKEv2) |

**Panel features:**

- Per-core install/uninstall from **Core Settings** and automatic daemon startup — no extra host packages to install
- Inbound & client management, live/historical traffic stats, traffic limits, expiry, routing rules, balancers and basic routing
- **Subscription** links & formats (Clash, V2Ray, Shadowrocket, …) and `Subscription (Formats)` settings
- Multi-admin & **Reseller** support with scoped permissions, **2FA** and **LDAP**
- **Telegram Bot**, notifications, **SSL Manager** & self-signed certs, **External Traffic**, custom GeoIP/GeoSite files
- **Backup / Restore**, panel update check, logs and kernel diagnostics (`VPNUI_DIAG`)
- Single self-contained binary with Xray 26.x, Geo data and bundled VPN daemons (auto-extracted on first run)

### 🔑 Default panel access (important)

| Item | Value |
| --- | --- |
| Panel port | **`2053`** (TCP) |
| Panel URL | **`http://<SERVER_IP>:2053/panel/`** |
| Username | **`admin`** |
| Password | **`admin`** |
| Environment variables | **None needed** |
| Database path | `/data/vpn-ui.db` (mount a volume to persist) |

> ⚠️ **Change the default `admin`/`admin` password right after your first login** and enable TLS if the panel is reachable from the internet.

### 🚀 Quick start (Linux VPS)

Requires Docker on `x86_64` and TCP port `2053` open in your firewall.

**Option 1 — Recommended (host network, full VPN capabilities):**

```bash
docker pull abess69/vpn-ui:latest

docker run -d --name vpn-ui \
  --privileged --network host \
  -v vpn-ui-data:/data \
  --restart unless-stopped \
  abess69/vpn-ui:latest

docker logs -f vpn-ui
```

Open `http://<SERVER_IP>:2053/panel/` and log in with `admin` / `admin`.

**Option 2 — Isolated bridge network (panel only):**

```bash
docker run -d --name vpn-ui \
  --privileged -p 2053:2053 \
  -v vpn-ui-data:/data \
  --restart unless-stopped \
  abess69/vpn-ui:latest
```

**Docker Compose (`docker-compose.yml`):**

```yaml
services:
  vpn-ui:
    image: abess69/vpn-ui:latest
    container_name: vpn-ui
    privileged: true
    network_mode: host
    restart: unless-stopped
    volumes:
      - vpn-ui-data:/data
      - /lib/modules:/lib/modules:ro
      - /usr/src:/usr/src:ro
volumes:
  vpn-ui-data:
```

```bash
docker compose up -d && docker compose logs -f
```

### 🧩 Optional environment variables (not required)

Everything is preconfigured in the image; use these only to customize:

| Variable | Default | Description |
| --- | --- | --- |
| `VPNUI_PORT` | `2053` | Panel port (**first run only**) |
| `VPNUI_WEB_PATH` | `panel` | Web base path (`/panel/`) |
| `VPNUI_ADMIN_USER` | `admin` | Admin username (first run) |
| `VPNUI_ADMIN_PASS` | `admin` | Admin password (first run) |
| `VPNUI_RANDOM` | `false` | `true` = random port/user/password/path (saved to `/data/panel-credentials.txt`) |
| `VPNUI_TLS` | — | `selfsign` = enable HTTPS with a self-signed certificate |
| `VPNUI_DIAG` | `false` | `true` = print kernel/module diagnostics in logs |

Change the password after installation:

```bash
docker exec -it vpn-ui /opt/vpn-ui/vpn-ui-amd64 --user admin --pass 'NEW_PASSWORD'
```

### 📦 MikroTik RouterOS 7 (`/container`)

RouterOS 7.25+ can pull **directly from Docker Hub** (no tar upload needed):

```routeros
/interface/bridge/add name=containers
/ip/address/add address=10.11.4.1/24 interface=containers

/interface/veth/add name=vpn-ui address=10.11.4.3/24 gateway=10.11.4.1
/interface/bridge/port/add bridge=containers interface=vpn-ui

/container/add name=vpn-ui remote-image=abess69/vpn-ui:latest \
    root-dir=/vpn-ui interface=vpn-ui privileged=yes logging=yes start-on-boot=yes
/container/start vpn-ui

/ip/firewall/nat/add chain=dstnat action=dst-nat protocol=tcp \
    dst-port=2053 to-addresses=10.11.4.3 to-ports=2053
```

Panel: `http://<ROUTER_PUBLIC_IP>:2053/panel/` — `admin` / `admin`.
If port `2053` is already taken on the router (e.g. by `s-ui`), set a different port via an envlist before `/container/add`:

```routeros
/container/envs/add list=vpn-ui-env key=VPNUI_PORT value=2054
/container/add name=vpn-ui remote-image=abess69/vpn-ui:latest \
    root-dir=/vpn-ui interface=vpn-ui privileged=yes envlists=vpn-ui-env logging=yes
```

and dst-nat port `2054` accordingly.

### ⚙️ Kernel & protocol notes

- The container needs **`--privileged`** for `nftables`, TPROXY, policy routing and `/dev/net/tun`.
- For **all 17 protocols** (especially WireGuard (C), AmneziaWG, GRE, L2TP/IPsec), run on a **real Linux VPS** with kernel modules loaded (`modprobe wireguard ip_gre l2tp_ppp ...` or `host-prep.sh`), then in the panel go to **Core Settings → Re-run Setup**.
- MikroTik CHR kernel `5.6.3` lacks `wireguard`, `ip_gre` and `l2tp_ppp` and cannot build DKMS modules, so WireGuard (C), AmneziaWG and GRE are unavailable on CHR; other protocols work.
- Ubuntu 24.04 is officially tested by vpn-ui — no «unsupported distro» warning.

### 🛡️ Security

1. Change `admin`/`admin` immediately after first login.
2. Use `VPNUI_TLS=selfsign` or a reverse proxy with a valid certificate.
3. Restrict access to the panel with a firewall / IP allowlist.

### 🏷️ Tags

`abess69/vpn-ui:latest` · `abess69/vpn-ui:ubuntu` · `abess69/vpn-ui:v1.9.4` (Ubuntu 24.04) · `abess69/vpn-ui:alpine` (نسخه قبلی / previous Alpine build)
