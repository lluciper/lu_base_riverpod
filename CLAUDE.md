# CLAUDE.md

Base Flutter **MVVM + Riverpod 3**. Nguồn sự thật về kỹ thuật của base — code đổi quy tắc thì sửa file này. Hồ sơ dự án (ưu tiên hơn mặc định ở đây khi khác): @PROJECT.md

## Mỗi quy tắc một chỗ

Ưu tiên **code > test > tài liệu**: máy kiểm được thì để test kiểm, cơ chế nằm ở doc comment — file này giữ điều bắt buộc biết và trỏ tới đó. Kỹ thuật, luật làm việc, Definition of Done → file này · mục tiêu, nghiệp vụ, quy ước dự án → `PROJECT.md` · bảng file test, cách viết test → `test/README.md` · lệnh chạy/build, bảng môi trường → `README.md` · trong `.claude/skills/`: cách các vai trao đổi, đồ thị bước, hợp đồng vòng lặp, nút → agent → `feature-team/team-handoffs.md` · cách review, bẫy đã gặp, review độc lập → `feature-team/review-guide.md` · bước riêng của skill → `<skill>/SKILL.md` · tra cứu khi setup / khi debug → `project-setup/setup-checklist.md` / `bugfix-team/diagnosis-guide.md` · việc, vùng ghi của một vai → `.claude/agents/<vai>.md` · kết quả từng lần chạy agent (để sửa agent) → `docs/agent-runs.md` · spec + lịch sử làm/sửa của từng feature theo task ID → `docs/specs/<id>-<feature>.md` (cách ghi: `feature-team/team-handoffs.md` § Hồ sơ feature theo task ID). Chỗ khác chỉ dẫn link ("`CLAUDE.md` § Auth & token"), không chép lại; đổi quy tắc → sửa ở nguồn rồi grep xoá chỗ chép.

## Skills

`/project-setup <context>` — dự án mới từ base / mục tiêu đổi · `/feature-team <yêu cầu>` — feature, màn hình mới, đổi hành vi · `/bugfix-team <báo lỗi>` — lỗi, crash, hành vi sai. Hai skill sau điều phối các agent một-vai ở `.claude/agents/` (BA, viết test, DEV, điều tra, QA kiểm chứng, review, review bảo mật). `PROJECT.md` §1 chép nguyên văn và chỉ đọc (đổi mục tiêu qua `/project-setup`, thêm bản có ngày). Cách làm riêng của dự án → `PROJECT.md` §7, không sửa file skill.

## Nguyên tắc tối giản ([ponytail](https://github.com/dietrichgebert/ponytail)) — mọi việc, kể cả ngoài skill

Thay đổi nhỏ nhất **mà vẫn trọn vẹn**: lười ở lời giải, không lười đọc hiểu và hoàn thiện.
1. **Đọc trước**: lần theo luồng thật View → ViewModel → Repository → Service.
2. **Bản đồ phạm vi**: caller, test, fixture, export `index.dart`, file sinh, ARB mọi ngôn ngữ, cấu hình nền tảng — và điều gì có thể hỏng với người dùng. Tính năng không ai yêu cầu: ngoài phạm vi.
3. **Bậc thang**, dừng ở bậc đầu đủ dùng: cần tồn tại không (không ai yêu cầu → nêu 1 dòng, không làm) → base đã có (`BasePage` + `run`, entities, `showAppDialog`, repository, widget dùng chung) → Dart/Flutter SDK → framework/nền tảng (go_router, deep link của Flutter, `CircularProgressIndicator.adaptive`…) → dependency đã cài (không thêm dependency cho vài dòng) → một dòng đọc là hiểu → code tối thiểu + test nhỏ nếu có logic.
4. Không abstraction/wrapper/option/config "để sau"; xoá tốt hơn thêm; giữ tầng, cấu trúc, quy ước sẵn có; code di chuyển/gộp giữ nguyên validate và xử lý lỗi.
5. **Không bao giờ cắt**: validate ở ranh giới tin cậy (input người dùng, response API, deep link), xử lý lỗi chống mất dữ liệu, bảo mật (token, dữ liệu nhạy cảm trong log), accessibility, thứ người dùng đã yêu cầu.
6. Logic không tầm thường (rẽ nhánh, vòng lặp, parser, tiền, bảo mật) có ít nhất một test nhỏ.
7. Đường tắt có giới hạn → `// shortcut: <giới hạn>, <khi nào nâng cấp>` (sổ nợ: `grep -rn "shortcut:" lib`).
8. Báo cáo kết thúc bằng 1–2 dòng: đã bỏ qua / chưa kiểm tra gì, rủi ro cần biết.

Mức (`PROJECT.md` §7, mặc định `full`): `lite` — làm đúng yêu cầu, nêu phương án nhỏ hơn trong 1 dòng · `full` — toàn bộ ở trên · `ultra` — phần yêu cầu mục tiêu không biện minh được thì hỏi trước khi làm (hỏi, không tự cắt).

## Luật làm việc

- Hành vi đúng do yêu cầu và `PROJECT.md` quyết định, không do code hiện tại; mâu thuẫn với mục tiêu/quy tắc đã xác nhận → hỏi, không tự chọn.
- Không commit/push khi chưa được yêu cầu. Thao tác khó hoàn tác (đổi Dart package name, xoá thư mục nền tảng/feature mẫu, thêm/gỡ dependency) → xác nhận trước.
- Không xoá/skip test hay nới assertion để cho xanh. Sửa bug: test tái hiện đỏ trước.
- Kết luận về cách package/framework chạy (callback vòng đời, loại lỗi Dio, go_router xử lý URL…) → kiểm bằng mã nguồn `~/.pub-cache/hosted/pub.dev/<package>` hoặc probe test **ngoài repo** (`flutter test <đường dẫn tuyệt đối>` từ gốc repo), không đoán.
- Tiết kiệm ngữ cảnh: `CLAUDE.md` và `PROJECT.md` đã nạp sẵn — **không đọc lại**. Guide tra cứu (`diagnosis-guide`, `setup-checklist`) → `grep` mục cần, không đọc cả file. Trong vòng sửa chạy riêng file test liên quan (`flutter test <file> --reporter=failures-only`); `make check` đủ ở đầu (mốc) và cuối.

### Xong khi (Definition of Done)

- [ ] Trước khi sửa đã chạy `make check` làm mốc (số test). Lệnh không chạy được (vd. `Building native assets failed`) → `diagnosis-guide.md` § Môi trường; chưa chạy được thì không báo "xanh".
- [ ] `make gen` / `make l10n` nếu chạm annotation/ARB; `make check` xanh; báo số test trước → sau.
- [ ] Logic rủi ro mới có test **đỏ được** khi code sai (viết test trước, hoặc tạm phá code để thử rồi khôi phục).
- [ ] Đã review theo `review-guide.md` (diện rủi ro thì có review độc lập); mọi "Phải sửa" đã đóng.
- [ ] Quy tắc/hành vi đổi → sửa ở nguồn, grep xoá chỗ chép; `PROJECT.md` cập nhật (backlog / BR / giả định) và thêm một dòng vào `docs/project-log.md`.
- [ ] Không còn code debug, test `skip`, file tạm; báo cáo nêu file mới chưa được git track.
- [ ] Báo cáo có bằng chứng (lệnh + kết quả) và dòng chưa kiểm tra / rủi ro.

## Công nghệ

Phiên bản: `pubspec.yaml`/`pubspec.lock` (Flutter 3.47, Dart 3.13 — dùng được dot-shorthand `.start`). Điều không tự thấy: Riverpod 3 `Notifier`/`NotifierProvider` khai báo tay, không codegen · go_router_builder typed routes `with $XRoute` · `riverpod_lint` khai báo ở `plugins:` của `analysis_options.yaml` (analyzer tự tải — không thêm vào `dev_dependencies`) · iOS dùng Swift Package Manager, không CocoaPods (plugin chỉ hỗ trợ CocoaPods → Flutter tự tạo lại `ios/Podfile`, máy cần `pod`).

## Lệnh

```bash
make init    # pub get + build_runner + l10n
make gen     # sau khi sửa @freezed / @JsonSerializable / @RestApi / @TypedGoRoute
make l10n    # sau khi sửa .arb
make check   # kiểm format (chạy dart format lib test trước) + analyze --fatal-infos + test; phải xanh trước khi commit
```

- Không sửa tay file sinh (`*.g.dart`, `*.freezed.dart`, `lib/resources/generated/**`). `build_runner` 2.16 đã bỏ `--delete-conflicting-outputs`.
- Thêm/gỡ dependency bằng `flutter pub add/remove` (`pubspec.lock` được commit), không sửa tay `pubspec.yaml`.
- CI (`.github/workflows/ci.yml`; push lên `main` và mọi PR): `make init`, `dart format lib test`, **fail nếu working tree đổi**, rồi `make check`; song song build APK release (`--flavor prod`) và iOS không ký. Trước khi commit: `make gen`, `make l10n`, `dart format lib test`.

### Môi trường

Lệnh `flutter run`/`build`, bảng dev/stg/prod: `README.md` § Chạy và thử deep link (Android bắt buộc `--flavor`). `ENV` trong `dart_defines/<env>.json` → `AppFlavor.fromEnv` → base URL; thiếu define ở **release**, giá trị lạ, hoặc `--flavor` khác cặp với `ENV` → lỗi ngay khi mở (chặn bản production trỏ server dev + đăng nhập giả; doc `AppFlavor.fromEnv`). Thêm môi trường: file JSON + enum `AppFlavor` + flavor trong `android/app/build.gradle.kts` + 2 cấu hình `.vscode/launch.json` (`test/platform_config_test.dart` canh). `dart_defines/` được commit → không chứa bí mật.

## Cấu trúc thư mục

```
lib/
├── main.dart · app.dart · app_router.dart   # composition root
├── core/        # hạ tầng base, không biết feature: base/ (BasePage, BaseViewModel) · config/ di/ (AppFlavor, Dependence)
│                #   · settings/ (localeProvider, themeProvider) · widgets/<loại>/ (dialog/, loading/)
├── data/        # models/<domain>/ (DTO `<tên>_model.dart`; domain trùng repositories/, dùng chung → common/)
│                #   · repositories/<domain>/ + repository.dart (`Repository` gom tất cả)
│                #   · services/ api/ (ApiConstants, DioClient) auth/ (AuthSession) interceptors/ storage/ + services.dart (`Services`)
├── view/        # entities/ (`<tên>_entity.dart`) · widgets/ (dùng ở ≥ 2 feature)
│                #   · features/<feature>/ (<feature>_page, _view_model, _state + widgets/ riêng)
├── resources/   # màu (context.colors), theme (appTheme), ARB, file sinh (S, Assets)
└── utils/       # error/ (ErrorHelper, reportError) · logger/
test/            # mirror lib/; fake dùng chung helpers/fakes.dart; bảng file: test/README.md
```

Mỗi thư mục con chỉ chứa file cùng chức năng; chức năng mới chưa có chỗ → thư mục con mới (tên chung: `api/`, `storage/`…) và ghi vào cây trên. Không tạo barrel riêng — export qua `core/index.dart`, `data/index.dart`, `utils/index.dart`. Trong feature không tạo `view_model/`, `components/`.

## Quy tắc phụ thuộc

Máy kiểm: `test/architecture_test.dart` (thông báo lỗi nói cách sửa). Composition root import mọi thứ; còn lại `view/ → core/ → data/ → utils/ → resources/`; trong `view/` chỉ ViewModel và State import `data/`; feature không import feature khác (dùng chung → `view/widgets/`, `view/entities/`).

## Quy tắc MVVM

Luồng một chiều **View → ViewModel → Repository → Service**.

### View (`*_page.dart`, `widgets/`)
- Page kế thừa `BasePage` + `BasePageState<Page, VM>`; provider `NotifierProvider.autoDispose` **private top-level** (`_provider`) trong file page, trả qua getter `provider` (mẫu `lib/view/features/login/login_page.dart`); base cấp `viewModel`, giữ VM sống suốt đời page.
- Override `buildBody` (+ `buildAppBar`); `build`/`initState`/`dispose` là `@nonVirtual`. Hook rỗng, không cần `super`: `onInitState()`, `onStateCreated(BuildContext context)`, `onAppearedPage()`, `onDisappearedPage()` (theo `TickerMode`: màn đục che xong / tab ẩn của `StatefulShellRoute.indexedStack`, `CupertinoTabScaffold`; dialog không tính), `onDispose()`; getter tuỳ biến, `handleError`: doc của `BasePageState`.
  - **Tải dữ liệu khi mở màn trong `onStateCreated`** (sau frame đầu) — đổi state provider trong `onInitState` Riverpod báo lỗi (chỉ ở debug).
  - Tài nguyên của VM (timer, stream) dọn bằng `ref.onDispose` trong VM; `onDispose` của page **không** dùng `viewModel`/`ref` (`StateError`, cả release).
- Đọc state: `_provider.listen(ref, (s) => s.field)` (watch + select). Hành động: `viewModel.xxx()`. Widget con nhận `ViewModelProvider<VM, State>` qua constructor, tự bọc `Consumer`.
- Async: `run(viewModel.x(), loading: true, onSuccess: (v) { … }, onError: (e) { … })` (trả `null` khi lỗi; không `onError` → một dialog lỗi); hành vi (overlay, một dialog, `reportError`, request huỷ): doc của `BasePageState.run`.
- **Màn danh sách** (phân trang, loading cục bộ, lỗi không mở dialog): `docs/patterns/paginated-list.md`.
- Làm mới khi quay lại: kết quả `push` (`if (await const XRoute().push<bool>(context) == true) viewModel.reload();`); dữ liệu dùng chung nhiều màn → provider dùng chung, VM sửa xong `ref.invalidate(xProvider)`.
- Dialog: `showAppDialog(context, message: …, type: TypeDialog.confirm)` → `ActionDialog` (chạm ngoài / back → `cancel`); dialog tự thiết kế (nội dung widget, form…) → `showDialog` / `showAdaptiveDialog` của Flutter.
- Text `S.current.xxx` (widget `const` tách riêng dùng `S.of(context)`), màu `context.colors.xxx`, ảnh `Assets.xxx` — không hard-code. View không gọi repository, không validate.

### ViewModel (`*_view_model.dart`)
- Kế thừa `BaseViewModel<State>`, override `build()`; không import widget, không nhận `BuildContext`/`WidgetRef`. Data qua `repository.<domain>`, không gọi `DioClient`/storage trực tiếp.
- API công khai chỉ gồm method + `state` (riverpod_lint `avoid_public_notifier_properties`); helper cho lớp con: `@protected`.
- `state = state.copyWith(...)`. Hàm async trả `Future` cho View gắn loading/lỗi; VM không mở dialog, không điều hướng.
- Sau `await`: `if (!ref.mounted) return;` trước khi gán `state` (page có thể đã đóng — Riverpod 3 ném lỗi).

### State & Entity
- State: `@freezed sealed class` có factory `initial()` (bỏ nếu state đơn giản). Validate field trong entity ở `view/entities/` (value object freezed: `valid`, `errorText()`); giá trị được kiểm cũng là giá trị gửi đi (email `trim` trong `create`, mật khẩu không `trim`).
- State được chứa DTO (vd. `List<ItemModel>`); page đọc field qua state, widget con nhận field hoặc `ViewModelProvider` — không nhận DTO qua constructor.

### Model (`data/`)
- DTO: `@JsonSerializable()`, mọi field có `@JsonKey(name: ...)`, có `fromJson`/`toJson`.
- Dependency tạo một chỗ trong `Dependence.initDependence` (override `repositoryProvider`). **Không biến toàn cục**: widget đọc qua `ref`, router qua `routerProvider`, test override provider như app thật.
- Thông báo lỗi chỉ qua `ErrorHelper.getError` (khoá thông báo của backend: `_serverMessage`) — **không bao giờ hiện `toString()`**. Header, content type, mất mạng, timeout: doc của `DioInterceptor`, `Dependence` — sau `receiveTimeout` không tự gửi lại POST (server có thể đã nhận).

### Auth & token
Cơ chế: doc của `AuthSession` (một chỗ giữ token, phiên của mỗi request, refresh dùng chung, thứ tự xoá → báo `ended`), `DioInterceptor` (origin nhận token, 401 → refresh → gửi lại), `SecureStorage` (ghi/xoá theo thứ tự), `Dependence`.
- Mọi kiểu đăng nhập (mật khẩu, OTP, social, đăng ký xong tự đăng nhập) kết thúc bằng `AuthRepository.startSession`; endpoint không cần token → `ApiConstants.nonAuthenticatedPaths`.
- **`development` đăng nhập giả** (`DemoAuthRepository`): email hợp lệ + mật khẩu ≥ 8 ký tự, không gọi API.
- **Kết thúc phiên, chỉ khi**: refresh bị server từ chối (`AuthSession.isRefreshRejected`) hoặc hỏng vì lỗi không phải mạng/server; server trả `forceLogout`; người dùng bấm Đăng xuất. Mất mạng / timeout / 5xx khi refresh, hay 401 sau khi refresh thành công → **giữ phiên**.
- Hết phiên → router tự về Login; VM/interceptor không tự điều hướng. Mở app: có token → Home, chưa → Login.

### Điều hướng & deep link
Cơ chế (guard, `from`, khớp path của deep link, location lạ → `/`): doc trong `lib/app_router.dart`.
- Sau thành công: trong `onSuccess` của `run` → `XRoute().go(context)`. Màn mở từ màn khác: route con + `go` (back về cha); `push` chỉ khi cần kết quả trả về (URL vẫn của màn dưới: hết phiên thì đăng nhập lại về màn dưới). Test tạo router bằng `createAppRouter()`.
- **Mọi route cần đăng nhập**, kể cả route thêm sau: chưa có token → Login, đăng nhập xong đi tiếp tới màn định mở (kể cả sau khi hết phiên). Màn công khai → `const XRoute().location` vào `_publicPaths`. Còn token mà mở Login → Home.
- Deep link `lubaseriverpod://app/<path>` chạy sẵn cho mọi route (link mẫu: `README.md` § Chạy và thử deep link).
- **Param**: field không có trong path → query (`userId` → `user-id`); `:id` → path param; `make gen`. `int?` sai → `null`; `int` sai/thiếu → về `/` qua `onException`. Đi Route → Page (constructor) → ViewModel bằng `NotifierProvider.autoDispose.family` (mẫu `lib/view/features/detail/`). Param từ deep link là **input không tin cậy**: khai báo đúng kiểu, tự kiểm phần nghiệp vụ (độ dài, phạm vi) trước khi gọi API; hiển thị bằng `Text` thì an toàn.
- Mở màn từ ngoài cây widget (push notification): sau `runApp` trong `main.dart`, `container.read(routerProvider).go(location)` — `location` phải qua `isInAppLocation`; guard và `from` tự áp dụng.

### Logging
- `LoggerHelper` chỉ chạy ở debug. `LoggerInterceptor` (debug) in method, URL (bỏ query, userinfo), status, thời gian — **không** body, header, query, `err.message` (path vẫn in: không đặt bí mật trong path); xem body: Flutter DevTools → Network (debug/profile). Không dùng `print` hay `LogInterceptor` của Dio.
- Lỗi không bắt được về `reportError` (`lib/utils/error/error_reporter.dart`) — nơi gắn Crashlytics/Sentry.

## Thêm một feature (checklist)

1. `data/models/<domain>/` — DTO → `make gen`.
2. `ApiConstants` + `DioClient` + `repositories/<domain>/<domain>_repository.dart` (+ field trong `Repository`, export `data/index.dart`).
3. `view/features/<feature>/<feature>_state.dart` + `<feature>_view_model.dart`.
4. `<feature>_page.dart` kế thừa `BasePage`, override `provider`.
5. Route: `class XRoute extends GoRouteData with $XRoute`, path ghi một lần trong `@TypedGoRoute(path: …)` (nơi khác → `const XRoute().location`) → `make gen`; § Điều hướng & deep link.
6. String vào **mọi** `intl_*.arb` → `make l10n`.
7. Test (mục Test) → `make check` xanh.

## Test

Bảng file test, mẫu từng mức: `test/README.md`.
- Test của base là hợp đồng: sửa `core/`, `utils/`, `data/services/`, `view/entities/` → cập nhật test tương ứng.
- ViewModel luôn có test (state ban đầu, mỗi public method, lỗi repository); Page khi có UI logic; Repository/DTO/Network khi có logic. Lỗi API: ném `DioException` thật.
- Luồng nhiều bước / race: đi qua đúng hàm người dùng kích hoạt (vd. `AuthRepository.login`), không ghi thẳng storage/state.
- Không mạng thật, không chờ thời gian thật (fake / `Completer`); tên test mô tả hành vi; mỗi test độc lập; fake dùng chung sửa một chỗ (`test/helpers/fakes.dart`).
- Test canh quy tắc ghi `reason:` nói **cách sửa** — người đọc lỗi tiếp theo thường là agent.

## Quy ước code

- File `snake_case.dart`, class `PascalCase`; hậu tố `Page`, `ViewModel`, `State`, `Entity`, `Model`, `Repository`.
- Import nội bộ tương đối, ưu tiên barrel; thêm file vào `core/`, `data/`, `utils/` → thêm export.
- Không đặt top-level function/provider tên `repository` (che getter của `BaseViewModel`).
- Comment chỉ giải thích *tại sao*; doc công khai song ngữ Anh–Việt.

## Giới hạn đã biết

- Base URL 3 môi trường cùng một URL mock (`ApiConstants`); API refresh `POST /auth/refresh` là giả định — xác nhận với backend.
- Dev đăng nhập giả, lỗi release chỉ ghi log thiết bị: `grep -rn "shortcut:" lib`.
- `showAppDialog`: Material trên Android, Cupertino trên iOS/macOS (theo `Theme.of(context).platform`; thêm web → xét lại: trình duyệt trên macOS/iOS ra Cupertino).
- `onDisappearedPage`/`onAppearedPage` không chạy khi đổi tab trong `TabBarView`/`PageView` (không đặt `TickerMode`): theo dõi `TabController`/`PageController` nếu cần.
- Overlay loading bỏ focus của page, không trả lại khi xong (người dùng bàn phím Tab lại từ đầu).
- Guard chỉ kiểm **có** token. Chưa có https App Links/Universal Links; 3 flavor Android chung scheme → hệ thống hỏi chọn app.
- Ngôn ngữ mặc định `en` (`SupportLocale.defaultLocale`), chưa theo máy, không lưu lựa chọn.
- Chỉ Android + iOS; thêm nền tảng: `flutter create --platforms=<…> --org <org> -e .` (thiếu `-e` → test mẫu đỏ).
