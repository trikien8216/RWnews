# Firebase Crashlytics Setup

1. Tạo project tại [Firebase Console](https://console.firebase.google.com)
2. Thêm app Android (`com.rwstudio.rwnews`) và iOS
3. Tải `google-services.json` → `mobile/android/app/google-services.json`
4. Tải `GoogleService-Info.plist` → `mobile/ios/Runner/GoogleService-Info.plist`
5. Build release: `flutter build appbundle --release --dart-define=ENABLE_CRASHLYTICS=true`

## Test crash

Trong Settings (debug build có Crashlytics): nhấn "Gửi test crash" → kiểm tra Firebase Console sau 5 phút.

## Slack / Email alerts

Firebase Console → Crashlytics → Integrations → Slack hoặc Email.
