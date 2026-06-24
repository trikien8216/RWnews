# iOS Flavor Setup — Hướng dẫn Xcode

Xcode yêu cầu thiết lập thủ công. Thực hiện đúng 1 lần, sau đó `flutter run --flavor dev` sẽ hoạt động.

---

## Bước 1 — Thêm Build Configurations

Mở `ios/Runner.xcworkspace` trong Xcode.

1. Click vào **Runner** (project root, không phải target)
2. Tab **Info** → phần **Configurations**
3. Mặc định có `Debug` và `Release`. Tạo thêm 4 configurations:
   - Duplicate `Debug` → đặt tên `Debug-dev`
   - Duplicate `Debug` → đặt tên `Debug-prod`
   - Duplicate `Release` → đặt tên `Release-dev`
   - Duplicate `Release` → đặt tên `Release-prod`

---

## Bước 2 — Gán xcconfig cho từng Configuration

Với mỗi configuration vừa tạo, gán file xcconfig tương ứng:

| Configuration | xcconfig file              |
| ------------- | -------------------------- |
| Debug-dev     | `Flutter/Debug-dev.xcconfig`   |
| Release-dev   | `Flutter/Release-dev.xcconfig` |
| Debug-prod    | `Flutter/Debug-prod.xcconfig`  |
| Release-prod  | `Flutter/Release-prod.xcconfig` |

Cách gán: click vào từng configuration → cột `Based on Configuration File` → chọn file tương ứng.

---

## Bước 3 — Tạo Schemes

Menu **Product → Scheme → Manage Schemes...**

1. Rename scheme `Runner` thành `prod`
2. Duplicate `prod` → đặt tên `dev`

Với scheme `dev`:
- **Run**: chọn Build Configuration = `Debug-dev`
- **Archive**: chọn Build Configuration = `Release-dev`

Với scheme `prod`:
- **Run**: chọn Build Configuration = `Debug-prod`
- **Archive**: chọn Build Configuration = `Release-prod`

Đánh dấu cả 2 schemes là **Shared** (để commit vào git).

---

## Bước 4 — Verify

```bash
# Dev
flutter run --flavor dev -t lib/main_dev.dart

# Prod
flutter run --flavor prod -t lib/main_prod.dart

# Build IPA prod
flutter build ipa --flavor prod -t lib/main_prod.dart --release
```

App dev sẽ hiển thị tên "RWnews Dev" và có badge cam ở góc phải.
App prod sẽ hiển thị tên "RWnews" và không có badge.
Cả 2 có bundle ID khác nhau → cài song song trên cùng thiết bị được.
