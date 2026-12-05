# Review guide — Tech Lead (theo `ponytail-review`)

Nguồn duy nhất cho **cách review**, bảng **Bẫy đã gặp** và **review độc lập**; quy tắc được soát là của `CLAUDE.md`, "xong" là `CLAUDE.md` § Xong khi. Dùng ở bước Review của các skill. Review như người sẽ bị gọi dậy lúc 3 giờ sáng nếu thay đổi này hỏng. Ưu tiên: **đúng** → **an toàn** → **chịu được tải thật** → **logic rủi ro có test** → **nhanh** → **gọn**.

## Phạm vi đọc

- Thay đổi của việc vừa làm: `git diff` + file mới (`git status`); file đã đọc trong phiên mà không đổi thì không đọc lại.
- Code thay đổi chạm tới: caller, hàm được gọi, test liên quan. Lần theo dữ liệu: **vào** từ đâu (input người dùng, response API, deep link, storage) → **lưu** ở đâu (state, `SecureStorage`, `SharePreference`, cache trong bộ nhớ) → **ra** đâu (UI, request, log).
- Đổi chữ ký / giá trị trả / hành vi → grep **mọi** caller, và cả tài liệu: nguồn của quy tắc (bảng đầu `CLAUDE.md`) đổi theo, không file nào còn chép bản cũ — người sau (và Claude) làm theo tài liệu.
- Đổi dependency → lockfile đổi theo. Tải: đánh giá theo bối cảnh app (số item trong list, tần suất gọi API, request song song), ghi giả định tải đã dùng.

## Tìm gì (theo thứ tự)

1. **Bug** — kết quả sai, crash, edge case bị bỏ, caller bị hỏng, AC chưa đạt.
2. **Rủi ro** — bảo mật: token/dữ liệu nhạy cảm lọt vào log hoặc sang host khác, deep link/tham số route không kiểm tra, dữ liệu server dùng không validate; mất dữ liệu: lỗi bị nuốt, thứ tự ghi sai.
3. **Tải thật** — race (bấm liên tục, request song song, refresh token, đăng xuất giữa chừng), rebuild thừa (selector trả object mới), list không giới hạn, gọi API lặp, `ref` dùng sau dispose.
4. **Thiếu test** — logic rủi ro mới không có test nào đỏ khi nó hỏng.
5. **Hiệu năng** — chậm rõ rệt là vấn đề; tối ưu nhỏ chỉ là gợi ý.
6. **Gọn** — code chết, helper/base có sẵn mà không dùng, SDK/framework làm được, abstraction sớm, code gần trùng, hàm làm nhiều việc không liên quan, vi phạm quy tắc phụ thuộc.

## Bẫy đã gặp trong base này

Mỗi dòng là một lỗi thật đã xảy ra (hoặc suýt) trong base — chúng lặp lại vì trông vô hại lúc viết. Diff chạm vùng nào thì soát dòng của vùng đó.

| Vùng | Hỏi | Vì sao |
|---|---|---|
| Request & token | Token chỉ tới **origin** của API (scheme + host + port) — so với `baseUrl` của Dio dùng chung, không phải của request (client Retrofit có `@RestApi(baseUrl:)` riêng)? Request refresh có rơi vào xử lý 401 của chính nó không? Header khai báo trên request có bị ghi đè? Request của phiên đã kết thúc — do đăng xuất **hoặc đăng nhập tài khoản khác khi chưa đăng xuất** — có bị refresh / gửi lại bằng token phiên mới? | Token lọt sang host ngoài (doc `isAuthenticatedPath`) · triệu chứng: `diagnosis-guide.md` § Mạng & API (request treo, upload/tải file bị từ chối, tài khoản trước) |
| Vòng đời page | Có đổi state provider trong `onInitState`/build? Tham số route đổi mà State giữ nguyên thì sao? | `diagnosis-guide.md` § State & Riverpod (`Tried to modify a provider…`, deep link cùng màn khác tham số) |
| Accessibility | Overlay/loading có chặn cả trình đọc màn hình và bàn phím, không chỉ chặn chạm? `GestureDetector` bọc nội dung có gộp semantics (thiếu `excludeFromSemantics`)? | Trình đọc màn hình hoặc Enter/Space (bàn phím ngoài) bấm được nút dưới overlay → request gửi hai lần · cả page thành một nút, trình đọc màn hình đọc một khối |
| Log | Log mới có in body, header, query, `err.message` (chứa URL kèm query)? Dùng `print`/`LogInterceptor`? | Mật khẩu, OTP, `?token=` lọt vào log — `LoggerInterceptor` chỉ in method/URL/status (doc của file) |
| Huỷ request | Lỗi do `CancelToken` có bị coi là lỗi thật (dialog, report, đổi thành "mất mạng")? | `diagnosis-guide.md` «Dialog lỗi hiện khi request bị huỷ» |
| Sau `await`, callback trễ, dispose | Còn `mounted` (State) / `ref.mounted` (Notifier)? Callback của package (timer, stream) có chạy sau dispose? `onDispose` của page có dùng `viewModel`/`ref`? | `diagnosis-guide.md` «Cannot use "ref" after the widget was disposed» |
| Lỗi mạng | Rớt mạng **giữa chừng** (upload, nhận body) được xử lý như mất mạng chưa? Kiểu bắt có rộng quá (`IOException` gồm cả `FileSystemException`)? | Rớt giữa chừng Dio báo `unknown` → người dùng thấy "lỗi không xác định" · bắt quá rộng → file upload bị xoá báo "mất mạng", bug bị giấu |
| Dialog / route | `pop` đóng route của chính nó hay route trên cùng? Route có kiểu (`showDialog<R>`) mà bị pop giá trị khác kiểu? Kết quả/route lấy từ field dùng chung hay từ chính lần gọi? | Đóng nhầm dialog đè lên · pop khác kiểu → ném lỗi, bản release kẹt dialog (`showAppDialog` dùng route không kiểu) |
| Refactor "tương đương" | Bản viết gọn còn gọi đủ hàm như cũ? | Mất side effect mà doc hứa (`x ??= f()` không gọi `f` khi đã có giá trị) |
| Trạng thái trong bộ nhớ | Đọc–ghi–xoá chen nhau thì giá trị nào thắng (đăng xuất giữa lúc đọc/refresh, đăng nhập lại ngay sau đó)? Kiểm phiên rồi mới `await` (ghi token thứ hai, gắn header khi gửi lại) — ai chen vào khe đó? Object dùng lại nhiều lần (dialog giữ làm field) có mang trạng thái của lần trước (kết quả, `context`, chuỗi theo ngôn ngữ)? | Phiên đã đăng xuất sống lại · refresh cũ xoá phiên mới · dữ liệu tài khoản trước (`diagnosis-guide.md`) · dialog dùng lại trả kết quả cũ (người dùng huỷ mà xoá/thanh toán vẫn chạy), `dismiss()` muộn pop page bên dưới |
| Lỗi I/O, bug bị nuốt | Lỗi Keychain/Keystore/file — hay bug trong interceptor/refresh — bị nuốt im lặng (không tới `reportError`)? Có chặn khởi động app? | Lỗi im lặng: đăng nhập "thành công" rồi về Login, app đứng ở splash, bị đăng xuất mà bản release không ghi lại gì, bug chỉ hiện "lỗi không xác định" |
| Bản release | Còn đúng khi `--obfuscate` (không so `runtimeType.toString()` với chuỗi)? Thiếu `--dart-define-from-file`, hoặc `--flavor` đi với file define của môi trường khác thì sao? | `diagnosis-guide.md` «Lỗi chỉ ở bản release», «Mở app ra màn xám» |
| i18n | Widget `const` có dùng `S.current`? | `diagnosis-guide.md` «Đổi ngôn ngữ nhưng có text không đổi» |
| Hành vi framework | Kết luận về cách package/framework chạy đã kiểm chưa (`CLAUDE.md` § Luật làm việc)? | Lỗi khó nhất của base đều từ đoán sai (`Theme.of`, Dio cancel, go_router chuẩn hoá URL) |
| Test | Test mới có đỏ được không nếu code sai? Có đi qua hàm thật, hay giả lập bước bằng cách ghi thẳng storage/state (`CLAUDE.md` § Test)? Test có đổi ngôn ngữ mà dùng `tester.pageBack()`? | Test không bao giờ đỏ (URL bị go_router chuẩn hoá về `/`; ghi thẳng token nên không thấy lỗi trong `login`; tự dựng router nên bỏ sót `refreshListenable` của `routerProvider`) · `pageBack()` tìm tooltip `'Back'` → tiếng Việt không thấy (bấm `find.byType(BackButton)`) |

Gặp lỗi mà review lẽ ra phải bắt → **chặn bằng máy trước** (test hồi quy, test cấu hình như `platform_config_test`, lint ở `analysis_options.yaml`, `assert` — máy kiểm mọi lần, không phụ thuộc người đọc nhớ); chỉ phần không tự động được mới thêm dòng vào bảng này, hoặc sửa dòng cùng vùng nếu đã có (không tạo dòng trùng).

## Trước khi ghi một phát hiện

- Nêu được **tình huống/input cụ thể** dẫn tới kết quả sai; không có → không ghi.
- Kiểm lại: caller có thật, giá trị có thể rỗng thật, code thật sự không được dùng (grep cả test và tài liệu).
- `// shortcut:` có ghi giới hạn là **quyết định**, không phải lỗi — trừ khi tải dự kiến vượt giới hạn đó.
- Đề xuất cách sửa nhỏ nhất, ưu tiên **xoá** code. Không góp ý style, không lo ngại chung chung.

## Cách ghi

```
<2–3 câu: thay đổi này làm gì>

**Phải sửa**
1. <code đang làm gì> — <vấn đề, tình huống cụ thể> — <cách sửa> — <cái giá nếu bỏ qua>

**Nên sửa**
2. …

**Có thì tốt**
3. …

Kết luận: Ship | Sửa 1, 3 trước. (Có thể bỏ ~N dòng.) Chưa kiểm tra: …
```

Không có phát hiện: `Ổn. Ship.` + một dòng đã kiểm những gì. Câu ngắn, giải thích thuật ngữ ở lần đầu.

## Review độc lập (subagent)

Tác giả dễ bị "ám thị" bởi chính cách mình đã nghĩ; người đọc mới thấy ngay chỗ bị bỏ sót. Reviewer để tự do (đọc cả repo, chạy mọi test, chấm điểm) tốn cỡ 400k token mỗi lần — hai agent dưới đã khoanh phạm vi, ràng buộc (không sửa repo, probe ngoài repo) và cách trả về trong file của chúng.

**Diện review độc lập** (cũng là ranh giới "việc nhỏ" ở luật 6 của `team-handoffs.md`):
- diff đổi **logic** ở `lib/core/`, `lib/data/services/`, token/xác thực/lưu trữ, hoặc guard/redirect/xử lý deep link — thêm route/màn theo mẫu, chuỗi, test thì không tính;
- diff lớn (khoảng ≥ 300 dòng code, không tính file sinh và test); hoặc
- người dùng yêu cầu.

**Gọi ai**: việc không phải việc nhỏ → `flutter-reviewer` (đúng, race, vòng đời, gọn, test đỏ được). Diff chạm token/phiên, interceptor, logging, lưu trữ, guard/deep link, cấu hình native (quyền, scheme) → thêm `flutter-security-reviewer`, chạy song song. Nhiều reviewer cùng loại tốn token mà ít khi thêm phát hiện.

**Prompt** chỉ cần: mục tiêu thay đổi 1–3 câu; danh sách file / lệnh diff (`git diff -- <file…>`, file mới đọc trực tiếp); thư mục tạm cho probe; workaround môi trường nếu có. Đưa code, **không** đưa kết luận hay nghi ngờ của mình — prompt có sẵn giả thuyết thì reviewer thường chỉ xác nhận lại nó.

**Sau đó** kiểm từng phát hiện trước khi sửa: tái hiện bằng test (đỏ) hoặc lần đúng đường code; không tái hiện được → bác bỏ, ghi lý do (reviewer cũng có thể sai).

## Trong quy trình team

Bước Review của mọi skill (skill chỉ nêu thêm phần soát riêng của nó):
0. **Máy kiểm trước, người đọc sau**: `make check` (+ build khi đụng cấu hình native), grep tên/quy tắc vừa đổi phải ra rỗng — đỏ thì về DEV, chưa review. Review bằng mắt dành cho thứ máy không kiểm được (đúng ý, race, bảo mật, thiết kế).
1. Người review: việc nhỏ → người điều phối; còn lại → agent theo § Review độc lập. Review theo các mục trên; đọc diff như của người lạ — vừa thêm trạng thái, cache, listener, timer nào, chen với đăng xuất, huỷ request, dispose thì sao?
2. Góp ý gửi DEV theo mẫu 6 của `team-handoffs.md`:
   - **Phải sửa**: DEV sửa ngay, chạy lại `make check`, review lại phần đã sửa.
   - **Nên sửa**: sửa nếu trong phạm vi việc đang làm; ngoài phạm vi → đưa vào báo cáo.
   - **Có thì tốt**: chỉ báo cáo.
