# Test — file nào canh gì, viết test thế nào

Quy tắc bắt buộc: `CLAUDE.md` § Test. File này là bảng tra và mẫu cách viết (copy pattern từ file mẫu).

## File test (gốc `test/`)

| Phần | File |
|---|---|
| Quy tắc phụ thuộc giữa các tầng (`CLAUDE.md` § Quy tắc phụ thuộc) | `architecture_test.dart` |
| `BaseViewModel`, `viewModel()`/`listen()` | `core/base/base_view_model_test.dart` |
| `BasePage` + `run`: vòng đời (cả `onAppearedPage`/`onDisappearedPage`: dialog, push/pop, tab ẩn), loading, dialog lỗi, lỗi nào được `reportError`, request huỷ, đổi ngôn ngữ / tham số route, semantics và bàn phím (overlay, chạm ngoài), `hasUseSafeArea` | `core/base/base_page_test.dart` |
| `localeProvider`, `themeProvider` · `showAppDialog` | `core/settings/app_settings_test.dart` · `core/widgets/dialog/app_dialog_test.dart` |
| `DioInterceptor` + `AuthSession` (phiên của request, refresh dùng chung, đăng nhập/đăng xuất giữa lúc refresh): `CLAUDE.md` § Auth & token, header, mất mạng/huỷ/lỗi file | `data/services/interceptors/dio_interceptor_test.dart` |
| `LoggerInterceptor`: chỉ method/URL/status, không body, header, query | `data/services/interceptors/logger_interceptor_test.dart` |
| `AuthRepository` + `AuthSession` (token, `startSession`, `isLoggedIn`, storage lỗi, thứ tự ghi/xoá, `sessionEnded`), `DemoAuthRepository` | `data/repositories/auth/auth_repository_test.dart` |
| `App` như `main.dart` chạy (cả hết phiên → Login qua `routerProvider`, màu brand vào theme) · router (màn đầu, deep link, param, guard, hết phiên) | `app_test.dart` · `app_router_test.dart` |
| Cấu hình native + `launch.json` ↔ `dart_defines` ↔ `ENV` ↔ flavor · ARB ↔ `CFBundleLocalizations` · mọi ARB cùng tập key | `platform_config_test.dart` |
| `Dependence`, `AppFlavor.fromEnv` (cả `--flavor` khớp `ENV`) | `core/di/dependence_test.dart`, `core/config/app_flavor_test.dart` |
| `SharePreference` (giá trị khác kiểu → `null`) | `data/services/storage/share_preference_test.dart` |
| Entities · `ErrorHelper` · `LoggerHelper` | `view/entities/entities_test.dart` · `utils/error/error_helper_test.dart` · `utils/logger/logger_helper_test.dart` |
| Feature mẫu (ViewModel / Page qua router thật) | `view/features/login/login_view_model_test.dart`, `login_page_test.dart` |

## Chọn mức test và cách viết

- **Fake dùng chung** (`helpers/fakes.dart`): `FakeRepository`, `FakeAuthRepository` (`loggedIn`, `onLogin`, `requests`), `FakeDioClient` + `fakeServices()` (dựng `Services` cho repository thật), `BrokenSecureStorage`, `FakeHttpAdapter` + `jsonResponse` (Dio thật, không mạng — test hợp đồng HTTP), `captureLogs()` (log của app + `reportError` trong một test) — repository thêm hàm thì sửa fake **một chỗ**.
- **ViewModel** — luôn có (state ban đầu, mỗi public method, lỗi repository): `ProviderContainer.test(overrides: [repositoryProvider.overrideWithValue(FakeRepository(auth: ...))])`; giữ provider autoDispose sống bằng `container.listen(provider, (_, _) {})`.
- **Page** — khi có UI logic (enable/disable, lỗi validate, loading, dialog, điều hướng): `ProviderScope(overrides: [...], child: MaterialApp.router(routerConfig: createAppRouter()))` (hoặc `MaterialApp(home: XPage())`; hành vi nối ở `App` — ngôn ngữ, theme, hết phiên — pump `App` như `app_test.dart`). `S.load(SupportLocale.defaultLocale)` đã đặt trong `flutter_test_config.dart` — test đổi ngôn ngữ tự trả lại (`addTearDown(() => S.load(SupportLocale.defaultLocale))`), test cần chuỗi của một ngôn ngữ cụ thể tự đặt locale trước; `tester.ensureVisible` trước khi tap. Lỗi API: ném `DioException` thật (vd. 401 kèm body theo khoá của `ErrorHelper._serverMessage`), không ném `Exception('…')`.
- **Repository** — khi có logic ngoài gọi thẳng API: `XRepository(await fakeServices(AuthSession(SecureStorage(const FlutterSecureStorage())), dio: FakeDioClient(…)))` (endpoint mới → thêm vào `FakeDioClient`), `FlutterSecureStorage.setMockInitialValues({})`.
- **DTO** — khi JSON phức tạp (nullable, lồng nhau, ngày giờ): test parse với JSON mẫu thật.
- **Network** — khi chạm `data/services/`: `FakeHttpAdapter` (`helpers/fakes.dart`).
- **Deep link** — cold start: `tester.binding.platformDispatcher.defaultRouteNameTestValue = '<link>'`; app đang chạy: `pushRouteInformation` qua kênh `flutter/navigation` (mẫu `app_router_test.dart`).
