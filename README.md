# Nyanpass rel_backend 20261022 — Audit & Deployment Notes

Tài liệu và script phục vụ **kiểm toán bảo mật** và **triển khai thử nghiệm** binary `rel_backend_20261022` của Nyanpass trên VPS Linux.

> ⚠️ **Không có binary trong repo này.** Bản `rel_backend_20261022` là binary thương mại đã bị patch (crack license) — không được redistribute. Repo chỉ chứa ghi chú kỹ thuật và script cài đặt.

## Nội dung

| File | Mô tả |
|---|---|
| [`docs/BAO_CAO_KIEM_TOAN_rel_backend_20261022.md`](docs/BAO_CAO_KIEM_TOAN_rel_backend_20261022.md) | Báo cáo audit: định dạng ELF/Go, diff 58 byte với bản chính thức, 8 điểm patch, đánh giá mã độc, verdict |
| [`docs/HUONG_DAN_CAI_NYANPASS_VPS.md`](docs/HUONG_DAN_CAI_NYANPASS_VPS.md) | Hướng dẫn cài trên VPS Debian/Ubuntu: systemd, Caddy, Cloudflare, troubleshooting |
| [`docs/nyanpass-official-reference.md`](docs/nyanpass-official-reference.md) | Đối chiếu tài liệu chính thức `nyanpass.pages.dev` và artifact phát hành |
| [`scripts/install_nyanpass.sh`](scripts/install_nyanpass.sh) | Script cài tự động (user không root, systemd hardening, Caddy + TLS) |

## Kết luận audit (tóm tắt)

- File là **ELF64 x86-64, static, stripped, Go 1.26**, bản `rel_backend` chính thức phiên bản `20261022`.
- Khác bản gốc **58 byte tại 8 vị trí trong `.text`**: bỏ qua `AbortWithStatus(403)`, ép getter quyền trả `true`/`≈MaxInt64`, ép tham số về 0, stub 1 hàm.
- **Không phát hiện mã độc**: không C2, không backdoor, không miner, không đánh cắp dữ liệu; `.rodata`/`.data` giống bản gốc 100%.
- Kết luận: **dùng được nhưng cần cách ly** — là bản crack bản quyền, không phải trojan.

## Cài nhanh

```bash
# trên VPS (amd64), sau khi đã copy binary lên /root
bash install_nyanpass.sh /root/rel_backend_20261022 panel.example.com
```

Xem chi tiết trong [`docs/HUONG_DAN_CAI_NYANPASS_VPS.md`](docs/HUONG_DAN_CAI_NYANPASS_VPS.md).

## Yêu cầu hệ thống

- Linux **x86_64** (binary không hỗ trợ arm64)
- Debian 12/13 hoặc Ubuntu 22.04/24.04
- Domain + Cloudflare (SSL **Full (strict)**)
- Port 22/80/443 mở

## Miễn trừ trách nhiệm

Tài liệu phục vụ mục đích nghiên cứu bảo mật và vận hành hệ thống cá nhân. Việc sử dụng phần mềm thương mại không có license là trách nhiệm của người dùng. Không phân phối lại binary trong repo này.

## Tham chiếu

- Tài liệu chính thức: <https://nyanpass.pages.dev/>
- Kênh hỗ trợ: Telegram `@nyanpass_tz`
