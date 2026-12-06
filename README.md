# IOSVIP Key Server — Starter Kit

Backend key licensing + Admin dashboard cho IOSVIPGame. Dùng Cloudflare Workers + D1 (có gói miễn phí; hạn mức và điều khoản có thể thay đổi).

## Có gì trong bộ này
- `GET /health`: kiểm tra server.
- `POST /api/verify`: kiểm tra key và liên kết key với deviceId ở lần kích hoạt đầu tiên.
- `GET /api/admin/keys`: danh sách key (cần Bearer ADMIN_TOKEN).
- `POST /api/admin/keys`: tạo key; `days` là số ngày hoặc chuỗi `"permanent"`.
- `POST /api/admin/keys/:id/revoke`: thu hồi key.
- `/`: trang Admin.

Key lưu dưới dạng SHA-256 hash; plaintext chỉ trả về đúng một lần khi tạo. Admin token phải được giữ bí mật, không đưa vào app iOS.

## Triển khai từ iPhone
Bạn không cần Mac để triển khai backend, nhưng thao tác trên dashboard có thể thuận tiện hơn ở trình duyệt.

1. Tạo tài khoản Cloudflare và mở Workers & Pages.
2. Tạo một D1 database tên `iosvip-keys`.
3. Mở Console của D1 và chạy toàn bộ nội dung `schema.sql`.
4. Tạo một Worker tên `iosvip-key-server`.
5. Trong Worker, thêm binding D1: variable name `DB`, chọn database `iosvip-keys`.
6. Thêm secret `ADMIN_TOKEN` trong Worker Settings → Variables and Secrets. Dùng chuỗi ngẫu nhiên dài, không dùng ví dụ công khai.
7. Dán nội dung `src/index.js` vào Worker editor rồi Deploy.
8. Mở URL Worker. Trang Admin sẽ hiện ra. Nhập đúng `ADMIN_TOKEN`.
9. Thử `GET /health`, rồi tạo một key trong Admin.

Nếu dùng Wrangler trên máy tính sau này: thay `REPLACE_WITH_YOUR_D1_DATABASE_ID` trong `wrangler.toml`, chạy `wrangler d1 execute iosvip-keys --remote --file=./schema.sql`, cấu hình secret `ADMIN_TOKEN`, rồi `wrangler deploy`.

## Gọi API verify
POST `/api/verify`
Content-Type: application/json

{
  "key": "IOSVIP-XXXXXX-XXXXXX-XXXXXX",
  "deviceId": "install-id-generated-by-your-app"
}

Phản hồi thành công:
{
  "ok": true,
  "valid": true,
  "status": "active",
  "expiresAt": 1893456000,
  "message": "Kích hoạt thành công."
}

`deviceId` cần là mã cài đặt ngẫu nhiên do app tạo và lưu trong Keychain. Không dùng ID phần cứng/serial/UDID. Backend này chỉ xác thực quyền sử dụng app companion, không đọc hay điều khiển game.

## Lưu ý bảo mật / vận hành
- Đây là starter kit, chưa có CAPTCHA/rate limiting nâng cao, audit log, phân trang hay luồng reset thiết bị.
- Bổ sung giới hạn request/rate limit trước khi mở công khai.
- Giữ `ADMIN_TOKEN` trong Cloudflare Secret; không nhúng vào Swift app, website public hay ảnh chụp.
- CORS hiện để `*` cho dễ thử; khi có domain riêng, hãy giới hạn origin.
- Free tier có quota và điều kiện thay đổi; kiểm tra bảng giá Cloudflare hiện hành.
- Không thể cam kết uptime/miễn phí vĩnh viễn.
