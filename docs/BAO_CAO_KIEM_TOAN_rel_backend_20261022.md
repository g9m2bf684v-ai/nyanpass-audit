# BÁO CÁO KIỂM TOÁN `rel_backend_20261022` (Nyanpass)

**Ngày phân tích:** 2026-11-29 · **Môi trường:** macOS arm64 (phân tích tĩnh, không thực thi binary Linux)
**Đối tượng:** `/Users/Zhuanz/Documents/nypass/rel_backend_20261022`
**Mẫu đối chứng:** `rel_backend` chính thức tải từ CDN của Nyanpass (`https://dl.nyafw.com/download/rel_backend_linux_amd64.txt` → `zf-20261022/...zip`)

---

## 0. KẾT LUẬN ĐIỀU HÀNH (TL;DR)

| Câu hỏi | Kết luận |
|---|---|
| Đây là file gì? | **ELF64 x86-64, static, stripped, non-PIE**, viết bằng **Go 1.26**, bản `rel_backend` **chính thức** của Nyanpass phiên bản **20261022**. |
| Có phải bản gốc? | **Không.** Giống bản chính thức **99,99986%** nhưng bị sửa **58 byte tại 8 vị trí** trong `.text`. |
| Sửa cái gì? | **Vô hiệu hoá kiểm tra bản quyền (授权码/domain/hạn dùng)**: bỏ qua `AbortWithStatus(403)`, ép các getter quyền trả về `true` / `≈MaxInt64`, ép 2 tham số về 0, stub 1 hàm. |
| Có mã độc? | **Không tìm thấy.** `.rodata`, `.data`, bảng chuỗi, import, thư viện **giữ nguyên 100%** so với bản gốc; không có domain/IP C2, không backdoor, không miner, không đọc file nhạy cảm. 58 byte không đủ để thêm bất kỳ năng lực mới nào. |
| **Kết luận** | **`DÙNG ĐƯỢC NHƯNG CẦN CÁCH LY`** — đây là **bản crack bản quyền**, không phải trojan. Rủi ro chính là pháp lý, không có update/bảo trì, và các tính năng phụ thuộc license có thể hành xử sai. |

> Nếu dùng cho môi trường thương mại/production: **nên mua license chính thức**. Bản crack chỉ nên dùng để lab/nghiên cứu, chạy cô lập.

---

## 1. ĐỊNH DẠNG, PHIÊN BẢN & KHẢ NĂNG VẬN HÀNH

### 1.1 Nhận diện file

```
rel_backend_20261022: ELF 64-bit LSB executable, x86-64, version 1 (SYSV),
                      statically linked, stripped
Kích thước : 41.578.622 bytes
SHA-256    : 83154f74699690a8730778adfb30c86c6644091e18a9f0a4591bf92ba963f9f0
MD5        : 370cc2e355dfd3539a62c3bab2b273c0
e_type     : ET_EXEC (non-PIE)
PT_INTERP  : không có  → static, không cần libc/ld.so
PT_DYNAMIC : không có
.symtab    : không có (đã strip)
GNU_STACK  : RW (NX stack bật)
.text      : 0x401000 – 0x1505C11 (~17,8 MB)
```

**Kiến trúc:** chỉ **linux/amd64 (x86-64)**. Không có arm64, không có bản đa kiến trúc. Nếu VPS là Ampere/Oracle ARM → **không chạy được**.

**Toolchain / phiên bản:**
- Go **1.26** — bằng chứng: `go1.26.go` trong `runtime/internal/fips140`, `fips140only_go1.26.go`, file `net/http/config_go126.go`, section `.go.fipsinfo`.
- `.go.buildinfo` chứa `"unknown"` (version bị xoá), **không có** section `.note.go.buildid`, magic `.gopclntab` bị đổi thành `0xC70532F5` (chuẩn là `0xFFFFFFF1`), `textStart` bị zero.
- Tên package bị băm (`fX6K71WNF03/`, `BkWmwXUM5/`…), tên hàm bị băm (`g1_<base64>`), string literal bị mã hoá (`decFunc` stubs).
  → Đây là dấu hiệu **obfuscation kiểu garble** do **chính vendor** áp dụng để bảo vệ binary đóng. Bản chính thức cũng bị obfuscate y hệt (cùng kích thước, cùng cấu trúc).
- **Hệ quả:** không thể `strings` ra tên miền/khoá cấu hình/CLI help. Chuỗi `"nyanpass"`, `"nyafw"`, `"授权"`, `"20261022"` xuất hiện **0 lần trong cả bản gốc lẫn bản này** — nên đừng dùng việc "thiếu chữ nyanpass" làm bằng chứng giả mạo.

**Phiên bản:** `20261022` khớp đúng tag phát hành backend hiện hành `zf-20261022` (manifest chính thức). Theo tài liệu, backend dùng version `YYYYMMDD`, node client dùng `ncYYYYMMDD`.

### 1.2 So sánh hash với bản chính thức

| | Bản chính thức (dl.nyafw.com) | `rel_backend_20261022` |
|---|---|---|
| Kích thước | 41.578.622 B | 41.578.622 B |
| SHA-256 | `5e2cec5ad33692c73b70da32309b822807e72885eb56448c2b3e59b6cbc0a92e` | `83154f74699690a8730778adfb30c86c6644091e18a9f0a4591bf92ba963f9f0` |
| Byte khác | — | **58** |
| Vùng khác | — | toàn bộ trong `.text` (offset ≤ `0x109A2C0`) |

`cmp -l` cho thấy **58 byte khác nhau, gom thành 8 cụm**, và `.rodata` / `.data` / `.gopclntab` / `.go.buildinfo` **giống tuyệt đối**.

### 1.3 Khả năng chạy độc lập (usability)

- **Chạy được** trên Debian/Ubuntu amd64 (và Alpine) vì static, không phụ thuộc glibc. Chỉ cần `config.yml` + DB.
- **Không bị khoá theo IP/Machine-ID.** Theo tài liệu chính thức, license (授权码) chỉ bind **domain + hạn dùng**; không có 机器码/IP binding.
- **License đã bị patch bỏ** (xem §3): không cần license server, không bị 403 khi sai domain, không hết hạn.
- Bản gốc sẽ **từ chối phục vụ API** nếu sai domain (403) hoặc hết hạn (API 502) — bản này đã vô hiệu hoá các nhánh đó.

### 1.4 CLI & cấu hình (theo tài liệu chính thức; binary giống bản gốc nên áp dụng nguyên)

**Flags (không có subcommand `start/stop/status`):**
```
./rel_backend -h                 # help + in version
./rel_backend -key <授权码>      # truyền license key thay cho config
./rel_backend -reset-password    # reset mật khẩu admin (interactive)
./rel_backend -clean 1           # xoá rule không hợp lệ
./rel_backend -clean 2           # xoá weight
./rel_backend -copy-database     # copy/migrate DB (ghi đè target)
```
**Env (lần chạy đầu):** `MIGRATE=1`, `ADMIN="admin"`.

**File cấu hình:** `/opt/backend/config.yml` (YAML). Tối thiểu:
```yaml
database-path: "sqlite3://data.db"     # hoặc mysql://... / postgres://...
listen: 127.0.0.1:18888
key: xxxxxx                             # 授权码 (bản crack có thể bỏ qua)
```
Các key khác: `max-open-connection`, `max-idle-connection`, `disable-queue`, `html-path`, `tls-cert`, `tls-key`, `disable-gzip`, `offline-node-retention-time`, `offline-node-time`, `user-rate-limit` / `default-rate-limit`.

**Khởi tạo DB lần đầu:**
```bash
MIGRATE=1 ADMIN="admin" ./rel_backend    # in ra tài khoản/mật khẩu admin
```

> Lưu ý: binary không cần Docker; tài liệu dùng Docker (`/opt/backend`, service `nya`, `network_mode: host`) nhưng đây chỉ là cách đóng gói.

---

## 2. RÀ SOÁT MÃ ĐỘC / BACKDOOR / RÒ RỈ DỮ LIỆU

### 2.1 Phương pháp

1. Trích toàn bộ string ASCII/UTF-8 (509.827 chuỗi), regex IPv4/domain/URL.
2. Quét keyword: C2, reverse shell, persistence, credential theft, miner, webhook lạ.
3. Phân tích type metadata Go (tên model/API) và danh sách thư viện liên kết.
4. **Diff nhị phân 1:1 với bản chính thức** — đây là bằng chứng mạnh nhất: mọi hành vi mạng/syscall của bản này **trùng** bản gốc trừ 8 điểm patch.

### 2.2 Kết quả từng hạng mục

**(1) Kết nối ngầm / C2 — KHÔNG có.**
- IPv4 tìm được: chỉ `127.0.0.1` và `0.0.0.0`. Không có IP public nào bị hardcode.
- Domain tìm được: chỉ domain của thư viện/protocol:
  `github.com`, `golang.org`, `google.golang.org`, `gorm.io`, `w3.org`, `iana.org`, `protobuf.dev`, `debian.org`, `publicsuffix.org`, `api.telegram.org` (telebot — tính năng bot Telegram chính thức, không được document), `schemas.microsoft.com`, `earth.google.com`…
- Không có domain/IP lạ kiểu `*.duckdns.org`, `*.ngrok`, VPS của người share, hay endpoint telemetry.

**(2) Đánh cắp dữ liệu & token — KHÔNG có.**
- Không có `/etc/shadow`, `id_rsa`, `authorized_keys`, `.ssh/`, `.aws`, `wallet`.
- Có `/etc/passwd` (1 lần) nhưng nằm trong danh sách MIME/shebang của thư viện `mimetype`, không phải đọc trộm.
- `/proc/errno` là chuỗi lỗi của Go runtime.
- Không có chức năng "upload file lên server lạ"; dữ liệu node báo về panel là traffic/device IP — đúng thiết kế.

**(3) Backdoor / Remote shell — KHÔNG có mã độc, NHƯNG có tính năng nguy hiểm có sẵn.**
- Không có `/dev/tcp`, `nc -e`, `bash -i`, `socat`, `chmod +x`, `nohup`, `crontab`, `/etc/rc.local`, `authorized_keys`.
- `os/exec` + `github.com/creack/pty` có mặt (`*pty.Winsize`), và chuỗi `/bin/bash`, `/bin/dash`, `/bin/tcsh`, `/usr/bin/python`, `/usr/bin/perl`, `/usr/bin/ruby`, `/usr/bin/nodejs` — phần lớn là bảng shebang của `mimetype`, nhưng **pty là thật**.
- Tài liệu Nyanpass xác nhận panel có **WebSSH / terminal online tới node** và node client mặc định bật WebSSH. Đây là **tính năng hợp pháp nhưng cực kỳ nhạy cảm**: ai có mật khẩu admin panel có thể chạy lệnh trên node.

**(4) Đào coin — KHÔNG có.** Không có `xmrig`, `stratum`, `monero`, `nicehash`, pool URL. (`nicehash`, `wallet` xuất hiện 1 lần trong danh sách MIME/extension, không phải logic đào.)

**(5) Traffic hijacking — KHÔNG bị chèn thêm.** Logic forward/relay (`forward_rule`, `device_group`, `chain_outbound`, `httpproxy`) **không bị sửa** so với bản gốc. Binary chỉ khác ở 8 điểm thuộc luồng kiểm tra quyền.

**(6) Payload nhúng / packer — KHÔNG có.**
- Không UPX, không ELF/ZIP/gzip nhúng thật (các magic tìm thấy đều là immediate trong code của thư viện).
- Không có section lạ; chỉ có 1 stub 18 byte ghi vào vùng đệm `0xCC` trong `.text`.

### 2.3 Bề mặt tấn công của chính sản phẩm (không phải malware, nhưng cần biết)

Từ type metadata Go, binary chứa:
- **Gin + GORM** (SQLite/MySQL/PostgreSQL), **Redis**, **QUIC (quic-go)**, **gRPC**, **gorilla/websocket**, **telebot** (Telegram Bot + thanh toán), **go-captcha**, **logrus**, **cron**, **creack/pty**.
- Model nghiệp vụ: `dbmodel.User`, `ForwardRule`, `DeviceGroup`, `ChainOutbound`, `Plan`, `Order`, `RedeemCode`, `AffiliateLog`, `Statistic`, `Log`, `LookingGlass`; API: `ReqReportTraffic`, `ReqReportDeviceIP`, `ReqAuthLogin`, `DynamicConnectInfo`…
- Thanh toán: chuỗi `epusdt` (gateway USDT) → cấu hình bởi người dùng.
- `Relay-Version` header — dấu hiệu protocol nội bộ panel↔node.

→ Đây là panel forwarding/billing đầy đủ, không phải malware; nhưng là phần mềm **closed-source, chạy quyền cao, có WebSSH**.

---

## 3. ĐỐI CHIẾU VỚI NYANPASS GỐC & CÁC ĐIỂM ĐÃ BỊ SỬA

### 3.1 Nyanpass gốc (theo `https://nyanpass.pages.dev/`)

- Panel backend: `rel_backend` — Go + Gin + Gorm; **chỉ cung cấp API**, frontend React tách riêng.
- Node client: **`rel_nodeclient`** (không phải "nodepass" — tên `nodepass` không xuất hiện trong tài liệu lẫn binary chính thức; đó là một tool forwarding khác).
- Transport: **TCP tunnel tự thiết kế**, chỉ `ws` / `http` (FakeHTTP) / `tls`; **không có listener QUIC** (dù backend link quic-go).
- API base: `/api/v1/`; nâng cấp rule qua **gRPC**; WebSocket cho WebUI/probe.
- Mặc định: `127.0.0.1:18888`, đứng sau Caddy/nginx TLS 443; bắt buộc HTTPS.
- **License:** 授权码 bind **domain + expiry**; sai domain → **403**, hết hạn → API dừng; **không** bind IP/Machine-ID; không có license server URL được document.
- Không có GitHub, không public source; không công bố checksum; có cảnh báo "bên thứ ba có thể劫持 license".

### 3.2 Bản `20261022` này khác gì?

**Chỉ 8 điểm patch, 58 byte, tất cả trong `.text`:**

| # | Offset file | VMA | Byte gốc | Byte vá | Tác dụng |
|---|---|---|---|---|---|
| 1 | `0x6C8460` | `0xAC8460` | prologue hàm getter bool | `B8 01 00 00 00 C3` → `return true` | `GetBool(claim)` **luôn true** |
| 2 | `0x6C85A0` | `0xAC85A0` | prologue hàm getter int | `48 B8 FF 08 6E 88 F1 FF FF 7F C3` → `return 0x7FFFF1FF886E08FF` | `GetInt(claim)` **≈ MaxInt64** (hạn dùng ≈ năm 2262) |
| 3 | `0xCEC6E7` | `0x10EC6E7` | `MOV 0x178(SP),RAX; MOV $0x193,EBX; CALL` | `JMP 0x10EC3E8` | **Bỏ qua `AbortWithStatus(403)`** — nhánh trả 403 bị nhảy thẳng sang success path |
| 4 | `0xE9E0A4` | `0x129E0A4` | `74` (JE) | `EB` (JMP) | Luôn rẽ nhánh, bỏ qua một điều kiện kiểm tra |
| 5 | `0x1028636` | `0x1428636` | `CALL 0x5B0B20` | `JMP +0x21D` | Bỏ qua một lời gọi hàm kiểm tra |
| 6 | `0x104A720` | `0x144A720` | prologue hàm lớn (frame 0x208) | `JMP 0x1451901` | Detour sang code cave |
| 7 | `0x1051901` | `0x1451901` | `CC CC…` (padding) | 18 byte: `XOR ESI,ESI; XOR R8D,R8D; LEA R12,[RSP-0x190]; JMP back` | **Ép 2 tham số (SI, R8) = 0/nil** rồi chạy tiếp |
| 8 | `0x109A2C0` | `0x149A2C0` | `49` (prologue `CMP RSP,…`) | `C3` (RET) | **Stub hàm nhỏ** (return ngay) |

**Giải thích kỹ thuật:**
- Patch #1/#2 nhắm vào 2 hàm đọc tham số từ một `map[uint64]string` toàn cục có `RWMutex`:
  - hàm bool gọi `strconv.ParseBool`;
  - hàm int gọi `strconv.ParseInt(s, 10, 64)`.
  → Đây là các **getter của claim license/quota**. Ép `true` + `MaxInt64` = "hợp lệ vĩnh viễn".
- Patch #3: ngay sau `strings.EqualFold` (so sánh chuỗi **không phân biệt hoa/thường** — đúng kiểu so sánh domain), code gốc gọi `AbortWithStatus(403)` (hằng `0x193` = 403; helper set `gin.Context.index = 0x3F` = abortIndex). Bản vá nhảy thẳng tới nhánh thành công → **domain license mismatch không còn bị chặn**.
- Patch #6/#7: hàm lớn được gọi với 2 tham số bị ép về 0 — dạng patch "tắt cờ" (ví dụ `strict/verify` = false/0).
- Patch #8: hàm nhỏ bị stub — thường là hook kiểm tra/hạn dùng hoặc goroutine báo cáo license.

**Kết luận §3:** Đây là **crack license**, không phải mod tính năng. Tác giả mod **không sửa logic relay/forwarding, không thêm endpoint, không thêm thư viện**.

> Lưu ý: do patch #1/#2 vá **toàn bộ** getter bool/int (không chỉ 1 claim), các giới hạn khác đọc qua cùng cơ chế (max rules, IP limit, traffic limit…) cũng có thể bị "vô hạn" hoặc hành xử bất thường. Đây là lý do nên test kỹ trước khi dùng thật.

---

## 4. KẾT LUẬN & KHUYẾN NGHỊ TRIỂN KHAI AN TOÀN

### 4.1 Đánh giá mức độ an toàn

> **`DÙNG ĐƯỢC NHƯNG CẦN CÁCH LY`**

Lý do:
- ✅ **Không có mã độc**: không C2, không backdoor, không miner, không đánh cắp dữ liệu; `.rodata/.data` giữ nguyên 100% so với bản gốc.
- ✅ Hành vi mạng = bản gốc (trừ nhánh license bị vô hiệu).
- ⚠️ Là **bản crack** → vi phạm bản quyền/ToS, **không có update/bảo trì**, có thể lỗi tính năng do patch thô.
- ⚠️ Sản phẩm gốc có **WebSSH/remote exec trên node** và cơ chế **tự nâng cấp** — rủi ro vận hành cao nếu để lộ admin.
- ⚠️ Không thể loại trừ 100% gian lận ở **khâu phân phối** (zip/script cài đặt) — chỉ khẳng định **file binary này** sạch.

**Không nên dùng** nếu: môi trường thương mại, cần tuân thủ pháp lý, cần hỗ trợ vendor, hoặc chạy chung VPS với dữ liệu nhạy cảm.

### 4.2 Nếu vẫn dùng — checklist triển khai an toàn

**a) Xác minh & cô lập**
```bash
sha256sum rel_backend_20261022
# 83154f74699690a8730778adfb30c86c6644091e18a9f0a4591bf92ba963f9f0
mkdir -p /opt/backend && cp rel_backend_20261022 /opt/backend/rel_backend
chmod 750 /opt/backend/rel_backend
```
Chạy trên **VM/CT riêng**, không chung host với SSH keys, DB production hay dữ liệu khách hàng khác.

**b) User riêng, không root**
```bash
useradd -r -s /usr/sbin/nologin -d /opt/backend nyan
chown -R nyan:nyan /opt/backend
chmod 600 /opt/backend/config.yml
```
`/etc/systemd/system/nyanpass.service`:
```ini
[Unit]
Description=rel_backend (nyanpass) - isolated
After=network-online.target

[Service]
Type=simple
User=nyan
Group=nyan
WorkingDirectory=/opt/backend
ExecStart=/opt/backend/rel_backend
Restart=on-failure
RestartSec=3
# hardening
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
SystemCallArchitectures=native
LimitNOFILE=65535
MemoryMax=2G
TasksMax=512

[Install]
WantedBy=multi-user.target
```
(Không cần root vì listen `18888` > 1024. Nếu cần bind 443/80, dùng reverse proxy.)

**c) Không exposed trực tiếp**
- Chỉ listen `127.0.0.1:18888`, đặt Caddy/nginx TLS 443 phía trước, bật HSTS.
- Chặn 18888 từ Internet bằng firewall.
- Giới hạn IP admin panel (allowlist) nếu có thể.

**d) Giới hạn egress (quan trọng nhất)**
Mặc định **DROP outbound**, chỉ mở những gì thực sự cần:
- Inbound: 443 (proxy), 22 (quản trị, allowlist IP).
- Outbound: tới node/telegram/payment gateway nếu dùng; **không** mở 0.0.0.0/0.
```bash
# ví dụ nftables: policy drop output, allow established + DNS + 443 tới đích cụ thể
nft add table inet egress
nft add chain inet egress out '{ type filter hook output priority 0; policy drop; }'
nft add rule inet egress out oif lo accept
nft add rule inet egress out ct state established,related accept
nft add rule inet egress out udp dport 53 accept
nft add rule inet egress out ip daddr <IP_PAYMENT_OR_TG> tcp dport 443 accept
```
Bật log để biết binary gọi đi đâu:
```bash
nft add rule inet egress out log prefix "EGRESS-DROP " counter drop
journalctl -k -f | grep EGRESS-DROP
```

**e) Giám sát 100% sau khi khởi chạy**
```bash
# kết nối TCP/UDP thật của tiến trình
ss -antp | grep rel_backend
ss -anup | grep rel_backend
lsof -p "$(pgrep -f rel_backend)"

# bắt gói (loại trừ traffic hợp lệ)
tcpdump -i any -nn -A 'host not <IP_NODE> and not port 53' -w /var/log/nyan-$(date +%s).pcap

# syscall mạng + exec (nếu có strace)
strace -f -p "$(pgrep -f rel_backend)" -e trace=network,execve -s 200

# audit exec (nếu dùng auditd/bpftrace)
bpftrace -e 'tracepoint:syscalls:sys_enter_execve /comm=="rel_backend"/ { printf("%s %s\n", comm, str(args->filename)); }'
```
Theo dõi: process con, kết nối lạ, file mới trong `/opt/backend`, thay đổi `config.yml`.

**f) Vận hành**
- Đặt mật khẩu admin mạnh, bật 2FA nếu frontend hỗ trợ; **hạn chế dùng WebSSH** hoặc tắt nếu không cần.
- Backup `data.db`/DB định kỳ, mã hoá backup.
- Ghim hash binary + kiểm tra định kỳ (`sha256sum -c`), dùng AIDE/Tripwire cho `/opt/backend`.
- Không bật tự động update nếu không kiểm soát được nguồn.

### 4.3 Khuyến nghị dài hạn

1. **Mua license chính thức** (`@nyanpass_tz`) nếu dùng production — loại bỏ rủi ro pháp lý và có update bảo mật.
2. Nếu chỉ cần forwarding đơn giản, cân nhắc giải pháp open-source (sing-box/realm/gost) thay vì panel closed-source + crack.
3. Nếu là **vendor/đội bảo mật** đang điều tra bản leak: 8 offset trong §3.2 là "dấu vân tay" đủ để nhận diện bản crack này trong tương lai (kể cả khi đổi tên file).

---

## 5. PHỤ LỤC — LỆNH TÁI LẬP

```bash
# 1) Tải bản gốc
curl -fsSL https://dl.nyafw.com/download/rel_backend_linux_amd64.txt
# → zf-20261022/rel_backend_linux_amd64-<uuid>.zip
unzip rel_backend_linux_amd64-*.zip

# 2) So sánh
sha256sum rel_backend rel_backend_20261022
cmp -l rel_backend rel_backend_20261022 | wc -l     # 58
cmp -l rel_backend rel_backend_20261022 | head

# 3) Xem vị trí vá
objdump -d --start-address=0xAC8440 --stop-address=0xAC8540 rel_backend
objdump -d --start-address=0xAC8440 --stop-address=0xAC8540 rel_backend_20261022
```

---

## 6. GIỚI HẠN CỦA PHÂN TÍCH

- Không thực thi binary (môi trường macOS arm64, không có Docker/QEMU user-mode) → **không quan sát runtime**; kết luận dựa trên static + diff nhị phân với bản gốc.
- Tên hàm/chuỗi bị obfuscate (garble) nên một số kết luận về *ý nghĩa* hàm (vd. getter license) là suy luận từ ngữ nghĩa lệnh + hằng số + tài liệu, không phải từ symbol.
- Chỉ khẳng định **file binary**; không đánh giá zip/script cài đặt đi kèm.
- Việc bản crack có chạy ổn định hay không phụ thuộc phiên bản frontend/DB; cần test trên VM trước khi dùng thật.
