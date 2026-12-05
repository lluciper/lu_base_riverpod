<h1 align="center">luBaseRiverpod</h1>

<p align="center">
  Base Flutter <b>MVVM + Riverpod 3</b> (Android + iOS) để khởi tạo app mới thật nhanh — đã có sẵn đăng nhập, refresh token,<br>
  deep link, 3 môi trường, đa ngôn ngữ, test và CI. Clone về, đổi tên, viết feature. ✨
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.47-02569B?logo=flutter" alt="Flutter 3.47">
  <img src="https://img.shields.io/badge/Dart-3.13-0175C2?logo=dart" alt="Dart 3.13">
  <img src="https://img.shields.io/badge/Riverpod-3-00B8D4" alt="Riverpod 3">
  <img src="https://img.shields.io/badge/Kiến_trúc-MVVM-8E44AD" alt="MVVM">
  <a href="https://github.com/lluciper/luBaseRiverpod/actions/workflows/ci.yml"><img src="https://github.com/lluciper/luBaseRiverpod/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
</p>

> README giới thiệu, dẫn đường và giữ lệnh chạy/build. Quy tắc kỹ thuật ở [`CLAUDE.md`](CLAUDE.md) (cơ chế chi tiết ở doc comment của code), bảng file test và cách viết test ở [`test/README.md`](test/README.md); mục tiêu và quy tắc nghiệp vụ ở [`PROJECT.md`](PROJECT.md).

---

## Mục lục

1. [Base có gì?](#-base-có-gì)
2. [Chuẩn bị máy](#-chuẩn-bị-máy)
3. [Bắt đầu một project mới từ base](#-bắt-đầu-một-project-mới-từ-base)
4. [Chạy và thử deep link](#-chạy-và-thử-deep-link)
5. [Kiến trúc trong 3 hình](#-kiến-trúc-trong-3-hình)
6. [Thêm feature, sửa lỗi](#-thêm-feature-sửa-lỗi)
7. [Làm việc cùng Claude Code](#-làm-việc-cùng-claude-code)
8. [Tìm gì ở đâu](#-tìm-gì-ở-đâu)

---

## 🌸 Base có gì?

| | Tính năng | Ghi chú |
|---|---|---|
| 🏛️ | **MVVM + Riverpod 3** | `BasePage` / `BaseViewModel`, quy tắc phụ thuộc giữa các tầng rõ ràng |
| 🔐 | **Đăng nhập & token** | Lưu token an toàn, refresh **một lần dùng chung** khi nhiều request cùng 401, retry tự động, chính sách kết thúc phiên rõ ràng |
| 🔗 | **Deep link** | `lubaseriverpod://app/<màn>`; chưa đăng nhập thì qua Login rồi **đi tiếp đúng màn**; có param |
| 🧭 | **Điều hướng typed** | go_router + go_router_builder, guard đăng nhập, hết phiên tự về Login |
| 🌍 | **3 môi trường** | dev / stg / prod qua `dart_defines/*.json`, Android flavor cài song song, cấu hình VS Code sẵn |
| 🗣️ | **Đa ngôn ngữ** | Tiếng Anh + Tiếng Việt (ARB), đổi ngôn ngữ lúc chạy qua `localeProvider` |
| 🌗 | **Sáng / tối** | Đổi theme lúc chạy qua `themeProvider`, màu qua `context.colors` |
| 🚨 | **Xử lý lỗi** | Thông báo lỗi thân thiện (hiện thông báo của server), một chỗ gom lỗi để gắn Crashlytics/Sentry |
| ⏳ | **Loading** | Overlay tự tắt khi **mọi** request xong, chặn chạm, bàn phím và trình đọc màn hình |
| 🧪 | **Test + CI** | Hơn 100 test bảo vệ hành vi của base, GitHub Actions kiểm tra code sinh, format, analyze, test |
| 🤖 | **Skill cho Claude Code** | `/project-setup`, `/feature-team`, `/bugfix-team` — làm việc như một team BA, DEV, QA, Tech Lead |

---

## 💻 Chuẩn bị máy

- **Flutter 3.47.x** (`flutter --version`).
- **Xcode** (build iOS) và **Android Studio** (có sẵn JDK 17+ và Android SDK).
- Chấp nhận license một lần: `flutter doctor --android-licenses` và `sudo xcodebuild -license accept` (sau mỗi lần Xcode tự cập nhật — thiếu nó thì cả `flutter test` cũng lỗi).
- **VS Code** + extension *Flutter* (để dùng các cấu hình chạy có sẵn).
- `make` (macOS có sẵn).

Kiểm tra nhanh: `flutter doctor` không còn mục đỏ nào ở Flutter / Android / Xcode.

---

## 🚀 Bắt đầu một project mới từ base

### Bước 1 — Tạo repo từ base

```bash
git clone git@github.com:lluciper/luBaseRiverpod.git my_app
cd my_app
rm -rf .git && git init -b main  # bỏ lịch sử của base; nhánh `main` để CI chạy
```

> Hoặc bấm **Use this template** trên GitHub nếu repo được bật chế độ template.

**Giữ liên kết với base** để nhận bản sửa về sau: trước `rm -rf .git`, ghi lại commit base (`git rev-parse HEAD`, vd. vào `docs/project-log.md`), rồi `git remote add base git@github.com:lluciper/luBaseRiverpod.git`. **Phần base** (bỏ đường dẫn dự án đã xoá; `app.dart`, `app_router.dart`, `CLAUDE.md` có phần riêng của dự án nên có thể phải gộp tay):

```bash
BASE=(lib/main.dart lib/app.dart lib/app_router.dart lib/core lib/data/services lib/data/repositories/auth lib/utils lib/view/entities test android/app/build.gradle.kts .github makefile CLAUDE.md .claude)
git fetch base && git diff <commit đã ghi> base/main -- "${BASE[@]}" | git apply -3   # nhận bản sửa, xem lại trước khi commit
git format-patch -1 <commit> -- "${BASE[@]}"                                         # chiều ngược lại: sửa lỗi base ở dự án → git apply ở repo base
```

### Bước 2 — Cài đặt và kiểm tra

```bash
make init        # pub get + sinh code + l10n
make check       # format + analyze + test → phải xanh
```

### Bước 3 — Chạy thử base trước khi sửa gì

VS Code → **Run and Debug** → chọn **`dev iOS`** hoặc **`dev Android`** → ▶️

Ở môi trường **dev**, base **đăng nhập giả** (chưa có API thật): nhập **email hợp lệ bất kỳ + mật khẩu ≥ 8 ký tự**, ví dụ `test@example.com` / `12345678`.

### Bước 4 — Biến base thành app của bạn

**Cách nhanh (khuyến nghị):** mở project bằng Claude Code rồi chạy

```
/project-setup <mô tả dự án, PRD, tài liệu API, Figma, brand guideline…>
```

Skill sẽ hỏi lại những gì còn thiếu, ghi mục tiêu vào [`PROJECT.md`](PROJECT.md), cấu hình base và lập backlog feature.

**Cách tay:** làm theo [`setup-checklist.md`](.claude/skills/project-setup/setup-checklist.md) — đủ từng việc (tên app, bundle id, scheme deep link, base URL, API đăng nhập, màu/font, ngôn ngữ, nền tảng, ký app…) và đúng từng file.

### Bước 5 — Kiểm tra rồi commit

```bash
make gen && make l10n
dart format lib test
make check
git add -A && git commit -m "Init project from luBaseRiverpod"
```

Đẩy lên GitHub là CI chạy tự động.

---

## 🏃 Chạy và thử deep link

Chạy: VS Code → **Run and Debug** → chọn `dev|stg|prod` × `iOS|Android` (`.vscode/launch.json`). Dòng lệnh:

```bash
flutter run --flavor dev --dart-define-from-file=dart_defines/develop.json   # Android: bắt buộc --flavor
flutter run --dart-define-from-file=dart_defines/develop.json                # iOS
flutter build appbundle --flavor prod --dart-define-from-file=dart_defines/production.json
flutter build ipa --dart-define-from-file=dart_defines/production.json
```

| Môi trường | File define | `ENV` | Android flavor |
|---|---|---|---|
| dev | `dart_defines/develop.json` | `development` | `dev` (`….dev`, "… Dev") |
| stg | `dart_defines/stage.json` | `staging` | `stage` (`….stg`, "… Stg") |
| prod | `dart_defines/production.json` | `production` | `prod` (applicationId gốc) |

Android có flavor (`android/app/build.gradle.kts`, cài song song 3 bản); iOS không có (một bundle id). Quy tắc của `ENV`, thêm môi trường: [`CLAUDE.md` § Môi trường](CLAUDE.md#môi-trường).

Định dạng deep link: **`lubaseriverpod://app/<đường dẫn>`**

| Link | Kết quả |
|---|---|
| `lubaseriverpod://app/home` | Màn Home |
| `lubaseriverpod://app/login` | Màn Login (đang đăng nhập → Home) |
| `lubaseriverpod://app/home/detail?id=42` | Màn Chi tiết — "Tham số: 42" |
| `lubaseriverpod://app/home/detail?id=Xin%20ch%C3%A0o` | "Tham số: Xin chào" (mã hoá URL) |

```bash
# iOS Simulator
xcrun simctl openurl booted "lubaseriverpod://app/home/detail?id=42"
# Android (chọn đúng bản: .dev / .stg / gốc)
adb shell 'am start -a android.intent.action.VIEW -c android.intent.category.BROWSABLE -d "lubaseriverpod://app/home/detail?id=42"' com.example.lubaseriverpod.dev
```

Máy thật: dán link vào Notes / Safari / Chrome rồi bấm.

---

## 🧱 Kiến trúc trong 3 hình

### Luồng MVVM

```mermaid
flowchart LR
  V["View<br/>*_page.dart · widgets/"] -->|gọi hàm| VM["ViewModel<br/>*_view_model.dart"]
  VM -->|repository.auth…| R["Repository<br/>data/repositories"]
  R --> S["Services<br/>DioClient · AuthSession · SharePreference"]
  S -->|HTTP| API[("Backend")]
  VM -. state .-> V
```

Một page trông như thế này:

```dart
final _provider = NotifierProvider.autoDispose<LoginViewModel, LoginState>(LoginViewModel.new);

class _LoginPageState extends BasePageState<LoginPage, LoginViewModel> {
  @override
  ViewModelProvider<LoginViewModel, LoginState> get provider => _provider;

  @override
  Widget buildBody(BuildContext context) => Text(
        _provider.listen(ref, (s) => s.email.value ?? ''), // chỉ rebuild khi field này đổi
      );

  void onPressLogin() => run(
        viewModel.onPressLogin(),
        loading: true,                                    // overlay tới khi xong
        onSuccess: (_) => const HomeRoute().go(context),  // lỗi → dialog thân thiện
      );
}
```

### Token hết hạn

```mermaid
sequenceDiagram
  participant App
  participant I as DioInterceptor
  participant API
  App->>I: request kèm Bearer token
  I->>API: gửi request
  API-->>I: 401 token hết hạn
  I->>API: POST refresh (MỘT lần cho mọi request đang lỗi)
  alt refresh thành công
    API-->>I: token mới
    I->>API: retry request
    API-->>App: 200 — dùng tiếp bình thường
  else server từ chối (400/401/403)
    I-->>App: xoá token → router tự về Login
  else mất mạng / timeout / 5xx
    I-->>App: báo lỗi, GIỮ phiên, lần sau refresh lại
  end
```

### Deep link khi chưa đăng nhập

```mermaid
flowchart LR
  L["lubaseriverpod://app/home/detail?id=42"] --> Q{"Đã đăng nhập?"}
  Q -- Có --> D["Màn Chi tiết<br/>Tham số: 42"]
  Q -- Chưa --> LG["Login<br/>from=/home/detail?id=42"]
  LG -->|đăng nhập xong| D
```

Quy tắc đầy đủ đằng sau 3 hình — cấu trúc thư mục, quy tắc phụ thuộc, MVVM, khi nào kết thúc phiên, deep link, thông báo lỗi, i18n — ở [`CLAUDE.md`](CLAUDE.md).

---

## ➕ Thêm feature, sửa lỗi

- **Feature:** `/feature-team <yêu cầu, ticket, API spec hoặc ảnh Figma>`. Làm tay: [`CLAUDE.md` § Thêm một feature](CLAUDE.md#thêm-một-feature-checklist).
- **Lỗi:** `/bugfix-team <mô tả lỗi, log, ảnh chụp>`.
- Trước khi commit: `make check` xanh. Quy tắc test: [`CLAUDE.md` § Test](CLAUDE.md#test); bảng file test và cách viết: [`test/README.md`](test/README.md).

---

## 🤖 Làm việc cùng Claude Code

Claude đọc [`CLAUDE.md`](CLAUDE.md) và [`PROJECT.md`](PROJECT.md) tự động. Ba skill `/project-setup`, `/feature-team`, `/bugfix-team` làm việc như một team (BA, DEV, QA, Tech Lead trao đổi qua lại, review, nghiệm thu) — xem [`CLAUDE.md` § Skills](CLAUDE.md#skills).

---

## 🧭 Tìm gì ở đâu

| Cần | Ở đâu |
|---|---|
| Quy tắc kỹ thuật: lệnh `make`, cấu trúc, quy tắc code, quy tắc test, giới hạn đã biết | [`CLAUDE.md`](CLAUDE.md) |
| Lệnh chạy/build, bảng môi trường, thử deep link | [Chạy và thử deep link](#-chạy-và-thử-deep-link) |
| Bảng file test, cách viết test | [`test/README.md`](test/README.md) |
| Mục tiêu, phạm vi, backlog, quy tắc nghiệp vụ | [`PROJECT.md`](PROJECT.md) (lịch sử: [`docs/project-log.md`](docs/project-log.md)) |
| Dựng dự án mới: sửa file nào | [`setup-checklist.md`](.claude/skills/project-setup/setup-checklist.md) |
| Gặp lỗi: triệu chứng → nguyên nhân | [`diagnosis-guide.md`](.claude/skills/bugfix-team/diagnosis-guide.md) |
| Giới hạn hiện tại của base | [`CLAUDE.md` § Giới hạn đã biết](CLAUDE.md#giới-hạn-đã-biết) |

---

<p align="center"><i>Dori bug! 🎉</i></p>
