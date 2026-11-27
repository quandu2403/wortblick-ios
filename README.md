# WortBlick — Học Từ Vựng Tiếng Đức Qua Lock Screen & Widget iOS

Ứng dụng iOS **100% Native SwiftUI + WidgetKit + ActivityKit** dành cho người học tiếng Đức trình độ **Goethe A2** (kèm bộ ôn nhanh **A1 hay quên**, động từ tách và bẫy mạo từ `der/die/das`).

Thiết kế tối ưu cho cài đặt **$0 trực tiếp từ Windows bằng Sideloadly (Apple ID miễn phí)**:
- Không sử dụng **App Groups** hay **Push Notification entitlements** (tránh lỗi ký chứng chỉ bản miễn phí).
- Chữ nổi màn hình khóa dùng `ActivityKit` chạy cục bộ (`pushType: nil`, `.activityBackgroundTint(.clear)`) để hiển thị **nền trong suốt hoàn toàn + full màu RGB** căn lề trái cùng ký hiệu từ điển (`n.`, `adj.`, `v.`).

---

## Cách Build File `.ipa` Miễn Phí Bằng GitHub Actions (Từ Windows)

1. Tạo một repository mới trên GitHub (ví dụ `wortblick-ios`), sau đó đẩy thư mục `WortBlick` lên:
   ```powershell
   cd C:\Users\quand\Desktop\WortBlick
   git add .
   git commit -m "Initial WortBlick Goethe A1-A2 app & widgets"
   git branch -M main
   git remote add origin https://github.com/<USERNAME>/wortblick-ios.git
   git push -u origin main
   ```
2. Vào tab **Actions** trên GitHub → workflow **Build Unsigned WortBlick IPA** sẽ tự chạy trên máy Mac đám mây miễn phí.
3. Khi chạy xong (khoảng 3–5 phút), bấm vào **Artifacts → `WortBlick-unsigned-ipa`** để tải file `WortBlick.ipa` về máy Windows.

---

## Cách Cài Lên iPhone Bằng Sideloadly ($0)

1. Tải & cài **Sideloadly** trên Windows (cần cài **iTunes bản web chính thức** + **iCloud** từ Apple nếu Windows chưa có driver iPhone).
2. Cắm iPhone vào máy tính bằng cáp USB, mở **Sideloadly**:
   - Kéo thả file `WortBlick.ipa` vào Sideloadly.
   - Nhập **Apple ID miễn phí** của bạn và bấm **Start** (lần đầu nhập mật khẩu Apple ID + mã 2FA).
   - Bật **Wi-Fi Sideloading** trong Sideloadly để tự gia hạn ngầm mỗi 7 ngày khi cùng mạng Wi-Fi.
3. Trên iPhone (iOS 17 / 18):
   - Vào **Cài đặt → Cài đặt chung → Quản lý VPN & Thiết bị** → chọn email Apple ID của bạn → **Tin cậy**.
   - Nếu iPhone hỏi bật **Chế độ nhà phát triển (Developer Mode)**: vào **Cài đặt → Quyền riêng tư & Bảo mật → Chế độ nhà phát triển** → bật lên và khởi động lại máy theo hướng dẫn.

---

## Cách Bật Chữ Nổi Màn Hình Khóa & Widget

- **Chữ nổi căn trái trong suốt Full Màu:** Mở app **WortBlick → tab Widgets → chạm "Ghim lên Màn hình khóa"**. Bạn có thể đổi trực tiếp giữa 3 kiểu giải nghĩa: **Song ngữ gọn**, **Việt trau chuốt**, hoặc **Thuần Đức (DaF)** — và bấm biểu tượng xoay tròn `↻` ngay trên màn hình khóa để đổi từ tiếp theo.
- **Widget Màn hình chính (`2×2` & Đố nhanh `4×2`):** Chạm giữ khoảng trống trên màn hình chính iPhone → bấm dấu **`(+)`** góc trên → tìm **WortBlick**.
