# Android Release Keystore Setup

## Tạo keystore (làm 1 lần duy nhất)

```bash
keytool -genkey -v \
  -keystore rwnews-release.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias rwnews
```

## Tạo file key.properties

Tạo `mobile/android/key.properties` (KHÔNG commit vào git):

```properties
storePassword=<mật khẩu keystore>
keyPassword=<mật khẩu key alias>
keyAlias=rwnews
storeFile=../../rwnews-release.jks
```

## Lưu trữ an toàn

- Keystore file: lưu ở nơi an toàn ngoài repo (password manager, secure vault)
- Backup keystore: nếu mất sẽ không thể update app trên Play Store
- CI/CD: upload keystore lên GitHub Secrets dưới dạng base64:
  ```bash
  base64 -i rwnews-release.jks | pbcopy  # macOS
  ```
  Thêm secrets:
  - `KEYSTORE_BASE64` — nội dung base64
  - `KEYSTORE_PASSWORD` — storePassword
  - `KEY_PASSWORD` — keyPassword
  - `KEY_ALIAS` — rwnews

## Build release APK / Bundle

```bash
# App Bundle (Play Store)
flutter build appbundle --release

# APK (direct install)
flutter build apk --release
```
