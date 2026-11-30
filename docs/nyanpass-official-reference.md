# nyanpass — Official Product Reference Sheet (citation-backed)

Prepared: 2026-11-29 (Asia/Shanghai). Sources: the official MkDocs site `https://nyanpass.pages.dev/`
(all facts below carry the page URL), plus the official install/download endpoints the docs point to,
plus direct inspection of the official release artifacts served by those endpoints.

Legend: **[DOC]** = stated in official documentation. **[OBS]** = observed by me directly from the
official download endpoint / binary (not a documentation claim). **not documented** = the docs do not
state it (I did not infer it).

---

## 1. What the product is, versioning, official distribution

### 1.1 Names / components — [DOC] https://nyanpass.pages.dev/intro/

- Product: "nyanpass" — "普通的转发管理面板" ("an ordinary forwarding management panel"), a
  commercial relay/port-forwarding panel.
- Three components, quoted from the 技术栈 section:
  - 面板 - 用户/管理前端 (`frontend/public`), "TypeScript + Vite + React + antd"
  - 面板 - 后端 (`backend`), "Go + Gin + Gorm(SQLite/MySQL/PostgreSQL)"
  - 节点端 (`nodeclient`), "Go + 一键安装脚本"
- Architecture: "面板采用前后端分离架构，面板本身只提供 API，管理界面（WebUI）是由前端提供的。"
  (panel is API-only; the WebUI is a separate frontend bundle).
- Note: the string `nodepass` / `NodePass` appears **nowhere** on the site and **nowhere** in either
  official binary (I checked the full-text search index of all 241 doc pages and `strings` on both
  release binaries). The official node component is called 节点端 / `rel_nodeclient`.

### 1.2 Backend ("面板端 / 后端 / 主控端") — [DOC] https://nyanpass.pages.dev/intro/install_backend/

- "面板端又称后端/主控端，指 nyanpass 的 `backend` 程序。" (backend = 面板端/主控端)
- Binary name: `rel_backend`.

### 1.3 Versioning scheme — does "20261022" match?

Two separate, date-based version streams:

- **Backend**: bare `YYYYMMDD` (no prefix). Docs reference e.g. "20250610 版本起" (
  https://nyanpass.pages.dev/reference/be_config/ ), "版本 20260124+" (
  https://nyanpass.pages.dev/reference/forward_rule/ ), "面板和节点端 > 20260302" (
  https://nyanpass.pages.dev/reference/sni_split/ ).
- **Node client**: `ncYYYYMMDD`. Docs reference `nc20240329`, `nc20250613`, `nc20250930`,
  `nc20250326`, `nc20250606`, `nc20251018`, `nc20250824`, `nc20251104`, `nc20260302`, `nc20260310`
  (https://nyanpass.pages.dev/reference/connect/ , `/reference/nc_environment/`,
  `/reference/nc_wtf/`, `/reference/nc_config/`, `/reference/dns_cache/`).

Release directory names on the official download host **[OBS]** (2026-11-29):

| Component | Manifest URL | Release directory (latest) |
|---|---|---|
| backend amd64 | https://dl.nyafw.com/download/rel_backend_linux_amd64.txt | `zf-20261022` |
| backend arm64 | https://dl.nyafw.com/download/rel_backend_linux_arm64.txt | `zf-20261022` |
| node amd64 | https://dl.nyafw.com/download/rel_nodeclient_linux_amd64.txt | `zf-nc20260412` |
| node amd64v3 | https://dl.nyafw.com/download/rel_nodeclient_linux_amd64v3.txt | `zf-nc20260412` |
| node arm64 | https://dl.nyafw.com/download/rel_nodeclient_linux_arm64.txt | `zf-nc20260412` |

**Verdict on "20261022": yes, that is exactly the current backend release tag** — the live manifest
returns `zf-20261022/rel_backend_linux_amd64-<uuid>.zip` (backend) and `zf-nc20260412/...`
(node). So a *backend* artifact labelled `20261022` is consistent with official naming, but:
- a **node client** would be `nc20260412` (node releases lag; April 2026 is the current one), and
- the docs' own prose never prints "20261022" — it is a distribution tag, not a documented string.

Note the manifest prefix `zf-` is **not** explained anywhere in the docs (not documented).

### 1.4 Latest version mentioned

- Docs (prose): highest backend number is **20260302** (https://nyanpass.pages.dev/reference/sni_split/);
  highest node client number is **nc20260310** (https://nyanpass.pages.dev/reference/nc_config/).
- Distribution (authoritative, live): backend **zf-20261022**, node client **zf-nc20260412** **[OBS]**.
- Artifact timestamps **[OBS]**: backend zip `Last-Modified: Wed, 21 Oct 2026 21:13:02 GMT`
  (binary inside dated 2026-10-22); node zip `Last-Modified: Sun, 12 Apr 2026 12:44:40 GMT`.

### 1.5 Official sources / mirrors

- Documentation site (only official web presence documented): **https://nyanpass.pages.dev/**
  (MkDocs Material; empty `sitemap.xml`; 241 indexed doc sections).
- Download host (single, hard-coded default): **`https://dl.nyafw.com`** — used by every documented
  command, e.g. https://nyanpass.pages.dev/intro/install_backend/ :
  `bash <(curl -fLSs https://dl.nyafw.com/download/nyanpass-install.sh) rel_backend`.
  The host is a Cloudflare R2 public bucket (its 404 body says "Is this your bucket?").
- Download mechanics **[OBS]**: `nyanpass-install.sh` → `download.sh` → fetches
  `<host>/download/<PRODUCT>.txt` (a list of zip names) → downloads and unzips each.
  `DOWNLOAD_HOST` is the only documented/observable override (env var, defaults to `https://dl.nyafw.com`).
  Docs also mention, at https://nyanpass.pages.dev/intro/nodeclient/ , that the panel-generated
  one-click command offers two routes — "自动探测线路" (auto-detect line) and "海外主线路"
  (overseas main line) — but the concrete mirror hostnames behind those options are **not documented**.
- Support/announcements: Telegram channel **@nyanpass_tz** (https://nyanpass.pages.dev/intro/).
  Pricing/purchase: "演示站点、定价、购买流程 请看 Telegram 频道置顶信息" — i.e. not on the docs site.
- **GitHub org/repo: none.** No GitHub/GitLab link for the panel exists anywhere on the site
  (the only GitHub mention is an unrelated media-criticism list at
  https://nyanpass.pages.dev/qzzs/ : "Github: XTLS/BBS"). External search confirms no official repo;
  the many `clash-nyanpasu` / `nyanpasu` GitHub projects are an **unrelated Clash GUI** that merely
  shares the word "nyanpasu" — do not treat them as this product.

---

## 2. Backend (rel_backend / 面板端): install, run, CLI, config, licensing

All from https://nyanpass.pages.dev/intro/install_backend/ unless noted.

### 2.1 Install (Docker-based; there is no bare-metal systemd path documented)

1. Dependencies: `apt-get update` ; `apt-get install -y chrony` ;
   `curl -fsSL https://get.docker.com | sh` (Debian 13: `apt-get install -y chrony docker.io docker-compose`).
   Clock sync is stressed: "面板服务器的时间非常重要（时区不重要）".
2. Fetch program:
   ```
   mkdir -p /opt/backend
   cd /opt/backend
   bash <(curl -fLSs https://dl.nyafw.com/download/nyanpass-install.sh) rel_backend
   ```
3. Install directory: **`/opt/backend`** (the compose file mounts `.:/opt/backend`, `working_dir: /opt/backend`).
4. Minimal `/opt/backend/config.yml`:
   ```yaml
   database-path: "sqlite3://data.db"
   listen: 127.0.0.1:18888
   key: xxxxxx
   ```
5. `docker-compose.yaml` (documented default): service **`nya`**, `image: alpine`,
   `network_mode: host`, `restart: always`, `command: ./rel_backend`, json-file logging 50m × 3.
   Optional `caddy` service (`caddy:2-alpine`) for TLS/frontend, `file_server root /opt/backend/public`,
   `reverse_proxy /api/* http://127.0.0.1:18888`.
6. DB init (first run only): `MIGRATE=1 ADMIN="admin" ./rel_backend` — prints the admin account+password.
7. Start: `docker compose up -d` ; `docker compose logs`.
8. Access via your own domain over HTTPS; HTTP is explicitly refused
   (https://nyanpass.pages.dev/intro/faq/ : "可以 HTTP 吗？不可以，为了安全必须配置 HTTPS。").

**Ports**: default listen **`127.0.0.1:18888`** (loopback only; front with Caddy/nginx on 443).
`listen` is configurable. There is no other documented backend port.

**Root?** — [OBS] the compose unit has no `user:` directive and runs `./rel_backend` as root inside an
`alpine` container with `network_mode: host`, i.e. root on the host network namespace. Docs never say
"runs as root" for the backend. (The *node* unit explicitly sets `User=root` — see §3.)

**Service name**: no systemd unit for the backend; it is the compose service/container `nya`.
The word "service" for the backend is **not documented** beyond docker compose.

### 2.2 CLI surface (flags only — no subcommands)

From https://nyanpass.pages.dev/reference/be_command/ and
https://nyanpass.pages.dev/reference/check_version/ :

- `./rel_backend -h` — help; also the documented way to read the version.
- `./rel_backend -key <key>` — license key on the command line (alternative to `config.yml: key`).
- `./rel_backend -reset-password` — interactive admin password reset.
- `./rel_backend -clean 1` — purge invalid rules; `./rel_backend -clean 2` — purge weights.
- `./rel_backend -copy-database` — migrate/copy data to the DB in config (target overwritten).
- Env vars used at first run: `MIGRATE=1`, `ADMIN="admin"`.
- Lifecycle is **docker compose**, not the binary: `docker compose up -d` / `down -t1` / `logs`
  (docs give no `start` / `stop` / `status` / `version` subcommands).

> Comparison note: an official-looking backend CLI is *flags only*. A binary exposing
> `start|stop|status|version` subcommands, or a `nodepass`-style CLI, is not how this product is
> documented or shipped.

### 2.3 Config file and format

Path: **`/opt/backend/config.yml`**, YAML (https://nyanpass.pages.dev/reference/be_config/).
Documented keys (all commented examples in the page):

| Key | Meaning |
|---|---|
| `database-path` | `sqlite3://data.db`, or `mysql://user:pass@tcp(127.0.0.1:3306)/db?...`, or `postgres://...` |
| `max-open-connection`, `max-idle-connection` | connection pool |
| `disable-queue` | disable the traffic write queue |
| `listen` | e.g. `127.0.0.1:18888` |
| `key` | 授权码 (license key) |
| `html-path` | frontend dir (discouraged; serve via nginx/caddy) |
| `tls-cert`, `tls-key` | built-in HTTPS (otherwise HTTP) |
| `disable-gzip` | disable built-in web compression |
| `offline-node-retention-time` (default 86400, min 600) | probe retention |
| `offline-node-time` (default 20, min 20) | probe offline threshold |
| `user-rate-limit` / `default-rate-limit` (`rate`, `limit`) | API rate limiting |

Other config lives in the DB/UI: 设备组 config is **JSON** with 高级编辑
(https://nyanpass.pages.dev/reference/connect/), 转发规则 JSON, batch rule format
`名称#监听端口#目标地址#目标端口` (https://nyanpass.pages.dev/reference/forward_rule/).

### 2.4 Licensing: 授权码 / domain / expiry — **no machine-id binding documented**

- Requires a license key: `key: xxxxxx` in `config.yml`, or `-key`. "如果您还没有授权码，请看频道
  @nyanpass_tz 内的开户流程，自助开户。授权码绑定的是授权域名、到期时间等信息" — **the key binds the
  authorized domain and the expiry date**, nothing else stated. There is **no** documented
  机器码 / machine-id / MAC / server-IP binding. The domain is what's checked: FAQ 403 —
  "可能是因为您的授权域名不匹配，请从已授权的域名访问。" (https://nyanpass.pages.dev/intro/faq/)
- License tiers exist: "购买此定制功能的前提是已经购买 **Lv2 授权**"
  (https://nyanpass.pages.dev/reference/personalization/). Lv1 is implied, never described.
  Pricing, purchase, renewal: **not documented** (deferred to the Telegram channel).
- What an expired/unlicensed install does (https://nyanpass.pages.dev/intro/faq/ , "面板未启动的常见原因"):
  1. 授权到期 (license expired) 2. 面板服务器时间未同步 3. 面板版本过旧 4. 站点端口被其他程序占用.
  Symptom: `/api/*` returns 502, UI shows "请求出错" — i.e. **the backend fails to serve the API;
  it does not phone home and keep running, and there is no documented offline/grace mode.**
  Recovery is "查看面板端日志" / renew / fix clock. Wrong domain → 403 (not 502).
- Domain changes: "更换授权域名，具体流程请进入工单系统查看步骤。" (ticket system; URL not documented).
  Losing the key: read it back out of `config.yml` (https://nyanpass.pages.dev/intro/faq/) — the key is
  stored in plaintext there.

### 2.5 Upgrade (self-hosted)

https://nyanpass.pages.dev/intro/update_backend/ : `docker compose down -t1` →
`rm -rf ./public ./rel_backend` → re-run the install script → `MIGRATE=1 ./rel_backend` → `docker compose up -d`.
Cloud-hosted panels are upgraded by the operator ("云托管的面板会统一升级").

---

## 3. Node client: naming, install, protocol, auth, API conventions

### 3.1 Naming and install

- Component/binary: 节点端 / `rel_nodeclient`
  (https://nyanpass.pages.dev/intro/nodeclient/ , https://nyanpass.pages.dev/reference/nc_command/).
- Supported OS: "Debian(11+) Ubuntu(22.04+)"; arches `amd64` `amd64v3` `arm64`; "其他系统或架构默认不支持".
  Non-root: "理论上可以手工运行，不支持一键安装".
- Install is generated by the panel: "在设备组界面点击 `对接 - 复制在线安装命令` 然后在对应机器运行"
  (multi-machine LB = run the same command). Offline deploy exists ("离线部署") for blocked networks.
- Script env vars: `S=<name>` (silent install / install name), `OPTIMIZE=1`, `INSTALL_TOOLS=1`.
- Install dir: **`/opt/<service_name>`** (default **`/opt/nyanpass`**); uninstall: `bash /opt/nyanpass.uninstall.sh`.
- systemd unit ( **[OBS]** from the official install script ):
  `Description=nyanpass`, `User=root`, `Restart=always`, `RestartSec=3`,
  `WorkingDirectory=/opt/<service_name>`, `ExecStart=/bin/bash /opt/<service_name>/start.sh`,
  `LimitNOFILE=999999`. So: **the node client does run as root**, as a systemd service named
  `nyanpass` by default (name is chosen at install time).
- `start.sh` is generated as `source ./env.sh || true` + `./rel_nodeclient <args>`; `env.sh` is optional.
- Ops commands (https://nyanpass.pages.dev/reference/nc_command/): `systemctl status|start|stop|restart|enable|disable nyanpass`,
  `journalctl -fu nyanpass`.

### 3.2 CLI flags

Documented: `--connect-host`, `--ws-port`, `--tls-port`, `--rev-port`, `-o` (outbound mode, shown in
https://nyanpass.pages.dev/reference/cdn/ : `./rel_nodeclient -o`), `-u` (panel base URL),
`-t` (token), and `-h` for the full list. Example connect command form:
`bash <(curl -fLSs xxx) rel_nodeclient "-t xxx -u xxx --ws-port 1145"`
(https://nyanpass.pages.dev/reference/nc_command/). Full flag list: "运行 `/opt/nyanpass/rel_nodeclient -h`"
(the 检查版本 page has a typo `/opt/nyanpas/rel_nodeclient` — https://nyanpass.pages.dev/reference/check_version/).

### 3.3 Auth and address format

- Address = the panel's HTTPS base URL; credential = a **token**; machine identity = a **UUID**.
  - `config.yml` mode (since **nc20260310**, https://nyanpass.pages.dev/reference/nc_config/):
    `base-url: "https://api.example.com"`, `token: "..."`, `is-outbound: true`,
    plus `use-ech` / `ech-query-name` (ECH to the panel), port fields
    (`direct-port`, `ws-port`, `tls-port`, `udp-port`, `rev-port`, `connect-*`, `default-weight`).
    "`base-url` 和 `token` 必须存在，否则程序将报错退出". CLI `-u`/`-t` override the file entirely.
  - UUID: `~/.config/.nodeclient_uuid` (errors page uses `/root/.config/.nodeclient_uuid`), overridable
    by env `UUID`; used to allow multiple instances per machine
    (https://nyanpass.pages.dev/reference/nc_environment/ , `/reference/nc_wtf/`).
- No API key/secret beyond this token; no client certificate, no account login. Panel↔node trust is
  token + UUID + HTTPS.

### 3.4 Protocol (this is the part most likely to be misrepresented)

From https://nyanpass.pages.dev/reference/connect/ :
- "nyanpass 采用**自主设计的基于 TCP 的隧道协议**。为模拟互联网主流流量特征，**传输层仅支持 `ws`、`http`、
  `tls` 三种方式**。" — a proprietary TCP tunnel; the three transports are `ws`, `http`, `tls`
  (`ws` is "非完整 ws 协议" = not real WebSocket; `http` is a FakeHTTP variant since nc20250613;
  `tls_simple` = Go TLS carrying the Nyanpass protocol, absorbs the old "realm tls" since nc20240329).
- **QUIC is not a forwarding transport.** UDP handling: native UDP relay (28-byte MTU overhead, light
  encryption) or `udp_over_tcp`. Docs actively discourage UDP/QUIC: "不推荐使用本软件转发 UDP。我们只提供
  '能用' 的 UDP 转发" and (FAQ) "尤其是 QUIC……通常得不偿失".
- There is **no** WebSocket-compatible public protocol, no WireGuard/Shadowsocks/VLESS listener; inbound
  SOCKS/FET/HTTP/TLS can only be *blocked* via `blocked_protocol`.
- Tunnel features: connection multiplexing / 0-RTT reuse, `reverse_group` reverse tunnel
  (`--rev-port`, 20251018+), chained egress (2–3 hops, 20251018+), TLS inbound with SNI rules
  (`tls_inbound_policy`, `tls_reject_empty_sni`, SNI split).
- Node→panel traffic is 上报 (public IP + listen port, traffic stats, probe metrics); the panel
  downlinks config: "节点端部分配置采用联网下发" (https://nyanpass.pages.dev/intro/), and rule push:
  "面板会尝试通过 **grpc** 立即推送给节点端" (https://nyanpass.pages.dev/reference/forward_rule/).

### 3.5 Panel API path conventions (thinly documented)

- REST base: **`/api/v1/`** — troubleshooting step: "访问 `https://您的域名/api/v1/` 应该返回 JSON 数据"
  (https://nyanpass.pages.dev/intro/faq/). Reverse proxy rule: `reverse_proxy /api/*`.
- Payment-plugin endpoints confirm the `/api/v1/order/...` style
  (https://nyanpass.pages.dev/reference/be_pay/ : `/api/v1/order/create-transaction`,
  `/api/v1/order/create-order`).
- WebUI uses WebSocket through the same proxy ("如果你使用 nginx 反代，请自行搜索开启 Websocket 的配置，
  否则探针无法使用", https://nyanpass.pages.dev/intro/install_backend/).
- **No official node-facing API spec.** "nyanpass 暂未有稳定的 API 及其文档"
  (https://nyanpass.pages.dev/reference/personalization/). Exact node endpoints (probe WS path, gRPC
  service names, update endpoints) are **not documented**.

---

## 4. Open source? Checksums? Third-party build warnings?

### 4.1 Source availability / license

- **No open-source claim, no source repo, no license text anywhere on the site.** The product is
  distributed as a single stripped Go binary + a compiled frontend bundle; the frontend source is
  handed out only as a paid/customization perk: "可以进入售后群获取前端界面的源码，自行开发和定制"
  (https://nyanpass.pages.dev/reference/personalization/). Custom deliverables (WHMCS integration kit)
  are also "源码" but only for Lv2 license holders. Backend/node source: **not available** (not documented
  as available, and no license is stated).
- The only "open" phrasing on the site is comparative marketing ("Nyanpass 的隧道转发效率已经比 '友商' 和
  '开源' 好很多了", https://nyanpass.pages.dev/reference/nc_wtf/ ) and a generic remark that private
  protocols' advantage comes from being "小众和闭源" (https://nyanpass.pages.dev/qzzs/protocol/).

### 4.2 Integrity / checksum / signature instructions

- **None.** No SHA-256/MD5, no GPG signature, no `sha256sum -c`, no signed manifest anywhere in the docs
  (full-text search of all 241 sections for 校验/签名/md5/sha returns only TLS/SNI/ALPN "校验").
- [OBS] The only integrity-ish thing that exists is incidental: manifest zip filenames carry a release
  UUID (e.g. `rel_backend_linux_amd64-5a5b3253-5feb-41e8-83df-d262c97eb739.zip`), and that UUID is
  **identical across architectures** for the same release (`5a5b3253-…` for both amd64 and arm64;
  `0e6b2dce-…` for all three node arches) — so it identifies the *release*, not the file bytes.
  R2 also returns MD5-style `ETag`s, but they are not published in the docs.
- Hashes I computed from the official zips (for the analyst's reference, **[OBS]**, not documentation):
  - `rel_nodeclient` (zf-nc20260412, amd64): `e432273ac9d7f29287989f6269ef5c9b8fc1080a365d2879a00973b60441f569`
    (ELF 64-bit x86-64, statically linked, stripped, 22,302,868 bytes; zip 8,706,653 bytes)
  - `rel_backend` (zf-20261022, amd64): `5e2cec5ad33692c73b70da32309b822807e72885eb56448c2b3e59b6cbc0a92e`
    (ELF 64-bit x86-64, statically linked, stripped, 41,578,622 bytes; zip 19,494,651 bytes)

### 4.3 Warnings about third parties / cracked builds

- No explicit anti-piracy/"cracked build" warning exists. The adjacent warnings are:
  - "若您寻找第三方代搭建，对方可能赚取差价甚至**劫持您的授权**，请提前知晓风险。"
    (https://nyanpass.pages.dev/intro/install_backend/) — third-party installers may hijack your license.
  - Third-party tutorials that claim you can run it behind 宝塔/aapanel/1panel: "请关闭本页面，紧跟你的
    第三方教程走，搭建和使用出问题请找写教程的人。" (same page) — i.e. any such guide is unofficial.
  - The installer itself prints: "若您在 [中国商家的机器] 安装面板/节点端，您可能需要考虑：部分主机商可能会
    因此认定您的实例违规……" **[OBS]** (https://dl.nyafw.com/download/nyanpass-install.sh).
  - "请勿在中国服务器安装面板端" / "面板与 宝塔/aapanel/1panel 默认情况下无法共存".

---

## 5. Telemetry, remote update, cloud variant, outbound connections

- **Telemetry:** no analytics/telemetry/埋点 is documented. What *is* documented is operational reporting
  to **your own** panel: public IP + listen port, per-rule traffic (entry node reports; egress does not
  count for rule traffic), probe metrics (CPU/mem/disk/net, `COUNT_INTERFACE`), and "流量信息延缓上报"
  in offline mode (https://nyanpass.pages.dev/reference/connect/ , `/reference/forward_rule/`,
  `/reference/nc_wtf/`). No third-party analytics endpoint is documented.
- **Node → panel only** (plus user-configured payment gateways). Node needs the panel reachable; if not,
  rules keep running and it reconnects ("服务器会主动尝试重连"), with a local offline mode. To fix blocked
  paths the docs offer `NYA_PROXY` (socks5/http/ss/trojan/tuic) and `HTTPS_PROXY`
  (https://nyanpass.pages.dev/reference/nc_environment/), and ECH toward the panel (`use-ech`,
  `ech-query-name`). Blocked node↔panel path is the main failure mode ("上报失败 / dial ... io timeout").
- **Remote update:** yes, documented and one-click from the panel:
  "在'服务器状态'中有升级提示，按照提示下发升级指令" (https://nyanpass.pages.dev/reference/check_version/).
  Requires the node to accept remote exec: `DISABLE_EXECUTE=1` "会导致面板无法下发升级"
  (https://nyanpass.pages.dev/reference/nc_environment/). The node also exposes **WebSSH / remote command
  execution by default**: "软件默认开启了 WebSSH……别人知道面板管理员密码后可以到节点机器执行任意命令"
  (https://nyanpass.pages.dev/reference/node_status/). Offline path: re-run the connect script, choose `u`.
- **Cloud-hosted (SaaS) variant:** documented at
  https://nyanpass.pages.dev/intro/install_backend_cloud/ — panel hosted by the vendor, exposed via a
  **CNAME** like `ny.example.com.saas.xxxxxx.com` (Cloudflare "Full" SSL, WebSocket on; shared server,
  "初装费不可退款", no uptime/speed guarantee). Licensing is still the same 授权码, bound to your domain.
- **Backend's own outbound calls:** the docs do **not** document a license/authorization server URL,
  heartbeat, or call-home behaviour. (Inference, not documentation: because a wrong domain yields 403 and
  an expired key stops the API from serving — see §2.4 — *some* key/domain/expiry check happens, but the
  docs never say where or how often it talks to.) **[OBS]** the official backend binary contains
  `https://api.telegram.org` and a full Telegram-bot client (telebot types such as
  `telebot.PreCheckoutQuery`, `telegram_payment_charge_id`, `telegram_id`, `force_bind_telegram`) — i.e.
  the panel has built-in Telegram bot / Telegram-payments integration. That feature is **not documented**
  on the site (the docs only point to the Telegram channel for sales/support).
  Note: a real deployment's outbound traffic is mostly to your DB (if MySQL/PG), your payment gateway,
  and Telegram if configured.

---

## 6. Discriminators for the suspicious Linux binary

Check these against the sample; each is grounded above.

| Signal | Official product |
|---|---|
| Component names | `rel_backend` (panel) and `rel_nodeclient` (node). No `nodepass` anywhere. |
| Version string | Backend tags `YYYYMMDD` (current `zf-20261022`); node tags `ncYYYYMMDD` (current `zf-nc20260412`). A node binary claiming plain `20261022` mismatches the node stream. |
| CLI | Backend: **flags only** (`-h`, `-key`, `-reset-password`, `-clean N`, `-copy-database`) + env `MIGRATE`/`ADMIN`. Node: flags (`-u`, `-t`, `-o`, `--ws-port`, `--tls-port`, `--rev-port`, `--connect-host`), no subcommands. |
| Paths | `/opt/backend` (+ `config.yml`, `docker-compose.yaml`, `public/`); node `/opt/nyanpass/` (+ `start.sh`, `env.sh`, `rel_nodeclient`, `~/.config/.nodeclient_uuid`). |
| Service | Backend: docker compose service `nya` (`network_mode: host`, image `alpine`). Node: systemd `nyanpass`, `User=root`, `ExecStart=/bin/bash /opt/<name>/start.sh`. |
| Ports | Backend `127.0.0.1:18888` (+443 via Caddy). Node: random by default; `ws-port`/`tls-port`/`rev-port` when set. |
| Config | YAML `config.yml` (backend keys in §2.3; node keys `base-url`/`token`/`is-outbound`/ports). JSON for 设备组 and 转发规则. |
| License | `key`/授权码 bound to **authorized domain + expiry**; wrong domain → 403, expiry → backend won't start (502 on `/api/*`). No machine-id/IP binding documented. |
| Transport | Proprietary TCP tunnel over `ws` / `http` / `tls` only; native UDP or UDP-over-TCP; **no QUIC/WebSocket-standard listener**. |
| Panel API | `/api/v1/` REST (JSON), gRPC push to nodes, WebSocket for the UI. No public node API spec. |
| Distribution | `https://dl.nyafw.com/download/rel_{backend,nodeclient}_linux_<arch>.txt` → `zf-<tag>/<name>-<release-uuid>.zip`; docs at `https://nyanpass.pages.dev/`; Telegram `@nyanpass_tz`. |
| Source/checksums | Closed source, no repo, **no published checksums or signatures** — so a "verified checksum" claim cannot come from official docs. |

---

## 7. Explicit "not documented" list

- Machine-code / machine-id / IP binding of the license (only domain + expiry are documented).
- License server URL, activation API, heartbeat interval, or what the backend sends at startup.
- Any pricing, order flow, or Lv1/Lv2 feature matrix (deferred to Telegram).
- Concrete mirror hostnames behind "自动探测线路 / 海外主线路"; the meaning of the `zf-` prefix.
- Full node CLI flag list and the exact `-h` version output format.
- Node↔panel endpoint paths, gRPC service names, probe WebSocket path, update-manifest format.
- Changelog page (none exists; version deltas are only inferable from inline "版本" notes).
- Any checksum/signature/GPG instructions; any anti-crack or integrity warning.
- Whether the backend reports usage/install statistics anywhere outside the operator's own domain.

---

### Appendix — pages fetched (all HTTP 200, 2026-11-29)

`/` · `/intro/` · `/intro/install_backend/` · `/intro/install_backend_cloud/` · `/intro/update_backend/` ·
`/intro/nodeclient/` · `/intro/faq/` · `/reference/check_version/` · `/reference/be_command/` ·
`/reference/be_config/` · `/reference/be_dg/` · `/reference/forward_rule/` · `/reference/connect/` ·
`/reference/nc_command/` · `/reference/nc_environment/` · `/reference/nc_config/` ·
`/reference/nc_wtf/` · `/reference/node_status/` · `/reference/personalization/` · `/reference/cdn/` ·
`/reference/sni_split/` · `/qzzs/` · `/sitemap.xml` (empty) · `/search/search_index.json` (241 sections).

Non-doc endpoints inspected: `https://dl.nyafw.com/download/nyanpass-install.sh`,
`https://dl.nyafw.com/download/download.sh`, `rel_backend_linux_{amd64,arm64}.txt`,
`rel_nodeclient_linux_{amd64,amd64v3,arm64}.txt`, and the two release zips (hashes in §4.2).
