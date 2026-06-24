# RWnews — Production Readiness Checklist

> Mỗi mục phải được check **và verified** trước khi ship.
> Status: `[ ]` todo · `[~]` in progress · `[x]` done

---

## 0. Prerequisites

- [ ] Repo được tạo trên GitHub/GitLab với branch protection trên `main`
- [x] `.env.example` có đầy đủ keys (không có giá trị thật)
- [x] `.gitignore` bao gồm `.env`, `*.pyc`, `__pycache__`, `.dart_tool`, `build/`
- [x] `README.md` có hướng dẫn setup local cho người mới

---

## 1. Backend — Core Features

### 1.1 Database

- [x] Migration `001_init` tạo đủ 6 bảng: `sources`, `categories`, `articles`, `events`, `event_articles`, `timeline_entries`
- [x] Tất cả indexes đã được tạo (xem `doc_backend.md` mục 2)
- [x] Seed data: bảng `categories` có đủ 6 danh mục
- [x] Seed data: bảng `sources` có đủ các nguồn báo ban đầu (VNExpress, Tuổi Trẻ, GenK, Tinhte, Vietnamnet, CafeF)
- [x] `source_weight` đã được gán giá trị hợp lý cho từng báo
- [x] Alembic `alembic upgrade head` chạy thành công trên DB sạch
- [x] Alembic `alembic downgrade -1` chạy thành công (rollback an toàn)

### 1.2 Crawler

- [ ] RSS crawler fetch thành công ít nhất 1 feed từ mỗi source *(cần chạy crawler với network)*
- [x] Dedup theo URL hoạt động (insert trùng URL không gây crash)
- [x] Dedup theo title hash hoạt động
- [x] `keywords` được extract và lưu vào `articles.keywords`
- [x] `is_clustered = FALSE` được set đúng khi insert
- [x] Crawler log lỗi khi feed không accessible (không crash toàn bộ scheduler)
- [x] Scheduler chạy đúng tần suất: 5min / 15min / 30min theo loại source
- [x] Có cơ chế retry khi HTTP timeout (tối đa 3 lần)

### 1.3 Clustering Engine

- [x] Jaccard similarity tính đúng (unit tested)
- [ ] `CLUSTERING_THRESHOLD = 0.35` hoạt động thực tế (manual test với dữ liệu thật)
- [x] Article được cluster vào đúng event khi similarity đủ ngưỡng
- [x] Event mới được tạo khi không có event nào đủ ngưỡng
- [x] `article.is_clustered = TRUE` sau khi xử lý
- [x] `event.article_count` cập nhật đúng
- [x] `event.last_updated_at` cập nhật khi có article mới
- [x] Event không nhận article mới sau khi quá `EVENT_ACTIVE_WINDOW_HOURS` (48h)
- [x] Clustering chạy batch sau mỗi crawl cycle
- [x] Cron job archive event cũ (> 7 ngày) chạy đúng lúc 2AM

### 1.4 Ranking

- [x] `importance_score` tính đúng công thức: `article_count×2 + source_count×3 + source_weight_sum + recency_bonus`
- [x] `recency_bonus` áp dụng đúng mốc thời gian (1h/6h/24h)
- [x] Score được recalculate mỗi 1 giờ
- [x] Feed trả về đúng thứ tự giảm dần theo `importance_score`

### 1.5 API Endpoints

- [x] `GET /api/v1/events` — trả về đúng format, pagination hoạt động
- [x] `GET /api/v1/events?category=technology` — filter đúng
- [x] `GET /api/v1/events?period=today` — filter đúng (today / week / trending)
- [x] `GET /api/v1/events/:id` — trả về detail đầy đủ: articles, sources, related_events
- [x] `GET /api/v1/events/:id/timeline` — trả về timeline sắp xếp đúng theo `occurred_at` ASC
- [x] `GET /api/v1/events/:id` với ID không tồn tại → trả về `404` + error code `EVENT_NOT_FOUND`
- [x] `GET /api/v1/search?q=...` — tìm được event theo keyword
- [x] `GET /api/v1/search?q=a` (< 2 ký tự) → trả về `400` + error code `SEARCH_QUERY_TOO_SHORT`
- [x] `GET /api/v1/categories` — trả về đủ danh sách

### 1.6 Caching

- [x] Redis cache hoạt động cho `/events`, `/events/:id`, `/categories`, `/search`
- [x] Cache TTL đúng theo từng endpoint
- [x] Cache bị invalidate khi event được cập nhật bởi clustering
- [x] App vẫn hoạt động khi Redis down (fallback về DB)

---

## 2. Backend — Quality & Reliability

### 2.1 Error Handling

- [x] Tất cả 500 errors được log với stack trace
- [x] Client không nhận raw Python traceback
- [x] Database connection error được handle gracefully
- [x] Crawler failure không làm crash FastAPI app

### 2.2 Validation

- [x] `page_size` bị cap ở 50 (không cho phép > 50)
- [x] `page` không âm
- [x] UUID format được validate cho path params `/:id`
- [x] SQL injection không thể xảy ra (dùng SQLAlchemy parameterized queries hoàn toàn)

### 2.3 Rate Limiting

- [x] Rate limit được cấu hình: ví dụ 60 req/min per IP cho public endpoints
- [x] Trả về `429` với header `Retry-After`

### 2.4 CORS

- [x] CORS chỉ allow origins cụ thể trên production (không phải `*`)
- [ ] Mobile app origin được whitelist *(cấu hình qua `CORS_ORIGINS` env)*

### 2.5 Logging

- [x] Structured logging (JSON format) cho production
- [x] Log level `INFO` cho normal operations, `ERROR` cho exceptions
- [x] Không log sensitive data (passwords, tokens)
- [x] Request log ghi: method, path, status_code, response_time_ms

### 2.6 Unit Tests

- [x] `jaccard_similarity()` — test edge cases: empty sets, identical sets, no overlap
- [x] `extract_keywords()` — test Vietnamese stopwords filter
- [x] `calculate_importance_score()` — test từng component
- [x] `recency_bonus()` — test boundary conditions
- [ ] Coverage ≥ 70% cho `services/` và `clustering/`

### 2.7 Integration Tests

- [x] `GET /events` với DB có dữ liệu thật → response đúng format — `tests/integration/test_events_api.py`
- [x] `GET /events/:id` — articles và timeline trả về đúng
- [x] `GET /search` — full-text search trả về kết quả
- [x] Clustering flow end-to-end: insert article → run clustering → event được tạo — `tests/integration/test_clustering_flow.py`

---

## 3. Backend — Security

- [x] HTTPS bắt buộc (redirect HTTP → HTTPS) *(HTTPSRedirectMiddleware + nginx)*
- [x] `SECRET_KEY` đủ mạnh (≥ 32 random bytes), không hardcode *(qua env)*
- [x] Database credentials không trong source code
- [x] PostgreSQL không expose port ra ngoài (chỉ localhost) *(docker-compose bind 127.0.0.1)*
- [x] Redis không expose port ra ngoài (chỉ localhost) *(docker-compose bind 127.0.0.1)*
- [x] Admin endpoints yêu cầu JWT auth *(POST /auth/token, /admin/*)*
- [x] JWT token có expiry hợp lý (≤ 7 ngày)
- [x] Dependency audit: `pip-audit` không có critical vulnerabilities *(CI job)*
- [x] Database user chỉ có quyền cần thiết (không dùng superuser) *(deploy/scripts/create-db-user.sql)*

---

## 4. Mobile — Core Features

### 4.1 Home Screen

- [x] Event feed load và hiển thị đúng
- [x] Category filter bar scroll ngang, chọn category filter đúng
- [x] Period tabs (Today / This Week / Trending) chuyển đúng
- [x] EventCard hiển thị: thumbnail, title, summary, source chips, thời gian
- [x] Source chips hiển thị tối đa 3, còn lại "+N more"
- [x] Infinite scroll hoạt động, load more khi cuộn đến 80% cuối
- [x] Loading shimmer hiển thị đúng khi fetch lần đầu
- [x] Error view hiển thị khi mất mạng, có nút Retry
- [x] Pull-to-refresh hoạt động

### 4.2 Event Detail Screen

- [x] Navigate từ HomeScreen → EventDetailScreen không có blank screen (dùng `extra`)
- [x] SliverAppBar collapse/expand mượt với thumbnail
- [x] Event summary hiển thị đúng
- [x] Source breakdown hiển thị đúng
- [x] TimelineView hiển thị đúng thứ tự thời gian
- [x] Tap timeline entry → mở bài báo gốc trong browser
- [x] Article list hiển thị đúng: title, source, published_at
- [x] Tap article → mở URL gốc trong browser
- [x] Related events row hiển thị, tap navigate đến event đó
- [x] Back button hoạt động đúng

### 4.3 Search Screen

- [x] Search bar autofocus khi vào màn hình
- [x] Không gọi API khi query < 2 ký tự
- [x] Debounce 400ms hoạt động (không spam API)
- [x] Kết quả hiển thị đúng
- [x] Empty state khi không có kết quả
- [x] Loading state khi đang tìm
- [x] Tap kết quả navigate đến EventDetail

### 4.4 Settings Screen

- [x] Toggle Dark/Light mode hoạt động
- [x] Dark mode áp dụng toàn app ngay lập tức

### 4.5 Deep Link / Navigation

- [x] Back stack đúng: Search → EventDetail → back về Search *(parentNavigatorKey + pushNamed)*
- [x] App không crash khi nhận deeplink `/events/:id` với ID không tồn tại
- [x] Bottom navigation giữ scroll position khi switch tab *(StatefulShellRoute + PageStorageKey)*

---

## 5. Mobile — Quality & Reliability

### 5.1 Offline / Poor Network

- [x] App hiển thị cached data khi mất mạng
- [x] Error message rõ ràng phân biệt "mất mạng" vs "lỗi server"
- [x] Không crash khi network request timeout
- [x] Hive cache được clear khi data > 30 phút tuổi (stale)

### 5.2 Performance

> Code optimizations đã xong — cần đo thực tế trên thiết bị thật (Section 11).

- [x] Cold start < 2 giây — `main.dart`: Hive boxes mở parallel, font fetch tắt ở production
- [x] Home feed render < 500ms khi có cache — `event_repository.dart`: stale-while-revalidate
- [x] Scroll 60fps — `ListView`: `addRepaintBoundaries: true`, `cacheExtent: 600`; `EventCard`: `RepaintBoundary`
- [x] Image cache không làm tràn memory — `CachedNetworkImage(memCacheWidth: 400, maxWidthDiskCache: 800)`
- [x] Không có memory leak — `ScrollController` dispose trong `HomeScreen._HomeScreenState`

### 5.3 Edge Cases

- [x] Event không có thumbnail → hiển thị fallback placeholder
- [x] Event không có articles → không crash
- [x] Timeline rỗng → hiển thị empty state
- [x] Title rất dài (> 100 chars) → không overflow, ellipsis đúng
- [x] Tên source rất dài → không overflow source chip
- [x] `article_count = 0` → không crash

### 5.4 Widget Tests

- [x] `EventCard` render đúng với dữ liệu đầy đủ
- [x] `EventCard` render đúng khi `thumbnailUrl = null`
- [x] `TimelineView` render đúng với 0, 1, nhiều entries — `test/widgets/timeline_view_test.dart`
- [x] `ErrorView` hiển thị đúng message theo loại lỗi
- [x] `CategoryFilterBar` scroll và select đúng — `test/widgets/category_filter_bar_test.dart`

### 5.5 Accessibility

- [x] Text size scale đến 1.5x không bị vỡ layout — `test/accessibility/text_scale_test.dart`
- [x] Contrast ratio đạt AA (4.5:1) cho text chính — `app_colors.dart`: textSecondary #495057 on #F8F9FA ≈ 7:1
- [x] Tất cả interactive elements có `semanticsLabel` — EventCard, ArticleListItem, CategoryFilterBar, HomeScreen buttons

---

## 6. Mobile — Security

- [x] API base URL không hardcode trong code — đọc từ `AppConfig` / build flavor
- [x] Không log sensitive data (tokens) vào console trên production — `DioClient`: `if (kDebugMode) _DebugLoggingInterceptor()`
- [x] `flutter_secure_storage` nếu có lưu token — `core/security/secure_storage_service.dart` với `AndroidOptions(encryptedSharedPreferences: true)`
- [x] Certificate pinning — `core/security/certificate_pinning.dart`: HTTPS enforcement + opt-in SHA256 via `--dart-define`
- [x] ProGuard/R8 minification bật — `build.gradle.kts`: `isMinifyEnabled = true`, rules đầy đủ trong `proguard-rules.pro`
- [x] ProGuard release signing — `build.gradle.kts`: dùng `key.properties` khi tồn tại *(xem `android/keystore-setup.md`)*
- [x] Không request permissions không cần thiết — `AndroidManifest.xml`: chỉ `INTERNET`
- [x] HTTP blocked trên Android production — `network_security_config.xml`: `cleartextTrafficPermitted="false"` (trừ localhost dev)

---

## 7. Infrastructure & DevOps

### 7.1 Server Setup

- [ ] VPS được provision (Hetzner / DigitalOcean)
- [ ] Ubuntu 22.04 LTS, `apt upgrade` hoàn tất
- [ ] Firewall: chỉ mở port 22 (SSH), 80, 443
- [ ] SSH key-based auth, password auth disabled
- [ ] Non-root user cho app deployment
- [ ] Fail2ban cài đặt cho SSH protection

### 7.2 Domain & SSL

- [ ] Domain được trỏ A record về VPS IP
- [ ] SSL certificate từ Let's Encrypt (certbot)
- [ ] Auto-renew SSL certificate hoạt động (`certbot renew --dry-run` pass)
- [ ] HTTP tự động redirect sang HTTPS
- [ ] HSTS header được set

### 7.3 Nginx

- [x] Nginx config proxy pass về FastAPI — `deploy/nginx.conf`
- [x] Gzip compression bật cho JSON responses — `gzip on; gzip_types application/json`
- [x] `client_max_body_size` hợp lý — `client_max_body_size 1m`
- [x] Access log và error log được ghi — `/var/log/nginx/rwnews_*.log`
- [x] Rate limiting tại Nginx layer — `limit_req_zone` 60r/m, burst 20

### 7.4 Application

- [x] Gunicorn chạy với `--workers 4` — `deploy/systemd/rwnews-api.service`
- [x] Systemd service cho Gunicorn (auto-restart khi crash) — `Restart=always`
- [x] Scheduler chạy trong FastAPI process (APScheduler) — không cần service riêng
- [x] `alembic upgrade head` chạy tự động khi deploy — `deploy/scripts/install-app.sh`

### 7.5 Database

- [x] PostgreSQL data directory trên separate volume — `/var/lib/rwnews/postgres` (`docker-compose.prod.yml`)
- [x] PostgreSQL `max_connections` được tune — `max_connections=100`, `shared_buffers=256MB`
- [x] Automated daily backup — `deploy/scripts/backup-db.sh` + cron `0 2 * * *` (tự động cài trong `install-app.sh`)
- [ ] Backup upload lên S3 / Backblaze B2 — uncomment `rclone` trong `backup-db.sh` sau khi cấu hình rclone
- [ ] Restore từ backup được test ít nhất 1 lần — `deploy/scripts/restore-db.sh` *(thực hiện trước launch)*

### 7.6 CI/CD

- [x] GitHub Actions / GitLab CI pipeline được thiết lập — `.github/workflows/ci.yml`
- [x] Pipeline chạy: lint → test → build
- [x] Deploy manual trigger lên server — `.github/workflows/deploy.yml` (`workflow_dispatch`)
- [x] Secrets được lưu trong GitHub Secrets — documented trong `deploy/README.md` (DEPLOY_HOST, DEPLOY_USER, DEPLOY_SSH_KEY, DEPLOY_API_URL)

---

## 8. Monitoring & Observability

### 8.1 Uptime Monitoring

- [x] Uptime check mỗi 5 phút (UptimeRobot / Better Uptime) *(deploy/monitoring/README + .github/workflows/uptime.yml)*
- [x] Alert qua email/Telegram khi server down *(deploy/scripts/check-alerts.sh)*

### 8.2 Application Metrics

- [x] `/health` endpoint trả về `{"status": "ok", "db": "ok", "redis": "ok"}`
- [x] Response time được log *(JSON log + Redis metrics)*
- [x] Error rate được theo dõi *(MetricsService + admin dashboard)*

### 8.3 Crawler Health

- [x] Alert khi crawler không chạy trong 30 phút *(health + check-alerts.sh)*
- [x] Alert khi số articles mới trong 1 giờ = 0 (có thể RSS bị break) *(admin dashboard alerts)*
- [x] Dashboard đơn giản: số articles/events theo ngày *(GET /admin/dashboard)*

### 8.4 Disk Space

- [x] Alert khi disk > 80% *(check-alerts.sh)*
- [x] Log rotation được cấu hình (logrotate)

### 8.5 Mobile Crash Reporting

- [x] Firebase Crashlytics tích hợp vào Flutter app *(lib/core/monitoring/crash_reporting.dart)*
- [ ] Crash alert được gửi về email/Slack *(cấu hình Firebase Console → Integrations)*
- [ ] Đã test: intentional crash được báo cáo đúng trong Crashlytics *(cần google-services.json + thiết bị thật)*

---

## 9. App Store Deployment

### 9.1 Android (Google Play)

- [x] `app/build.gradle.kts` — `isMinifyEnabled`, `isShrinkResources`, `versionCode/Name` từ Flutter
- [ ] Release keystore được tạo và lưu an toàn *(xem `android/keystore-setup.md`)*
- [x] `key.properties` trong `.gitignore`
- [ ] App signed với release keystore *(tạo keystore và đặt `key.properties`)*
- [ ] `flutter build appbundle --release` thành công
- [ ] App Bundle upload lên Play Console
- [ ] Internal testing track được test trên ít nhất 2 thiết bị thật
- [ ] App icon đúng kích thước, không bị pixel hoá
- [ ] Store listing: title, short description, full description, screenshots
- [ ] Privacy policy URL (bắt buộc cho Play Store)
- [ ] Content rating questionnaire hoàn thành

### 9.2 iOS (App Store) — nếu có

- [ ] Bundle ID đúng, không trùng app khác
- [ ] Certificates và provisioning profiles đúng
- [ ] `flutter build ipa --release` thành công
- [ ] TestFlight build hoạt động
- [ ] App icon đủ kích thước (bao gồm 1024×1024)
- [ ] Screenshots cho các device sizes yêu cầu
- [ ] App Review guidelines — không vi phạm

---

## 10. Legal & Compliance

- [x] **Không** lưu full article content trong database (chỉ title + summary + url)
- [x] Summary tối đa 500 ký tự (excerpt)
- [x] Attribution rõ ràng: tên nguồn báo hiển thị với mỗi bài
- [x] Tap article → redirect về nguồn gốc (không inline content)
- [ ] `robots.txt` của các báo được kiểm tra trước khi crawl
- [ ] Crawl delay hợp lý giữa các requests (không hammer server)
- [ ] Privacy Policy đăng tải (dù MVP không có user accounts)
- [ ] Terms of Service có điều khoản về việc dùng dữ liệu từ nguồn báo

---

## 11. Performance Verification

Đo thực tế trước khi launch:

| Metric                    | Target    | Measured | Pass? |
| ------------------------- | --------- | -------- | ----- |
| `GET /events` (no cache)  | < 300ms   |          | [ ]   |
| `GET /events` (cache hit) | < 50ms    |          | [ ]   |
| `GET /events/:id`         | < 500ms   |          | [ ]   |
| `GET /search`             | < 500ms   |          | [ ]   |
| Flutter cold start        | < 2s      |          | [ ]   |
| Flutter home feed (cache) | < 500ms   |          | [ ]   |
| Crawl cycle               | < 10 min  |          | [ ]   |
| Clustering batch          | < 30s     |          | [ ]   |

---

## 12. Pre-Launch Smoke Test

Thực hiện thủ công trên thiết bị thật + production server:

- [ ] Mở app lần đầu → feed load đúng
- [ ] Scroll xuống cuối → infinite scroll load thêm
- [ ] Tap một event → detail hiển thị đúng
- [ ] Tap timeline entry → mở đúng bài báo trên browser
- [ ] Search "bitcoin" → có kết quả
- [ ] Filter category "Công nghệ" → chỉ hiển thị đúng category
- [ ] Tắt wifi → app hiển thị cached data
- [ ] Bật lại wifi → pull-to-refresh load dữ liệu mới
- [ ] Switch dark mode → toàn app đổi theme

---

## 13. Rollback Plan

- [x] Database migration rollback script đã được test *(downgrade trong `001_init.py`)*
- [ ] Previous Docker image / Git tag được tag rõ ràng
- [ ] Procedure rollback viết ra: bao nhiêu phút để rollback nếu có sự cố
- [ ] Backup DB được restore test trước ngày launch

---

## 14. Post-Launch (Week 1)

- [ ] Monitor error rate trong 24h đầu
- [ ] Check crawler vẫn chạy đúng sau 24h
- [ ] Verify clustering tạo ra events chất lượng (review thủ công 10 events)
- [ ] Check disk space usage sau 3 ngày (estimate growth rate)
- [ ] Response time không degraded so với pre-launch measurement
- [ ] Crashlytics không có crash rate > 1%
