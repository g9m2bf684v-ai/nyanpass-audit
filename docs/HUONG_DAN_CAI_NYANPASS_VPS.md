# HƯỚNG DẪN CÀI NYANPASS `rel_backend 20261022` TRÊN VPS (bản hoàn chỉnh)

> Tổng hợp từ lần cài thực tế trên Debian, domain `panel.example.com`, Cloudflare bật proxy (đám mây vàng).
> Binary: `rel_backend_20261022` (ELF x86-64, static) — **bản crack license**, không có mã độc nhưng không có update/hỗ trợ.

---

## 0. Kiến trúc & yêu cầu

```
Trình duyệt ──TLS──> Cloudflare (proxy) ──TLS──> Caddy :443 ──HTTP──> rel_backend 127.0.0.1:18888
                                                    │
                                                    └── phục vụ SPA tại /opt/backend/public
```

| Thành phần | Yêu cầu |
|---|---|
| VPS | Linux **amd64/x86_64** (binary không có arm64), Debian 12/13 hoặc Ubuntu 22/24, RAM ≥ 1 GB |
| Domain | Trỏ A record về IP VPS, bật proxy Cloudflare (đám mây vàng) |
| Port | Mở **22, 80, 443** trên firewall VPS + Security Group của nhà cung cấp |
| Phần mềm | `curl unzip chrony caddy sqlite3` |

Kiểm tra nhanh:

```bash
uname -m                 # phải là x86_64
cat /etc/os-release | head -2
```

---

## 1. Chuẩn bị Cloudflare & DNS

1. **DNS**: bản ghi `A` → `panel.example.com` → IP VPS, **Proxied (đám mây vàng)**.
2. **SSL/TLS → Overview**: chọn **Full (strict)** (KHÔNG dùng Flexible — sẽ lặp redirect).
3. **SSL/TLS → Edge Certificates**: bật **Always Use HTTPS**.
4. **Caching → Cache Rules**: tạo rule **Bypass cache** cho `URI Path starts with /api/`.
5. **Speed → Optimization**: tắt **Rocket Loader** (dễ làm hỏng SPA React).
6. Sau khi đổi cấu hình: **Caching → Purge Everything**.

Kiểm tra DNS:

```bash
dig +short panel.example.com     # sẽ ra IP Cloudflare, không phải IP VPS
```

> Đây là điểm đã giúp hệ thống chạy ổn định: Cloudflare đứng trước, TLS + cache được xử lý ở edge, còn Caddy chỉ làm reverse proxy và phục vụ file tĩnh.

---

## 2. Upload & cài trên VPS

### 2.1 Từ máy Mac

```bash
cd /Users/Zhuanz/Documents/nypass

scp rel_backend_20261022 install_nyanpass.sh root@<IP_VPS>:/root/
```

Kiểm tra hash trên VPS (phải khớp bản đã audit):

```bash
sha256sum /root/rel_backend_20261022
# 83154f74699690a8730778adfb30c86c6644091e18a9f0a4591bf92ba963f9f0
```

### 2.2 Chạy script (khuyến nghị)

```bash
ssh root@<IP_VPS>
bash /root/install_nyanpass.sh /root/rel_backend_20261022 panel.example.com
```

Script thực hiện:

1. Cài `curl unzip chrony`, bật đồng bộ giờ.
2. Tạo user hệ thống `nyan` (không shell), thư mục `/opt/backend`.
3. Cài binary, verify SHA-256.
4. Tải `public-*.zip` + `static-*.zip` từ manifest chính thức (bỏ qua zip backend để không đè binary).
5. Tạo `config.yml`.
6. `MIGRATE=1 ADMIN=admin` lần đầu, log ở `/root/nyanpass-init.log`.
7. systemd `nyanpass` (không root, hardening, `TimeoutStopSec=10`).
8. Caddy + TLS + reverse proxy `/api/*`.

### 2.3 Hoặc cài thủ công

```bash
# dependency
apt update && apt install -y curl unzip ca-certificates chrony sqlite3
systemctl enable --now chrony

# user + thư mục
useradd -r -s /usr/sbin/nologin -d /opt/backend nyan
mkdir -p /opt/backend
install -m 0750 -o nyan -g nyan /root/rel_backend_20261022 /opt/backend/rel_backend

# frontend + static (lấy từ manifest chính thức)
cd /tmp
curl -fsSL https://dl.nyafw.com/download/rel_backend_linux_amd64.txt
# tải public-*.zip và static-*.zip tương ứng, ví dụ:
# curl -fsSLO https://dl.nyafw.com/download/zf-20261022/public-<hash>.zip
# curl -fsSLO https://dl.nyafw.com/download/common/static-<hash>.zip
unzip -o public-*.zip -d /opt/backend      # → /opt/backend/public/
unzip -o static-*.zip -d /opt/backend      # → qqwry.dat, zxipv6wry.db

chown -R nyan:nyan /opt/backend
find /opt/backend/public -type d -exec chmod 755 {} +
find /opt/backend/public -type f -exec chmod 644 {} +
```

---

## 3. Cấu hình backend

`/opt/backend/config.yml`:

```yaml
database-path: "sqlite3://data.db"
listen: 127.0.0.1:18888
key: "local-build"
```

Tùy chọn MySQL/Postgres:

```yaml
database-path: "mysql://user:pass@tcp(127.0.0.1:3306)/nyan?charset=utf8mb4&parseTime=True&loc=Local"
```

Khởi tạo DB + admin (chỉ lần đầu):

```bash
cd /opt/backend
runuser -u nyan -- env HOME=/opt/backend MIGRATE=1 ADMIN="admin" ./rel_backend
```

Mật khẩu admin in ra trong `/root/nyanpass-init.log`:

```bash
cat /root/nyanpass-init.log
# dòng sau msg=admin là mật khẩu
```

> Lệnh `-reset-password` trên bản crack có thể báo `重置密码失败`; khi đó đổi trực tiếp trong SQLite (xem mục 9).

---

## 4. systemd

`/etc/systemd/system/nyanpass.service`:

```ini
[Unit]
Description=Nyanpass backend (rel_backend 20261022)
After=network-online.target chrony.service
Wants=network-online.target

[Service]
Type=simple
User=nyan
Group=nyan
WorkingDirectory=/opt/backend
ExecStart=/opt/backend/rel_backend
Restart=always
RestartSec=3
TimeoutStopSec=10
KillSignal=SIGINT

NoNewPrivileges=yes
PrivateTmp=yes
PrivateDevices=yes
ProtectSystem=strict
ProtectHome=yes
ProtectKernelTunables=yes
ProtectKernelModules=yes
ProtectControlGroups=yes
ReadWritePaths=/opt/backend
CapabilityBoundingSet=
AmbientCapabilities=
RestrictAddressFamilies=AF_INET AF_INET6 AF_UNIX
RestrictNamespaces=yes
LockPersonality=yes
MemoryDenyWriteExecute=yes
LimitNOFILE=65535
MemoryMax=2G
TasksMax=512

[Install]
WantedBy=multi-user.target
```

```bash
systemctl daemon-reload
systemctl enable --now nyanpass
systemctl status nyanpass --no-pager
```

---

## 5. Caddy (TLS + SPA + API proxy)

`/etc/caddy/Caddyfile`:

```caddyfile
panel.example.com {
    encode gzip

    handle /api/* {
        header Cache-Control "no-store"
        reverse_proxy 127.0.0.1:18888
    }

    handle {
        root * /opt/backend/public
        try_files {path} /index.html
        file_server
    }
}
```

```bash
caddy validate --config /etc/caddy/Caddyfile
systemctl reload caddy
```

**Vì sao phải dùng `handle`:** Caddy xếp `try_files` trước `reverse_proxy`; nếu để `try_files` toàn cục, mọi request `/api/...` bị rewrite thành `/index.html`, khiến POST bị **405** và GET trả HTML.

Kiểm tra:

```bash
# thẳng vào Caddy, bỏ qua Cloudflare
curl -sk --resolve panel.example.com:443:127.0.0.1 \
  https://panel.example.com/api/v1/guest/kv/site_info

# qua domain thật
curl -s https://panel.example.com/api/v1/guest/kv/site_info
# → {"code":0,"data":"","msg":""}
```

Caddy tự xin cert Let's Encrypt qua HTTP-01 (port 80). Cloudflare proxy vẫn chuyển tiếp `/.well-known/acme-challenge` bình thường.

---

## 6. Cloudflare — cấu hình bắt buộc

| Mục | Giá trị |
|---|---|
| SSL/TLS mode | **Full (strict)** |
| Always Use HTTPS | ON |
| Cache Rule `/api/*` | **Bypass** |
| Rocket Loader | OFF |
| WebSocket | mặc định ON, không cần chỉnh |
| Under Attack Mode | OFF (trừ khi bị DDoS) |
| Purge cache | Sau mỗi lần đổi Caddyfile/asset |

### (Tuỳ chọn) Giữ IP thật của người dùng

Mặc định backend thấy IP của Cloudflare. Nếu cần IP thật cho rate-limit/IP-limit, thêm vào Caddy:

```caddyfile
handle /api/* {
    header Cache-Control "no-store"
    header_up X-Forwarded-For {http.request.header.CF-Connecting-IP}
    reverse_proxy 127.0.0.1:18888
}
```

### (Tuỳ chọn) Chỉ cho phép Cloudflare vào 443

Lấy dải IP tại `https://www.cloudflare.com/ips/` rồi giới hạn ufw/nftables. Bỏ qua bước này nếu chưa quen — sẽ dễ tự khoá mình.

---

## 7. Firewall

```bash
apt install -y ufw
ufw default deny incoming
ufw default allow outgoing
ufw allow 22/tcp
ufw allow 80,443/tcp
ufw enable
ufw status
```

- **Không** mở `18888` (chỉ loopback).
- Nếu Cloudflare proxy: có thể chặn 443 với IP ngoài dải Cloudflare (nâng cao).

---

## 8. Đăng nhập & cấu hình ban đầu

1. Mở `https://panel.example.com`.
2. Đăng nhập `admin` + mật khẩu trong `/root/nyanpass-init.log`.
3. **Đổi mật khẩu admin ngay**.
4. Vào phần cài đặt site: nhập tên site, domain, thông tin liên hệ.
5. Cấu hình thanh toán (nếu dùng): Epusdt/USDT…
6. Thêm node: tạo server → copy lệnh cài `rel_nodeclient` (node client chính thức của Nyanpass).

Nếu quên mật khẩu, xem mục 9.

---

## 9. Sự cố thường gặp & cách xử lý

| Hiện tượng | Nguyên nhân | Xử lý |
|---|---|---|
| `405 Method Not Allowed` khi login | Caddyfile cũ, `try_files` chạy trước proxy | Dùng `handle /api/*` như mục 5 |
| `502 Bad Gateway` | backend tắt/sập | `systemctl start nyanpass`; xem `journalctl -u nyanpass -n 80` |
| `403` khi login | sai mật khẩu (panel trả 403 body rỗng) hoặc guard | Lấy đúng mật khẩu trong log; test `curl -i` |
| API trả `<!doctype` | cache trình duyệt/Cloudflare | DevTools → Clear site data; Purge cache; thêm `no-store` |
| `重置密码失败` | lệnh reset bị ảnh hưởng bởi bản crack | Sửa trực tiếp SQLite bên dưới |
| Stop mất 90 giây | binary không thoát theo SIGTERM | Thêm `TimeoutStopSec=10`, `KillSignal=SIGINT` |
| Caddy không xin được cert | DNS chưa trỏ đúng / port 80 bị chặn | Kiểm tra `dig`, mở 80, `journalctl -u caddy` |
| Trang trắng, thiếu asset | thiếu `public/` hoặc sai `root` | `ls /opt/backend/public`, sửa Caddyfile |

### Đổi mật khẩu admin trực tiếp trong SQLite

```bash
systemctl stop nyanpass
cp /opt/backend/data.db /root/data.db.bak

HASH=$(htpasswd -bnBC 12 "" 'MatKhauMoi123!' | tr -d ':\n' | sed 's/^\$2y\$/\$2a\$/')
sqlite3 /opt/backend/data.db "UPDATE users SET password='$HASH' WHERE username='admin';"
sqlite3 /opt/backend/data.db "SELECT id,username,length(password) FROM users;"

chown -R nyan:nyan /opt/backend
systemctl start nyanpass
```

> Nếu schema dùng tên cột khác: `sqlite3 data.db ".schema users"` để kiểm tra.

---

## 10. Vận hành & backup

```bash
# trạng thái
systemctl status nyanpass --no-pager
ss -lntp | grep 18888
journalctl -u nyanpass -f

# backup
tar czf /root/nyanpass-$(date +%F).tgz -C /opt backend/data.db backend/config.yml

# kiểm tra toàn vẹn binary
sha256sum /opt/backend/rel_backend
# 83154f74699690a8730778adfb30c86c6644091e18a9f0a4591bf92ba963f9f0
```

- **Không** mở 18888 ra Internet.
- Giữ hash binary để phát hiện bị thay đổi.
- Bản crack **không có update** — không chạy installer tự động của vendor lên bản này (sẽ ghi đè binary và mất crack).
- Nếu dùng lâu dài/thương mại: mua license chính thức.

---

## 11. Checklist nghiệm thu

```bash
systemctl is-active nyanpass                                  # active
ss -lntp | grep 18888                                         # LISTEN 127.0.0.1:18888
curl -s http://127.0.0.1:18888/api/v1/guest/kv/site_info      # JSON
curl -s https://panel.example.com/api/v1/guest/kv/site_info   # JSON
curl -sI https://panel.example.com/ | head -3           # 200, server: Caddy
```

Tất cả OK → mở trình duyệt, đăng nhập, đổi mật khẩu, cấu hình site.

---

## 12. Lưu ý pháp lý & bảo mật

- Đây là **binary crack** của phần mềm thương mại Nyanpass: không có hỗ trợ, không update bảo mật, rủi ro vi phạm bản quyền.
- Panel có tính năng **WebSSH/terminal tới node** — bảo vệ tài khoản admin, hạn chế IP truy cập nếu có thể.
- Chạy user `nyan` (không root) như hướng dẫn; không chạy chung VPS với dữ liệu nhạy cảm.
- Báo cáo audit đầy đủ (58 byte patch, không mã độc): `BAO_CAO_KIEM_TOAN_rel_backend_20261022.md`.
