# Setup checklist — cấu hình base theo dự án

Dùng trong bước 4 của `/project-setup`. Mỗi nhóm: **khi nào làm** → **file cần sửa** → **kiểm chứng**. Đường dẫn tính từ gốc repo. Chỉ làm nhóm mà context yêu cầu.

---

## A. Định danh app

**Khi nào:** luôn làm (app không được giữ `lubaseriverpod` / `com.example`).

Tên hiển thị:

| Nền tảng | File | Khoá |
|---|---|---|
| Android | `android/app/build.gradle.kts` | `resValue("string", "app_name", …)` của từng flavor (manifest dùng `@string/app_name`) |
| iOS | `ios/Runner/Info.plist` | `CFBundleDisplayName` (+ `CFBundleName`) |

Bundle id / applicationId:

| Nền tảng | File | Khoá |
|---|---|---|
| Android | `android/app/build.gradle.kts` | `namespace`, `applicationId` (flavor `dev`/`stage` tự thêm hậu tố `.dev`/`.stg`) |
| Android | `android/app/src/main/kotlin/com/example/lubaseriverpod/MainActivity.kt` | dòng `package` + **chuyển file** sang thư mục khớp package mới |
| iOS | `ios/Runner.xcodeproj/project.pbxproj` | mọi `PRODUCT_BUNDLE_IDENTIFIER` (Runner và `.RunnerTests`) |

Scheme deep link (`lubaseriverpod://`): `android/app/src/main/AndroidManifest.xml` (`<data android:scheme>`), `ios/Runner/Info.plist` (`CFBundleURLSchemes`), hằng link trong `test/app_router_test.dart` và `test/platform_config_test.dart`, mục "Điều hướng & deep link" trong `CLAUDE.md`, link mẫu và lệnh thử ở `README.md` § Chạy và thử deep link. Cần https App Links/Universal Links → thêm domain (intent-filter `autoVerify` + Associated Domains) và file xác minh trên server — hỏi domain trước.

Khác:
- `pubspec.yaml`: `description`, `version`.
- iOS team: Xcode → Runner → Signing & Capabilities → chọn team của dự án (base không ghi `DEVELOPMENT_TEAM`; team của máy khác sẽ đăng ký bundle id vào nhầm team).
- **Dart package name** (`name: lubaseriverpod`) — chỉ đổi khi người dùng yêu cầu (xác nhận trước): sửa `name`, thay mọi `package:lubaseriverpod/` trong `lib/` và `test/`, rồi `flutter pub get` + `make gen`.

Kiểm chứng: `grep -rn "lubaseriverpod\|com\.example" android ios pubspec.yaml lib test README.md CLAUDE.md | grep -v "package:lubaseriverpod/"` chỉ còn những chỗ cố ý giữ (link mẫu, lệnh `adb`/`simctl` ở `README.md` § Chạy và thử deep link cũng phải đổi); build nền tảng chính.

---

## B. Môi trường & base URL

**Khi nào:** luôn làm.

- Điền base URL thật của dev/stg/prod: `lib/data/services/api/api_constants.dart` (`devBaseUrl`, `stagingBaseUrl`, `prodBaseUrl`).
- Bỏ/thêm môi trường: làm đủ các chỗ ở `CLAUDE.md` § Môi trường (`test/platform_config_test.dart` canh lệch).
- iOS chưa có flavor (scheme + xcconfig): chỉ tạo khi người dùng cần cài song song nhiều bản trên iOS — hỏi trước.

Kiểm chứng: `dart analyze`; chạy app trỏ đúng base URL (log `LoggerInterceptor` ở debug).

---

## C. Envelope API & lỗi

**Khi nào:** có tài liệu/ví dụ response của backend.

- Envelope (vd. `{success, data, msg}`): base trả thẳng object. Backend có envelope → tạo DTO generic trong `lib/data/models/common/` (`@JsonSerializable(genericArgumentFactories: true)`), `DioClient` trả nó và repository bóc `data`. Ghi quyết định vào `PROJECT.md` §5/§7.
  - **Refresh cũng phải bóc**: `DioInterceptor._refreshAccessToken` gọi thẳng `DioClient.refreshToken`, không qua repository — quên chỗ này thì response refresh không khớp DTO → kết thúc phiên: người dùng bị đăng xuất mỗi lần token hết hạn. Đổi luôn JSON refresh mẫu trong `test/data/services/interceptors/dio_interceptor_test.dart` (`'access_token': 'new'`…) sang dạng có envelope.
- Backend báo lỗi trong HTTP 200 (`code != 0`, `success: false`): thêm `onResponse` vào `DioInterceptor`, đổi `code` thành status rồi reject — **bắt buộc truyền `true`**, không thì Dio bỏ qua mọi `onError` (cả xử lý 401/`forceLogout`; kiểm trong `dio_mixin.dart` của dio 5.11.1). Interceptor chạy cho **mọi** request của Dio dùng chung (cả client `@RestApi(baseUrl:)` riêng, API bên thứ ba): chỉ xét response của API app — tách 3 phép so scheme/host/port của `isAuthenticatedPath` thành `_isOurApi(RequestOptions)` dùng cho cả hai (login/refresh vẫn xét: cũng có envelope):
  ```dart
  final data = response.data, code = data is Map ? data['code'] : null;
  if (code is int && code != 0 && _isOurApi(response.requestOptions)) {
    final status = code == 401 ? 401 : 400; // theo bảng mã của backend; ≥ 500 → server_error
    return handler.reject(DioException.badResponse(statusCode: status, requestOptions: response.requestOptions,
        response: Response(requestOptions: response.requestOptions, statusCode: status, data: data)), true);
  }
  handler.next(response);
  ```
  Thêm test bằng fake `HttpClientAdapter` trả 200 kèm `code` lỗi (401 → refresh, `forceLogout` → đăng xuất, thông báo lỗi hiện đúng) và response của origin khác / không có `code` đi qua nguyên vẹn.
- Định dạng lỗi (hành vi: doc của `ErrorHelper`): đổi khoá trong `ErrorHelper._serverMessage` theo backend (vd. `message`) — tài liệu chỉ trỏ tới hàm đó, không ghi tên khoá; lỗi theo field dạng list (`{"errors": {"email": ["…"]}}`) → lấy chuỗi đầu tiên, hoặc VM đưa vào ô form tương ứng. Đổi fixture lỗi đi qua `ErrorHelper` (`grep -rn "'msg'" test`): `test/utils/error/error_helper_test.dart`, `test/view/features/login/login_page_test.dart` ("a rejected login shows the server message"). `'msg'` trong `dio_interceptor_test.dart` (`forceLogout`) và `logger_interceptor_test.dart` (kiểm body không bị in) không đọc thông báo — giữ được.
- Cờ hết phiên kiểu `forceLogout`: đổi khoá trong `DioInterceptor._isForceLogout` theo backend; cập nhật `test/data/services/interceptors/dio_interceptor_test.dart`.
- Header `Accept-Language` (hành vi: comment trong `DioInterceptor.onRequest`): backend cần dạng khác thì đổi trong `DioInterceptor.onRequest`.
- Timeout: `lib/core/di/dependence.dart` (mặc định 20s).

Kiểm chứng: test parse DTO với JSON mẫu thật của backend; `flutter test test/data`.

---

## D. Xác thực

**Khi nào:** app có đăng nhập.

- Login: `ApiConstants.login`, `LoginRequestModel`, `LoginResponseModel` (tên field token theo backend).
- Đăng nhập bằng **username / số điện thoại** (mẫu Login giả định email):
  1. `lib/data/models/auth/login_request_model.dart`: field + `@JsonKey(name:)` theo backend → `make gen`.
  2. Entity mới `lib/view/entities/<tên>_entity.dart` theo mẫu `email_entity.dart`: `create` **trim**, `valid` = không rỗng (số điện thoại: thêm định dạng backend yêu cầu, giá trị kiểm = giá trị gửi), `errorText()` dùng key mới. `EmailEntity` hết dùng → xoá file + test của nó.
  3. `lib/view/features/login/`: `login_state.dart` (field, `canSubmit`, `initial()`), `login_view_model.dart` (`onXChanged`, request), `widgets/login_panel.dart` (label, hint, `errorText`, `keyboardType` `TextInputType.text`/`.phone`, `autofillHints` `AutofillHints.username`/`.telephoneNumber`) → `make gen`.
  4. Key nhãn, gợi ý, lỗi vào **mọi** `intl_*.arb`, bỏ key `email*` hết dùng → `make l10n`.
  5. Test gõ email / dựng `LoginRequestModel(email:)`: `test/view/features/login/login_page_test.dart`, `login_view_model_test.dart`, `test/app_router_test.dart`, `test/data/repositories/auth/auth_repository_test.dart`, `test/data/services/interceptors/dio_interceptor_test.dart`, `test/view/entities/entities_test.dart` (entity mới: trim, rỗng / chỉ khoảng trắng → lỗi). Còn đăng nhập giả → sửa doc `demo_auth_repository.dart`.
  Kiểm: `grep -rni "email" lib test | grep -v generated` chỉ còn chỗ cố ý (thông báo mẫu).
- API dev đã login được → xoá đăng nhập giả, đủ các chỗ (kiểm: `grep -rni "demoLogin\|DemoAuth\|demo login\|đăng nhập giả" lib test CLAUDE.md README.md` rỗng):
  - xoá `lib/data/repositories/auth/demo_auth_repository.dart` và export của nó trong `lib/data/index.dart`;
  - `lib/data/repositories/repository.dart`: import, doc `[demoLogin]`, tham số → `Repository(Services services) : auth = AuthRepository(services)`;
  - `lib/core/di/dependence.dart`: dòng `demoLogin:` và comment `// shortcut:` ngay trên;
  - doc `requestLogin` trong `lib/data/repositories/auth/auth_repository.dart` (nhắc `[DemoAuthRepository]`);
  - test: `test/core/di/dependence_test.dart` ("only development logs in without a backend" — không biên dịch nếu để nguyên), `test/data/repositories/auth/auth_repository_test.dart` ("DemoAuthRepository logs in …"), comment `FakeDioClient` trong `test/helpers/fakes.dart`;
  - `CLAUDE.md`: § Môi trường ("+ đăng nhập giả"), § Auth & token (dòng `development` đăng nhập giả), § Giới hạn đã biết (API mock chưa có login); `test/README.md` (bảng file test: `DemoAuthRepository`); `README.md` § Bước 3 (tài khoản thử dev).
- Refresh token:
  - Có: `ApiConstants.refreshToken`, `RefreshTokenRequestModel`, `DioInterceptor._refreshAccessToken` theo đúng API. Mã lỗi refresh endpoint dùng để **từ chối** → `AuthSession.isRefreshRejected` (chính sách kết thúc phiên: `CLAUDE.md` § Auth & token).
  - Không có: `_handleUnauthorized` chỉ cần logout + trả lỗi; xoá endpoint/DTO refresh; cập nhật `dio_interceptor_test.dart` (bỏ các test refresh, giữ test 401 → xoá token) và mục "Auth & token" trong `CLAUDE.md`.
- `ApiConstants.nonAuthenticatedPaths`: thêm register, forgot password, OTP…
- Hết phiên / đăng xuất → về Login, màn đầu theo token: base **đã có** (`CLAUDE.md` § Auth & token). Có API logout phía server → gọi trong `AuthRepository.logout()` trước khi xoá token.
- Lưu token: `AuthSession` + `SecureStorage` (đã có). Biometric/pinning → dependency mới, hỏi trước.

Kiểm chứng: `flutter test test/data` xanh.

---

## E. Brand

**Khi nào:** có brand guideline/Figma.

- Màu: `lib/resources/app_colors.dart` (`ColorsDefine` light/dark) — thêm/đổi tên màu theo design token; dùng qua `context.colors`.
- Theme: `appTheme` trong `lib/resources/resources.dart` (`ColorScheme` dựng từ `ColorsDefine`; thêm `fontFamily`, style nút/input dùng chung ở đó). `primary` dark cần tương phản ≥ 4.5:1 trên `background` dark.
- Font: thêm file vào `assets/fonts/`, khai báo `flutter: fonts:` trong `pubspec.yaml`.
- Ảnh/icon: `assets/image/` → `make gen` → `Assets.xxx`. Cần SVG → `flutter pub add flutter_svg`, bật `integrations: flutter_svg: true` trong mục `flutter_gen` của `pubspec.yaml`, thêm `assets/svg/` vào `flutter: assets:` → `make gen` (base không kèm sẵn vì chưa màn nào dùng).
- App icon / native splash: cần `flutter_launcher_icons` / `flutter_native_splash` (dependency mới — hỏi trước) hoặc thay icon thủ công trong từng nền tảng.
- Không hỗ trợ dark mode → giữ `Brightness.light` (`themeProvider`).

Kiểm chứng: `make gen`, `dart analyze`, chạy app xem màu/font.

---

## F. Ngôn ngữ

**Khi nào:** luôn kiểm tra.

- `lib/core/settings/locale_support.dart`: `SupportLocale` (hằng + `support`). Ngôn ngữ mặc định: chỉ sửa `SupportLocale.defaultLocale` (test của base so với hằng này) + dòng ngôn ngữ ở `CLAUDE.md` § Giới hạn đã biết.
- iOS `developmentRegion` (`ios/Runner.xcodeproj/project.pbxproj`) → build setting `DEVELOPMENT_LANGUAGE` → `CFBundleDevelopmentRegion` trong `Info.plist`: ngôn ngữ dự phòng của tài nguyên **native** (`.lproj`, `InfoPlist.strings` — tên app, mô tả quyền) khi máy dùng ngôn ngữ không có trong `CFBundleLocalizations`. Không ảnh hưởng ngôn ngữ Flutter (`App` truyền `locale` từ `localeProvider`) → đổi mặc định **không cần** sửa; chỉ đổi (Xcode → Project → Info → Localizations) khi dự án có chuỗi native bản địa hoá và muốn dự phòng theo ngôn ngữ mặc định.
- ARB: mỗi ngôn ngữ một `lib/resources/l10n/intl_<code>.arb`, cùng bộ key → `make l10n`.
- iOS: cùng các mã đó trong `CFBundleLocalizations` (`ios/Runner/Info.plist`, `pt_BR` → `pt-BR`); thiếu thì iOS/App Store coi app chỉ có tiếng Anh (`test/platform_config_test.dart` canh khớp ARB).
- Bỏ ngôn ngữ: xoá ARB + `SupportLocale` + mã trong `CFBundleLocalizations` + sửa test đổi ngôn ngữ (`grep -rn "SupportLocale\." test`).
- Cần lưu ngôn ngữ đã chọn (base chưa lưu — `CLAUDE.md` § Giới hạn đã biết) → feature: đọc/ghi qua repository dùng `SharePreference`.

Kiểm chứng: `make l10n`, `flutter test test/core`.

---

## G. Nền tảng

**Khi nào:** dự án cần nền tảng khác Android + iOS, bỏ iOS, hoặc có yêu cầu min OS.

- Thêm nền tảng: lệnh ở `CLAUDE.md` § Giới hạn đã biết, rồi đặt tên hiển thị + bundle id của nền tảng đó (như nhóm A). Bỏ iOS: sửa phần iOS của `test/platform_config_test.dart` (đọc `ios/Runner/Info.plist` ngay khi nạp file — thiếu file thì cả file test đỏ) và xoá các cấu hình `… iOS` trong `.vscode/launch.json`.
- Quyền INTERNET và `allowBackup="false"` đã có (lý do: comment trong `android/app/src/main/AndroidManifest.xml`; `test/platform_config_test.dart` canh). Dự án cần sao lưu dữ liệu khác → dùng `dataExtractionRules` loại trừ file của secure storage thay vì bật lại toàn bộ.
- iOS min version: `IPHONEOS_DEPLOYMENT_TARGET` trong `project.pbxproj` (hiện 15.0).
- Android: `minSdk`/`targetSdk` trong `android/app/build.gradle.kts` (hiện theo `flutter.*`).
- Ký bản release Android: `android/app/build.gradle.kts` đã đọc `android/key.properties` (`storePassword`, `keyPassword`, `keyAlias`, `storeFile` — đường dẫn tương đối `android/app` hoặc tuyệt đối); không có file thì ký bằng khoá **debug** (base và CI vẫn build, Play Console từ chối "signed in debug mode"). Tạo keystore (`keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`) + `key.properties` — cả hai đã bị `android/.gitignore` bỏ qua, không commit; **xác nhận** nơi giữ keystore với người dùng. Kiểm: `cd android && ./gradlew :app:signingReport` → `prodRelease` có `Config: release`.
- Quyền hệ thống (camera, vị trí, thông báo…): thêm trong feature cần nó (AndroidManifest + Info.plist usage description), không thêm sẵn.

Kiểm chứng: build từng nền tảng còn giữ.

---

## H. Dọn code mẫu & dependency

**Khi nào:** luôn làm (sau khi người dùng đồng ý phương án).

- Feature mẫu `login`: giữ làm tham chiếu (khuyến nghị cho tới khi có feature thật) **hoặc** chuyển thành màn hình đăng nhập thật bằng `/feature-team`.
- Màn mẫu: Login (form + validate + đăng nhập), Home (màn tạm), Detail (minh hoạ param deep link) → giữ làm tham chiếu hoặc thay bằng màn thật qua `/feature-team`.
- Base không còn dependency thừa; thêm dependency mới chỉ khi bậc thang (CLAUDE.md § Nguyên tắc tối giản) cho phép.
- `README.md`: tổng quan dự án, cách chạy (`make init`, cấu hình `.vscode/launch.json`), link `PROJECT.md`.

Kiểm chứng: `make check` (cập nhật test của phần bị xoá).

---

## I. Khung điều hướng

**Khi nào:** đã biết cấu trúc màn hình (Figma/PRD).

- Ghi sơ đồ điều hướng vào `PROJECT.md` (backlog + ghi chú): route nào, tab nào, cần đăng nhập không (mặc định mọi route cần; màn công khai → `_publicPaths`, `CLAUDE.md` § Điều hướng).
- Route chỉ thêm vào `lib/app_router.dart` cùng lúc với màn hình (qua `/feature-team`). Tab/bottom navigation → một feature riêng (go_router `StatefulShellRoute`).
- Màn hình đầu: base đã chọn Home/Login theo token ở `SplashRoute.redirect` (route `/`, không dùng `initialLocation`). Dự án cần màn đầu khác (onboarding…) → đổi ở đó, qua `/feature-team`.

---

## J. Quy ước riêng

Ghi vào `PROJECT.md` §7 những gì dự án khác mặc định của base, ví dụ: định dạng ngày/tiền tệ, cỡ trang phân trang, kiểu hiển thị lỗi (dialog/snackbar), empty state, quy tắc đặt tên analytics event, validate (độ dài mật khẩu…). `/feature-team` và `/bugfix-team` áp dụng mục này.

---

## K. Cập nhật CLAUDE.md

Chỉ khi hành vi/quy tắc **của base** thay đổi (vd. bỏ refresh token, đổi cách hiển thị lỗi mặc định, thêm dependency nền tảng như Firebase). Cập nhật đúng mục liên quan và "Giới hạn đã biết". Thông tin riêng dự án để ở `PROJECT.md`.

---

## L. Trước bản phát hành đầu tiên

**Khi nào:** lúc setup chỉ **liệt kê** mục còn thiếu vào báo cáo; làm khi người dùng chuẩn bị phát hành. Mỗi mục là một lý do bản lên store bị từ chối hoặc hỏng ngoài thực tế.

- Ký bản release Android bằng keystore thật (`android/key.properties`, nhóm G; `signingReport` không còn `Config: debug` cho bản release); iOS: team + provisioning trong Xcode.
- Đã xoá đăng nhập giả (nhóm D) — không được lên store.
- Build bằng define của môi trường thật (lệnh ở `README.md` § Chạy và thử deep link).
- `--obfuscate --split-debug-info=<thư mục>` và **giữ** thư mục symbols của từng bản để đọc được crash.
- Gắn dịch vụ báo crash vào `reportError` (`lib/utils/error/error_reporter.dart`, đang là `// shortcut:`), upload symbols.
- `version:` trong `pubspec.yaml` (tên bản + build number tăng dần).
- Tên app, icon, splash; chuỗi mô tả quyền (Info.plist) cho mọi quyền đang dùng; khai báo quyền riêng tư của store (Data safety / App Privacy).
- `grep -rn "shortcut:" lib` — mọi đường tắt còn lại đã được người dùng chấp nhận cho bản này.

Kiểm chứng: build release từng nền tảng bằng đúng lệnh sẽ dùng cho store, cài thử lên máy thật.
