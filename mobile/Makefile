# RWnews Flutter — shortcut commands
# Usage: make <target>

.PHONY: dev prod build-dev build-prod test clean

## Chạy DEV trên thiết bị / emulator
dev:
	flutter run --flavor dev -t lib/main_dev.dart

## Chạy PROD (debug mode, dùng để kiểm tra config prod)
prod:
	flutter run --flavor prod -t lib/main_prod.dart

## Build APK dev (debug)
build-dev-apk:
	flutter build apk --flavor dev -t lib/main_dev.dart --debug

## Build App Bundle PROD (release — cần key.properties)
build-prod:
	flutter build appbundle --flavor prod -t lib/main_prod.dart --release

## Build APK PROD release
build-prod-apk:
	flutter build apk --flavor prod -t lib/main_prod.dart --release --split-per-abi

## Chạy toàn bộ tests
test:
	flutter test

## Code generation (freezed, json_serializable, riverpod)
gen:
	dart run build_runner build --delete-conflicting-outputs

## Xóa build cache
clean:
	flutter clean
	flutter pub get
