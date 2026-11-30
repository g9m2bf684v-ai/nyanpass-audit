#!/usr/bin/env bash
# =============================================================================
#  Cài đặt Nyanpass rel_backend (bản 20261022) trên VPS Debian/Ubuntu amd64
#  - Chạy bằng root:  bash install_nyanpass.sh /root/rel_backend_20261022 [domain]
#  - Không truyền domain: chỉ dựng backend + frontend, nghe 127.0.0.1:18888
#  - Có domain: tự cài Caddy + TLS + reverse proxy
# =============================================================================
set -euo pipefail

BIN_SRC="${1:-/root/rel_backend_20261022}"
DOMAIN="${2:-}"
INSTALL_DIR="/opt/backend"
SVC="nyanpass"
RUN_USER="nyan"
EXPECTED_SHA="83154f74699690a8730778adfb30c86c6644091e18a9f0a4591bf92ba963f9f0"
MANIFEST="https://dl.nyafw.com/download/rel_backend_linux_amd64.txt"

log()  { printf '\033[32m[+]\033[0m %s\n' "$*"; }
warn() { printf '\033[33m[!]\033[0m %s\n' "$*"; }
die()  { printf '\033[31m[x]\033[0m %s\n' "$*" >&2; exit 1; }

# ---------- 0. Kiểm tra môi trường ----------
[ "$(id -u)" -eq 0 ] || die "Phải chạy bằng root."
case "$(uname -m)" in
  x86_64|amd64) ;;
  *) die "Binary này chỉ hỗ trợ x86_64/amd64. VPS của bạn là $(uname -m)." ;;
esac
[ -f "$BIN_SRC" ] || die "Không thấy file binary: $BIN_SRC
Hãy scp từ máy bạn lên trước:
  scp rel_backend_20261022 root@<IP>:/root/rel_backend_20261022"

log "Cài dependency..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq curl unzip ca-certificates chrony gnupg >/dev/null

# Đồng bộ thời gian (bắt buộc với panel)
systemctl enable --now chrony >/dev/null 2>&1 || true

# ---------- 1. User + thư mục ----------
if ! id "$RUN_USER" >/dev/null 2>&1; then
  log "Tạo user hệ thống '$RUN_USER'..."
  useradd -r -s /usr/sbin/nologin -d "$INSTALL_DIR" "$RUN_USER"
fi
mkdir -p "$INSTALL_DIR"
install -m 0750 -o "$RUN_USER" -g "$RUN_USER" "$BIN_SRC" "$INSTALL_DIR/rel_backend"

SUM="$(sha256sum "$INSTALL_DIR/rel_backend" | awk '{print $1}')"
if [ "$SUM" = "$EXPECTED_SHA" ]; then
  log "SHA-256 khớp bản đã kiểm toán: $SUM"
else
  warn "SHA-256 KHÔNG khớp: $SUM"
  warn "File có thể khác bản đã audit — dừng lại nếu bạn không rõ nguồn gốc."
fi

# ---------- 2. Tải frontend + static (bỏ qua zip backend chính thức) ----------
TMP="$(mktemp -d)"
cleanup() { rm -rf "$TMP"; }
trap cleanup EXIT

log "Lấy manifest phiên bản..."
if ! curl -fsSL --connect-timeout 15 "$MANIFEST" -o "$TMP/manifest.txt"; then
  die "Không tải được manifest. Nếu VPS bị chặn dl.nyafw.com, hãy tải tay 2 file
public-*.zip và static-*.zip rồi đặt vào $INSTALL_DIR (xem hướng dẫn)."
fi

while read -r line; do
  [ -z "$line" ] && continue
  case "$line" in
    *rel_backend_linux_*) continue ;;            # KHÔNG tải đè binary của bạn
    *public-*.zip|*static-*.zip) ;;
    *) continue ;;
  esac
  fname="$(basename "$line")"
  log "Tải $fname ..."
  curl -fsSL --connect-timeout 20 "https://dl.nyafw.com/download/$line" -o "$TMP/$fname"
  unzip -oq "$TMP/$fname" -d "$INSTALL_DIR"
done < "$TMP/manifest.txt"

[ -f "$INSTALL_DIR/public/index.html" ] || warn "Không thấy public/index.html — frontend có thể chưa đủ."
chown -R "$RUN_USER:$RUN_USER" "$INSTALL_DIR"
find "$INSTALL_DIR/public" -type d -exec chmod 755 {} + 2>/dev/null || true
find "$INSTALL_DIR/public" -type f -exec chmod 644 {} + 2>/dev/null || true

# ---------- 3. config.yml ----------
if [ ! -f "$INSTALL_DIR/config.yml" ]; then
  log "Tạo config.yml tối thiểu..."
  cat > "$INSTALL_DIR/config.yml" <<'YAML'
# Nyanpass backend - cấu hình tối thiểu
database-path: "sqlite3://data.db"
listen: 127.0.0.1:18888
key: "local-build"
YAML
fi
chown "$RUN_USER:$RUN_USER" "$INSTALL_DIR/config.yml"
chmod 600 "$INSTALL_DIR/config.yml"

# ---------- 4. Khởi tạo DB + admin lần đầu ----------
if [ ! -f "$INSTALL_DIR/data.db" ]; then
  log "MIGRATE=1: khởi tạo database và tài khoản admin..."
  cd "$INSTALL_DIR"
  set +e
  timeout 120 runuser -u "$RUN_USER" -- env HOME="$INSTALL_DIR" MIGRATE=1 ADMIN="admin" \
      ./rel_backend > /root/nyanpass-init.log 2>&1
  set -e
  log "Log khởi tạo: /root/nyanpass-init.log"
  grep -aiE 'admin|password|passwd|账号|密码' /root/nyanpass-init.log | tail -5 || true
  chown -R "$RUN_USER:$RUN_USER" "$INSTALL_DIR"
else
  log "Đã có data.db — bỏ qua migrate."
fi

# ---------- 5. systemd (không root + hardening) ----------
log "Tạo systemd unit $SVC..."
cat > "/etc/systemd/system/$SVC.service" <<UNIT
[Unit]
Description=Nyanpass backend (rel_backend 20261022)
After=network-online.target chrony.service
Wants=network-online.target

[Service]
Type=simple
User=$RUN_USER
Group=$RUN_USER
WorkingDirectory=$INSTALL_DIR
ExecStart=$INSTALL_DIR/rel_backend
Restart=always
RestartSec=3
TimeoutStopSec=10
KillSignal=SIGINT

# --- hardening ---
NoNewPrivileges=yes
PrivateTmp=yes
PrivateDevices=yes
ProtectSystem=strict
ProtectHome=yes
ProtectKernelTunables=yes
ProtectKernelModules=yes
ProtectControlGroups=yes
ReadWritePaths=$INSTALL_DIR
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
UNIT

systemctl daemon-reload
systemctl enable --now "$SVC"
sleep 2
systemctl --no-pager --lines=10 status "$SVC" || true

# ---------- 6. Kiểm tra ----------
echo
log "Cổng đang nghe:"
ss -lntp | grep -E ':18888' || warn "Chưa thấy 18888 — xem: journalctl -u $SVC -n 100"

log "Thử gọi API nội bộ:"
curl -s -o /dev/null -w '  HTTP %{http_code}\n' http://127.0.0.1:18888/api/v1/ || true

# ---------- 7. Caddy (tuỳ chọn) ----------
if [ -n "$DOMAIN" ]; then
  log "Cài Caddy + TLS cho $DOMAIN ..."
  if ! command -v caddy >/dev/null 2>&1; then
    curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/gpg.key' \
      | gpg --dearmor -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
    curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt' \
      > /etc/apt/sources.list.d/caddy-stable.list
    apt-get update -qq
    apt-get install -y -qq caddy >/dev/null
  fi
  cat > /etc/caddy/Caddyfile <<CADDY
$DOMAIN {
    encode gzip

    handle /api/* {
        header Cache-Control "no-store"
        reverse_proxy 127.0.0.1:18888
    }

    handle {
        root * $INSTALL_DIR/public
        try_files {path} /index.html
        file_server
    }
}
CADDY
  systemctl enable --now caddy >/dev/null 2>&1 || true
  systemctl reload caddy 2>/dev/null || systemctl restart caddy
  log "Mở https://$DOMAIN (DNS phải trỏ về IP này, port 80/443 phải mở)."
fi

cat <<EOF

==================== HOÀN TẤT ====================
Thư mục     : $INSTALL_DIR
Binary      : $INSTALL_DIR/rel_backend
Config      : $INSTALL_DIR/config.yml
Dịch vụ     : systemctl status|restart|stop $SVC
Log         : journalctl -u $SVC -f
API nội bộ  : http://127.0.0.1:18888/api/v1/
Tài khoản   : xem /root/nyanpass-init.log (hoặc đăng nhập admin / mật khẩu đã in)

Việc cần làm tiếp:
  1. Đổi mật khẩu admin ngay sau khi đăng nhập.
  2. Mở firewall 80/443 (nếu dùng domain); KHÔNG mở 18888 ra Internet.
  3. Backup định kỳ: $INSTALL_DIR/data.db + config.yml
  4. Xem hướng dẫn hardening/egress trong báo cáo audit.
==================================================
EOF
