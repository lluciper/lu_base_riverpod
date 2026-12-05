# Diagnosis guide — triệu chứng → nguyên nhân hay gặp → chỗ cần xem

Dành cho base MVVM + Riverpod 3 này. Dùng ở bước "Tái hiện" của `/bugfix-team` để khoanh vùng nhanh; vẫn phải xác nhận bằng test đỏ. Gặp triệu chứng mới → thêm dòng (bước "Bài học").

## Môi trường & toolchain

Kiểm trước tiên khi **mọi** test hoặc build cùng hỏng — lỗi môi trường trông như lỗi code.

| Triệu chứng | Nguyên nhân hay gặp | Xem / cách xử lý |
|---|---|---|
| `flutter test`/build báo `Building native assets failed`, stack có `objective_c … hook/build.dart` và `Bad state: No element` | license Xcode chưa được chấp nhận (hay gặp sau khi Xcode tự cập nhật) → `xcrun` không trả đường dẫn SDK | `xcrun --sdk macosx --show-sdk-path` hiện thông báo license → người dùng chạy `sudo xcodebuild -license accept` (cần mật khẩu máy, Claude không tự chạy). Tạm thời, không đổi cấu hình máy: tạo script `xcrun` ở thư mục tạm ngoài repo với nội dung `DEVELOPER_DIR=/Library/Developer/CommandLineTools exec /usr/bin/xcrun "$@"`, `chmod +x`, rồi chạy `PATH=<thư mục đó>:$PATH flutter test` (chỉ cho test; build iOS vẫn cần license) |
| Build Android lỗi phiên bản Gradle/AGP/Kotlin | Gradle wrapper thấp hơn mức tối thiểu của AGP / Flutter mới | `android/gradle/wrapper/gradle-wrapper.properties`, `android/settings.gradle.kts`; so với template của bản Flutter đang dùng |
| `make check` xanh ở máy nhưng CI đỏ ở bước "Working tree is clean" | quên commit file sinh / ARB output, hoặc chưa format | `make gen`, `make l10n`, `dart format lib test`, rồi commit |
| Lệnh `flutter` đứng chờ `Waiting for another flutter command to release the startup lock` | một lệnh `flutter` khác đang chạy (build nền, IDE) | đợi lệnh kia xong; không xoá lockfile khi lệnh kia còn chạy |

## State & Riverpod

| Triệu chứng | Nguyên nhân hay gặp | Xem / cách kiểm tra |
|---|---|---|
| UI không cập nhật khi state đổi | đọc bằng `viewModel`/`ref.read` trong build thay vì `_provider.listen(ref, …)`; widget không nằm trong `Consumer`/page | file page/widget: chỗ hiển thị có `listen` không |
| UI rebuild liên tục / giật | selector trả object mới mỗi lần (list/map tạo mới trong selector) | đổi selector trả giá trị nguyên thủy hoặc so sánh được |
| Đổi state không có tác dụng hoặc ném `UnsupportedError` | mutate tại chỗ (`state.items.add(x)`) — collection của freezed là unmodifiable | dùng `state = state.copyWith(items: [...state.items, x])` |
| State bị reset, ViewModel bị tạo lại | page không kế thừa `BasePage` / `provider` getter trả provider khác nhau; provider khai báo trong `build`/State thay vì top-level; `ref.invalidate` | provider phải là `final _provider` top-level; page override `provider` |
| `Cannot use "ref" after the widget was disposed` | callback async dùng `ref`/`viewModel` sau khi page đóng; `onDispose` của page dùng `viewModel`/`ref` (cả release); callback của package (timer, stream) vẫn chạy sau dispose | dùng API base (đã guard `mounted`, hook `onDisappearedPage` không chạy sau dispose); callback tự đăng ký thì kiểm `mounted`; trong Notifier kiểm tra `ref.mounted` trước khi set state sau `await` |
| `Tried to modify a provider while the widget tree was building` (chỉ ở debug) | đổi state provider trong `onInitState`/`build`/`didChangeDependencies` (vd. `viewModel.load()` set state ngay) | hook tải dữ liệu: `CLAUDE.md` § View |
| Mở deep link cùng màn khác tham số (`?id=2`) mà dữ liệu cũ vẫn hiện / VM bị tạo lại liên tục | go_router giữ State khi chỉ query đổi; page tự quản subscription mà không theo `provider` mới | doc `BasePageState.didUpdateWidget` |
| `UnimplementedError: repositoryProvider must be overridden` | chạy ngoài `Dependence`, hoặc test thiếu `overrides` | test: `ProviderContainer.test(overrides: [...])` / `ProviderScope(overrides: …)` |
| `No ProviderScope found` | widget test không bọc `ProviderScope` | thêm `ProviderScope` |

## Async, loading, dialog lỗi

| Triệu chứng | Nguyên nhân hay gặp | Xem |
|---|---|---|
| Loading không tắt | future không bao giờ complete (thiếu `return`/`await`); lỗi bị nuốt ở VM trước khi tới page | method VM trả `Future` đúng chưa; lời gọi `run(…, loading: true)` ở page |
| Không hiện dialog lỗi | gọi `viewModel.x()` không qua `run`, hoặc truyền `onError`; VM `try/catch` nuốt lỗi | lời gọi ở page; `catch` trong VM/repository |
| Hiện nhiều dialog lỗi | tự gọi `handleError` thay vì để `run` mở (một dialog cho mọi lỗi); nhiều chuỗi với `onError` riêng | `lib/core/base/base_page.dart` |
| `ArgumentError (onError): The error handler of Future.catchError must return a value…` | code feature tự viết `catchError` trả `void` trên `Future` non-null | dùng `run` hoặc trả giá trị đúng kiểu |

## Mạng & API

| Triệu chứng | Nguyên nhân hay gặp | Xem |
|---|---|---|
| Chạy debug được nhưng bản **release Android** báo lỗi mạng mọi request | thiếu `android.permission.INTERNET` trong manifest `main` | `android/app/src/main/AndroidManifest.xml`, `test/platform_config_test.dart` |
| Request treo mãi, loading quay không tắt | dio < 5.11 (interceptor async ném lỗi thì request treo); 401 của chính request refresh đi vào xử lý 401 thường (refresh chờ chính nó) | `pubspec.lock` (`dio` ≥ 5.11); `DioInterceptor._onError` |
| Mọi request báo mất mạng (`connectionError`) | base URL sai (`AppFlavor`, `ApiConstants`, sai file `dart_defines`); emulator không có mạng (Dio báo `connectionError` khi không tới được host) | `lib/core/config/app_flavor.dart`, log `LoggerInterceptor` (debug) |
| Mở app ra màn xám (release) / màn đỏ (debug) | lỗi trước `runApp`: build thiếu `--dart-define-from-file` (`ENV` rỗng) hoặc `--flavor` đi với file define của môi trường khác → `AppFlavor.fromEnv` ném lỗi (cố ý: `CLAUDE.md` § Môi trường); storage lỗi lúc khởi tạo | log thiết bị (`reportError`), `lib/main.dart`, lệnh build |
| Request tới host thứ hai của hệ thống (vd. `media.<domain>`) bị 401 vì không có token | interceptor chỉ gắn token cho origin (scheme + host + port) của `baseUrl` của Dio — kể cả client Retrofit có `baseUrl` riêng (cố ý: doc `isAuthenticatedPath`) | `DioInterceptor.isAuthenticatedPath` — thêm origin tin cậy (https) vào điều kiện |
| Gọi API thành công nhưng app báo lỗi | JSON khác DTO: sai key, field `null` nhưng DTO non-null, số dạng chuỗi, định dạng ngày → lỗi trong `fromJson` | so JSON thật (DevTools → Network) với DTO; viết test parse với JSON đó |
| 401 lặp lại / bị đăng xuất liên tục hoặc không đúng lúc | token chưa được lưu (đăng nhập không kết thúc bằng `AuthRepository.startSession`); endpoint login/refresh chưa nằm trong `ApiConstants.nonAuthenticatedPaths`; response refresh không khớp DTO (envelope, tên key) → lỗi không phải Dio → đăng xuất. Không bị đăng xuất nhưng mọi request báo "lỗi không xác định" → refresh trả 200 với body không đọc được (HTML của captive portal, JSON hỏng; có `reportError`). Đăng xuất khi nào là đúng: `CLAUDE.md` § Auth & token | `auth_session.dart` (`isRefreshRejected`), `auth_repository.dart`, `test/data/services/interceptors/dio_interceptor_test.dart` |
| Request / dữ liệu của tài khoản trước đi kèm token của tài khoản sau (đổi tài khoản không qua Đăng xuất; server thấy 401 rồi gửi lại bằng token mới) | đăng nhập không kết thúc phiên trước → interceptor coi request, refresh, `forceLogout` cũ là của phiên hiện tại; hoặc phiên được kiểm trước một `await` rồi mới gắn / ghi token | `AuthSession` (`start` kết thúc phiên trước khi lưu token; `id`/`isCurrent` trong `refresh`), `DioInterceptor.onRequest`, `dio_interceptor_test.dart` (`logInAsB`, `_SlowKeychain`) |
| Hết phiên mà không về Login / về Login sai lúc | route của màn nằm trong `_publicPaths` (tính cả route con) ; router không nhận `refreshListenable`; xoá token không qua `AuthSession.end` | `lib/app_router.dart`, `test/app_router_test.dart` (group `session end`) |
| Cài lại app trên iOS vẫn "đã đăng nhập" / người dùng bị đăng xuất sau khi cập nhật | cơ chế cờ `LocalStorageKey.installed` trong `Dependence` | `lib/core/di/dependence.dart`, `test/core/di/dependence_test.dart` |
| Upload / form-urlencoded / tải file bị server từ chối | header khai báo trên request (`Content-Type`, `Accept`) bị ghi đè ở interceptor (base không ép — kiểm tra code feature) | `DioInterceptor.onRequest` |
| Nhiều request cùng gọi refresh | interceptor bị đổi sang `QueuedInterceptorsWrapper` hoặc tự viết refresh ngoài `_refreshAccessToken` | giữ cơ chế `Completer` dùng chung |
| Server trả sai ngôn ngữ so với app | request tự đặt `Accept-Language`, hoặc backend cần dạng khác | `DioInterceptor.onRequest` |

## UI, i18n, theme

| Triệu chứng | Nguyên nhân hay gặp | Xem |
|---|---|---|
| Đổi ngôn ngữ nhưng có text không đổi | widget `const` tách riêng dùng `S.current` (không rebuild); text lấy trong selector `listen` không chạy lại | dùng `S.of(context)` trong widget đó |
| Thiếu bản dịch / hiện key | key có ở một file ARB nhưng thiếu ở file kia (`platform_config_test.dart` bắt); quên `make l10n` | so key giữa `intl_en.arb` và `intl_vi.arb` |
| Màu sai ở dark mode | hard-code màu thay vì `context.colors` | Grep `Color(0x` / `Colors.` trong feature |
| Nút/AppBar không theo màu brand | `MaterialApp.theme` không dùng `appTheme`; widget tự đặt màu | `lib/resources/resources.dart`, `lib/app.dart` |
| Overflow (vạch vàng đen) | `Column`/`Row` không cuộn; chuỗi tiếng Việt dài hơn; màn hình nhỏ/tablet | widget test với `tester.view.physicalSize` + `addTearDown(tester.view.reset)` |
| Bàn phím che ô nhập | page override `resizeToAvoidBottomInset => false`, hoặc body không cuộn được | `BasePage` mặc định `true`; bọc body bằng `SingleChildScrollView` |
| `backgroundColor`/`hasUseSafeArea` không ăn | override sai chỗ (trong widget con thay vì State của page) | override getter trong `BasePageState` |
| `onAppearedPage` không chạy / dữ liệu không làm mới khi quay lại | page dựng dưới màn khác (offstage, `TickerMode` tắt) chưa từng hiện; dialog đè lên không tính là che; làm mới bằng kết quả `push` hoặc `ref.invalidate` provider dùng chung (`CLAUDE.md` § View) | `didChangeDependencies` trong `lib/core/base/base_page.dart` |
| Dialog lỗi hiện khi request bị huỷ có chủ ý | code feature tự bắt lỗi thay vì dùng `run` (base bỏ qua `DioExceptionType.cancel`) | lời gọi `run` ở page |

## Điều hướng

| Triệu chứng | Nguyên nhân hay gặp | Xem |
|---|---|---|
| Deep link mở ra Login thay vì màn đích | chưa đăng nhập: guard chuyển sang Login kèm `from`, login xong sẽ đi tiếp; login không được → kiểm tra API login (`ApiConstants.login`, base URL của môi trường) | `lib/app_router.dart`, `test/view/features/login/login_page_test.dart` |
| Back về sai màn hình / mất stack | dùng `go` khi cần `push` (hoặc ngược lại); route lồng sai cấp | `lib/app_router.dart` |
| Tham số route `null` | sai tên query (`userId` ↔ `user-id` do go_router_builder chuyển kebab-case) | file `app_router.g.dart` |

## Codegen & build

| Triệu chứng | Nguyên nhân hay gặp | Xem |
|---|---|---|
| `$XRoute` / `_$X` / `_$XFromJson` không tồn tại | chưa chạy `make gen`; tên `part` không khớp tên file | `make gen` |
| `make gen` báo `Missing mixin clause with $XRoute` | route khai báo kiểu cũ `with _$XRoute` | đổi thành `with $XRoute` |
| Sau khi nâng cấp package, file sinh biến mất (vd. `assets.gen.dart`) và generator báo `skipped` | cache cũ của build_runner từ phiên bản generator trước | `dart run build_runner clean` rồi `make gen` |
| Lỗi chỉ ở bản release | log bị tắt (`LoggerHelper` chỉ chạy debug) — lỗi không bắt được vẫn vào `reportError` (log thiết bị); obfuscation đổi tên class — code so `runtimeType.toString()` với chuỗi sẽ sai | `flutter run --release` + `adb logcat` / Console.app |

## Test

| Triệu chứng | Nguyên nhân hay gặp | Xem |
|---|---|---|
| `A Timer is still pending` / test treo | `Future.delayed` / `Timer` thật trong code hoặc test | code dưới test |
| `No instance of S was loaded` / text sai ngôn ngữ | chưa `await S.load(const Locale('en'))` (probe test ngoài `test/`); test trước đổi ngôn ngữ mà không trả lại | `test/flutter_test_config.dart`, `addTearDown` của test đổi ngôn ngữ |
| Tap không có tác dụng | widget nằm ngoài màn hình test | `await tester.ensureVisible(finder)` trước khi tap |
| Test flaky | phụ thuộc thứ tự/static state, mạng/thời gian thật | reset trong `setUp`; dùng fake |

## Công cụ nhanh

- Chạy một test: `flutter test <file> --plain-name "<tên test>"`.
- Probe hành vi package/framework: `CLAUDE.md` § Luật làm việc.
- Log debug: `LoggerHelper.info/error`; `LoggerInterceptor` một dòng mỗi request (method, URL không query, status, thời gian). Body/header: DevTools → Network (debug/profile).
- Cây widget: `debugDumpApp()`; DevTools (Inspector, Network, Provider).
