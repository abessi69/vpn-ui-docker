# vpn-ui Docker + MikroTik (Client)

ساخت ایمیج داکر از پروژه **[Sir-MmD/vpn-ui](https://github.com/Sir-MmD/vpn-ui)** برای اجرا روی یک **VPS لینوکسی**، و اتصال **MikroTik** به‌عنوان کلاینت VPN.

> **نکته مهم:** پنل vpn-ui نیازمند دسترسی به کرنل لینوکس (nftables/TPROXY، policy routing، `/dev/net/tun`، ماژول‌های PPP/WireGuard/IPsec) است؛ بنابراین کانتینر باید با `--privileged` و `--network=host` روی **VPS** اجرا شود و MikroTik از طریق OpenVPN / WireGuard / IKEv2 به آن متصل شود. اجرا داخل `/container` RouterOS 7 هم با ایمیج فوق‌سبک Ubuntu و `privileged=yes` ممکن است (بخش «اجرا روی MikroTik CHR» را ببینید)، هرچند ماژول‌هایی مانند `wireguard` و `l2tp_ppp` و DKMS/AmneziaWG در کرنل RouterOS موجود نیستند.
>
> فقط باینری **amd64** توسط پروژه منتشر می‌شود، پس VPS و میزبان بیلد باید `x86_64` باشند.
>
> ✅ **ایمیج فوق‌سبک آماده و منتشرشده:** `abess69/vpn-ui:latest` (همچنین `ubuntu` و `v1.9.4`) بر پایه **Ubuntu 24.04** — عمومی، حدود **178 MB** فشرده، بدون نیاز به هیچ env، با لاگین پیش‌فرض `admin`/`admin`، پورت `2053` و مسیر `/panel`. نسخه قبلی Alpine برای بازگشت به عقب با تگ `abess69/vpn-ui:alpine` (150.5 MB) باقی‌مانده است.

## فایل‌ها

| فایل | کاربرد |
| --- | --- |
| `Dockerfile` | بیلد ایمیج **فوق‌سبک** بر پایه `ubuntu:24.04` + حداقل پکیج‌های لازم (`--no-install-recommends`) + آخرین باین رسمی `vpn-ui-amd64` از گیت‌هاب (حدود **178 MB** فشرده برای پوش به Docker Hub / 670 MB بازشده) |
| `entrypoint.sh` | تنظیم خودکار پنل در اولین اجرا (یوزر/پسورد/پورت/مسیر) و سپس اجرای پنل |
| `docker-compose.yml` | اجرا با `privileged` + `network_mode: host` و ولوم `/data` |
| `.env.example` | تنظیمات پنل و نام ایمیج |
| `host-prep.sh` | آماده‌سازی کرنل VPS (ip_forward، بارگذاری ماژول‌ها) — روی **هاست** اجرا می‌شود |
| `.github/workflows/docker-publish.yml` | بیلد و پوش خودکار به Docker Hub |

---

## روش ۱: بیلد و پوش محلی (روی VPS لینوکسی یا WSL با Docker)

```bash
cd vpn-ui-docker

# ایمیج آماده روی Docker Hub (عمومی، بدون نیاز به env):
#   abess69/vpn-ui:latest   (و abess69/vpn-ui:v1.9.4)
docker pull abess69/vpn-ui:latest

# اختیاری: بیلد/پوش نسخه جدیدتر یا شخصی‌سازی‌شده
docker buildx build --platform linux/amd64 \
  --build-arg VPNUI_VERSION=latest \
  -t abess69/vpn-ui:latest .

# ورود و پوش به Docker Hub
docker login
docker push abess69/vpn-ui:latest
```

برای بیلد و پوش مستقیم در یک دستور:

```bash
docker buildx build --platform linux/amd64 --push \
  -t abess69/vpn-ui:latest .
```

### تست محلی (Docker Desktop / WSL2)
برای تست پنل (بدون مانت `/lib/modules` و `/usr/src` مخصوص VPS)، حتی **بدون هیچ `-e`**:

```powershell
docker run -d --name vpn-ui-test --privileged --network=host `
  -v "$env:TEMP\vpn-ui-data:/data" abess69/vpn-ui:ubuntu
docker logs -f vpn-ui-test
```

سپس `http://127.0.0.1:2053/panel/` را باز کنید. توجه: پروتکل‌هایی که به ماژول کرنل هاست واقعی (L2TP/PPTP/IPsec/WireGuard) نیاز دارند فقط داخل WSL2 محدودند؛ برای بهره‌برداری کامل از VPS لینوکسی استفاده کنید.

---

## روش ۲: بیلد و پوش خودکار با GitHub Actions

1. محتویات پوشه `vpn-ui-docker` را به ریشه یک ریپازیتوری جدید در گیت‌هاب آپلود کنید (تا `.github/workflows/docker-publish.yml` شناسایی شود).
2. در **Settings → Secrets and variables → Actions** دو Secret بسازید:
   - `DOCKERHUB_USERNAME`: `abess69`
   - `DOCKERHUB_TOKEN`: Access Token (از Docker Hub → Account Settings → Security)
3. اختیاری: در **Variables** مقدار `DOCKERHUB_IMAGE_NAME` را `vpn-ui` بگذارید (پیش‌فرض `vpn-ui`).
4. برای پوش: یک Tag بزنید (مثلاً `v1.9.4`) یا از تب **Actions → Run workflow** استفاده کنید و نسخه مورد نظر را وارد کنید. با push به `main` فقط بیلد تست می‌شود و پوش انجام نمی‌گیرد.

---

## راه‌اندازی روی VPS

### ۱. پیش‌نیازها
- Debian 12 / Ubuntu 24.04 (تست‌شده توسط پروژه) با کرنل استاندارد
- Docker و docker compose نصب‌شده
- پورت‌های مورد نیاز در فایروال VPS باز باشند (پنل `2053`، OpenVPN `1194/udp`، WireGuard `51820/udp`، IKEv2 `500/udp` و `4500/udp`، L2TP `1701/udp`، PPTP `1723/tcp`)

### ۲. آماده‌سازی کرنل هاست
```bash
sudo bash host-prep.sh
```
این اسکریپت `net.ipv4.ip_forward=1` و `rp_filter=2` را پایدار می‌کند و ماژول‌های `ppp_generic`, `l2tp_ppp`, `nf_conntrack_pptp`, `ip_gre`, `ppp_mppe`, `nf_tproxy_ipv4`, `tun`, `wireguard` و ... را بارگذاری می‌کند.

### ۳. اجرای کانتینر
```bash
cp .env.example .env
# .env را ویرایش کنید (نام ایمیج، یوزر/پسورد پنل، پورت و مسیر)

docker compose pull
docker compose up -d
docker compose logs -f
```

در اولین اجرا، اطلاعات ورود پنل در لاگ چاپ و در `./data/panel-credentials.txt` ذخیره می‌شود:

```
http://<VPS_IP>:2053/panel
Username: admin
Password: admin
```

> **پیش‌فرض کارخانه‌ای ایمیج، `admin` / `admin` است** (هم در `docker run` بدون تنظیمات اضافه و هم با `docker compose`)؛ برای تغییر آن `VPNUI_ADMIN_USER` / `VPNUI_ADMIN_PASS` را تنظیم کنید و حتماً پس از اولین ورود از داخل پنل پسورد را عوض کنید، چون `admin/admin` برای اینترنت ناایمن است.
> اگر `VPNUI_RANDOM=true` بگذارید، پورت، یوزر، پسورد و مسیر وب به‌صورت تصادفی ساخته می‌شوند و در `./data/panel-credentials.txt` ثبت می‌گردند.
> برای HTTPS خودکار با گواهی self-signed: `VPNUI_TLS=selfsign` را در `.env` قرار دهید.

### ۴. فعال‌سازی پروتکل‌ها در پنل
وارد پنل شوید → قسمت **Core Settings / Setup** → پروتکل‌های دلخواه (OpenVPN، WireGuard، IKEv2، L2TP، ...) را نصب کنید و سپس Inbound بسازید و کاربر اضافه کنید.
باینری رسمی، Xray-core و تمام دیمون‌ها را درون خود دارد و در زمان اجرا استخراج می‌کند؛ نیازی به نصب جداگانه دیمون‌ها روی هاست نیست.

> **AmneziaWG:** این پروتکل ماژول کرنل DKMS را روی کرنل هاست کامپایل می‌کند؛ به همین دلیل `/lib/modules` و `/usr/src` هاست به‌صورت read-only به کانتینر مانت شده‌اند و نصب `linux-headers-$(uname -r)` روی VPS لازم است. سایر پروتکل‌ها نیازی به کامپایل ماژول ندارند.

---

## ایمیج فوق‌سبک Ubuntu 24.04 و اجرا روی MikroTik CHR (`/container`)

`Dockerfile` به‌جای نصب سیستم‌عامل کامل و تمام پیش‌نیازها، از **`ubuntu:24.04`** شروع می‌کند، فقط ابزارهای کوچک موردنیاز پنل را با `apt-get install --no-install-recommends` نصب می‌کند (`nftables`, `iptables`, `iproute2`, `kmod`, `procps`, `ppp`, `xl2tpd`, `openvpn`, `wireguard-tools`, `openssl`, `cron`, `socat`, ...) و سپس **آخرین باینری رسمی `vpn-ui-amd64`** را مستقیم از releases گیت‌هاب می‌گیرد. باینری رسمی حدود 330 MB است (شامل Xray، GeoIP/GeoSite و 13 دیمون VPN که در اولین اجرا استخراج می‌شوند). **Ubuntu 24.04 در لیست رسمی تست‌شدهٔ vpn-ui قرار دارد و glibc بومی ارائه می‌دهد**؛ بنابراین برخلاف Alpine نیازی به کپی glibc از Debian یا لایه سازگاری `gcompat` و هشدار «unsupported distro» نیست.

نتیجه: **حدود 178 MB حجم فشرده قابل پوش به Docker Hub** (670 MB روی دیسک بعد از بازشدن)، **بدون نیاز به هیچ Environment Variable**؛ یوزر/پسورد پیش‌فرض `admin`/`admin`، پورت `2053` و مسیر `/panel` است.

```bash
docker build --platform linux/amd64 -t abess69/vpn-ui:ubuntu .
```

### انتقال به RouterOS 7 (`/container`)
RouterOS فقط tar حاصل از `docker save` به فرمت **legacy** را می‌پذیرد (فرمت OCI خام `blobs/...` با خطای `no config found in manifest` رد می‌شود)؛ بنابراین ابتدا ایمیج را با `docker save` و سپس به فرمت `manifest.json` + `<sha>.json` + `<sha>/layer.tar` تبدیل کنید و با SFTP بهRouterOS بفرستید. سپس:

```routeros
# نیازی به env برای یوزر/پسورد نیست (پیش‌فرض admin/admin و پورت 2053)؛
# فقط در صورت تغییر پورت یا فعال‌سازی diagnostics:
/container/envs/add list=vpn-ui-env key=VPNUI_PORT value=2054
/container/envs/add list=vpn-ui-env key=VPNUI_DIAG value=true

/interface/veth/add name=vpn-ui address=10.11.4.3/24 gateway=10.11.4.1
/interface/bridge/port/add bridge=containers interface=vpn-ui

/container/add name=vpn-ui file=vpn-ui-ultralight-legacy.tar root-dir=/vpn-ui-ultralight \
    interface=vpn-ui privileged=yes envlists=vpn-ui-env logging=yes
/container/start vpn-ui
```

نتیجه تست رویRouterOS 7.25.3 (کرنل `5.6.3-64`): `/dev/net/tun`، `ip_forward=1`، `nftables`، `ip rule`، ماژول‌های `tun`, `ppp_generic`, `nf_tproxy_ipv4`, `esp4`, `xfrm_user` در دسترس‌اند و پنل + Xray + 13 دیمون باندل‌شده اجرا می‌شوند (`http://10.11.4.3:2054/panel/` → HTTP 200). ماژول‌های `wireguard` و `l2tp_ppp` و DKMS/AmneziaWG در این کرنل بارگذاری نشده‌اند (محدودیت کرنل RouterOS است، نه ایمیج). با ایمیج Ubuntu 24.04 هشدار «unsupported distro» نیز چاپ نمی‌شود.

> **توصیه برای «همه ۱۷ پروتکل»:** vpn-ui را روی VPS لینوکسی واقعی با `--privileged --network=host` و `host-prep.sh` (و هدرهای کرنل برای AmneziaWG) اجرا کنید و MikroTik را به‌عنوان کلاینت متصل نمایید؛ سه پروتکل WireGuard(C)، AmneziaWG و GRE روی کرنل CHR در دسترس نیستند.

---

## اتصال MikroTik به پنل (کلاینت)

پس از ساخت Inbound و کاربر در پنل، بسته به پروتکل انتخابی:

### الف) OpenVPN (ساده‌ترین گزینه)
فایل `.ovpn` را از پنل دانلود کنید و تنظیماتش (`protocol`, `port`, `cipher`, `auth`, `user/pass`) را در میکروتیک اعمال کنید:

```routeros
/interface/ovpn-client
add name=ovpn-vpn-ui connect-to=<VPS_IP> port=1194 mode=ip protocol=udp \
    user=<PANEL_USER> password=<PANEL_PASS> cipher=aes-256-cbc auth=sha256 \
    verify-certificate=no
```
سپس NAT و مسیریابی:
```routeros
/ip/firewall/nat/add chain=srcnat out-interface=ovpn-vpn-ui action=masquerade
/ip/route/add dst-address=0.0.0.0/0 gateway=ovpn-vpn-ui routing-table=main
```
> برای جلوگیری از قطع شدن دسترسی به خود میکروتیک، بهتر است به‌جای مسیر پیش‌فرض، فقط ترافیک LAN را با mangle/routing-mark به `ovpn-vpn-ui` بفرستید یا IP VPS را از مسیر VPN مستثنا کنید.

### ب) WireGuard
از پنل، کانفیگ WireGuard شامل `Private Key` کلاینت، `Public Key` سرور، `Endpoint` و IP تونل را بگیرید:

```routeros
/interface/wireguard/add name=wg-vpn-ui private-key="<CLIENT_PRIVATE_KEY>" mtu=1420
/ip/address/add address=<CLIENT_TUNNEL_IP>/32 interface=wg-vpn-ui
/interface/wireguard/peers/add interface=wg-vpn-ui \
    public-key="<SERVER_PUBLIC_KEY>" allowed-address=0.0.0.0/0 \
    endpoint-address=<VPS_IP> endpoint-port=51820 persistent-keepalive=25s
/ip/firewall/nat/add chain=srcnat out-interface=wg-vpn-ui action=masquerade
```

### ج) IKEv2 (EAP-MSCHAPv2)
```routeros
/ip/ipsec/proposal/add name=proposal-vpn-ui auth-algorithms=sha256 \
    enc-algorithms=aes-256-cbc lifetime=1h pfs-group=modp2048
/ip/ipsec/peer/add name=peer-vpn-ui address=<VPS_IP> \
    proposal=proposal-vpn-ui exchange-mode=ike2
/ip/ipsec/identity/add peer=peer-vpn-ui type=eap auth-method=eap \
    eap-methods=eap-mschapv2 username=<PANEL_USER> password=<PANEL_PASS>
/ip/ipsec/policy/add peer=peer-vpn-ui tunnel=yes \
    src-address=<LAN_SUBNET> dst-address=0.0.0.0/0 proposal=proposal-vpn-ui
/ip/firewall/nat/add chain=srcnat action=accept place-before=0 src-address=<LAN_SUBNET>
/ip/firewall/nat/add chain=srcnat action=masquerade out-interface=<WAN_INTERFACE>
```

---

## عیب‌یابی

| مشکل | بررسی |
| --- | --- |
| پنل بالا نمی‌آید | `docker compose logs -f vpn-ui` و بررسی `/data/vpn-ui.db` |
| خطای `operation not permitted` در nftables/ip rule | مطمئن شوید `privileged: true` و `network_mode: host` فعال است و `host-prep.sh` اجرا شده |
| WireGuard/L2TP/IPsec کار نمی‌کند | خروجی `host-prep.sh` را چک کنید؛ ماژول‌ها باید روی **هاست** بارگذاری شوند (`lsmod`) |
| فراموشی پسورد پنل | `docker compose exec vpn-ui /opt/vpn-ui/vpn-ui-amd64 --user admin --pass '<NEW_PASS>'` |
| پورت پنل تغییر نکرد | تنظیمات فقط در اولین اجرا اعمال می‌شوند؛ پس از آن از خود پنل یا دستور بالا تغییر دهید |

> **هشدار امنیتی:** `--privileged` + `--network=host` دسترسی کامل به هاست می‌دهد؛ فقط روی VPS اختصاصی و قابل اعتماد اجرا شود و فایروال هاست را حتماً تنظیم کنید.
