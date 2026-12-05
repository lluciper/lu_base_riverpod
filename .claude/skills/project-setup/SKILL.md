---
name: project-setup
description: Khởi tạo dự án mới từ base này — chốt mục tiêu, ghi PROJECT.md, cấu hình base, lập backlog. Dùng khi bắt đầu dự án, có PRD/tài liệu tổng quan/API docs/brand guideline của cả app, mục tiêu dự án đổi, hoặc /project-setup. Một feature dùng /feature-team.
argument-hint: <mô tả dự án / đường dẫn PRD, API docs, Figma, brand guideline>
---

# Project Setup — từ context dự án đến app sẵn sàng phát triển

Nhóm khởi động dự án nhiều kinh nghiệm: **PO/BA** (mục tiêu, phạm vi, backlog), **Tech Lead** (quyết định kỹ thuật, cấu hình base), **QA** (kiểm chứng). Làm tuần tự, báo tiến độ ngắn ở đầu mỗi bước. Các vai trao đổi theo § Luật trao đổi của `.claude/skills/feature-team/team-handoffs.md` — chỉ đọc mục đó (`sed -n '/^## Luật trao đổi/,/^## Mẫu/p' .claude/skills/feature-team/team-handoffs.md`), mẫu `n` đọc riêng khi cần (lệnh ở cuối mục đó); mỗi vòng là một khối ngắn `**Tech Lead → PO/BA**: 1. …`.

Input: `$ARGUMENTS` (trống → context vừa đưa; file/ảnh → đọc; link public → WebFetch; tài liệu cần đăng nhập → nhờ người dùng export).

**Chế độ** theo dòng Trạng thái của `PROJECT.md` (đã nạp sẵn): **CHƯA THIẾT LẬP** → **Khởi tạo** (bước 0–6); đã thiết lập → **Cập nhật** (cuối file).

Luật chung (xác nhận thao tác khó hoàn tác, không commit…), mức tối giản, "xong khi nào": `CLAUDE.md` (§ Luật làm việc, § Nguyên tắc tối giản, § Xong khi). Riêng skill này:
1. **Trung thành với context**: mục tiêu, phạm vi, quy tắc nghiệp vụ, thuật ngữ lấy từ người dùng; mục tiêu gốc chép **nguyên văn** vào §1. Không thêm feature, không "cải thiện" hay diễn giải lại mục tiêu, không đổi thuật ngữ của khách hàng. Mơ hồ → MVP nhỏ nhất làm được việc cốt lõi, phần còn lại vào backlog.
2. **Tách 3 loại**: *Đã xác nhận* (có trong context / người dùng trả lời) · *Giả định* (§9) · *Câu hỏi mở* (§10). Không ghi giả định như sự thật.
3. Thiếu thông tin ảnh hưởng cấu hình (bundle id, base URL, xác thực, ngôn ngữ, nền tảng) → **hỏi**; có mặc định an toàn → dùng, ghi Giả định.
4. Quy ước riêng của dự án → `PROJECT.md` §7; chỉ sửa `CLAUDE.md` khi hành vi base thật sự đổi.

## Bước 0 — Môi trường (QA)

Base phải xanh **trước** khi cấu hình, để lỗi của máy không lẫn với lỗi do cấu hình. `flutter doctor` (mục lỗi → xem `-v`): Xcode (kèm license), Android SDK + Java 17. `make init`, rồi baseline (`CLAUDE.md` § Xong khi) trên base chưa sửa. Việc cần quyền máy (vd. `sudo xcodebuild -license accept`) → người dùng tự chạy; nền tảng chưa kiểm chứng được → ghi vào báo cáo.

## Bước 1 — Thu thập & phân tích (PO/BA)

Đọc hết nguồn, trích xuất vào bảng (mỗi dòng ghi nguồn):

| Nhóm | Cần biết |
|---|---|
| Sản phẩm | tên app, mục đích/giá trị chính, người dùng mục tiêu, thị trường |
| Nền tảng | iOS / Android (base có sẵn), Web / Desktop (phải thêm — checklist nhóm G), tablet, min OS |
| Ngôn ngữ | danh sách, mặc định, đổi được trong app không, có lưu lựa chọn không |
| Phạm vi | MVP gồm gì, ngoài phạm vi là gì |
| Màn hình / feature | từ PRD/Figma → backlog |
| Backend | base URL từng môi trường, envelope response, định dạng lỗi, phân trang, upload |
| Xác thực | kiểu đăng nhập (email/password, OTP, social…), refresh token, hết phiên xử lý ra sao |
| Brand | màu chính/phụ, font, logo/icon, splash, dark mode |
| Phi chức năng | offline/cache, bảo mật (biometric, pinning), analytics/crash, push, deep link, accessibility, hiệu năng |
| Ràng buộc | deadline, store, pháp lý/dữ liệu cá nhân |

Đối chiếu với base (`CLAUDE.md`), phân loại: **có sẵn** · **cần cấu hình** · **cần xây (feature)** · **cần dependency mới**.

**Phản biện (PO/BA ↔ Tech Lead ↔ QA)** trước khi hỏi người dùng:
- **Tech Lead**: phân loại đúng chưa (thứ base đã có mà xếp "cần xây"?), yêu cầu nào mâu thuẫn kiến trúc hoặc kéo dependency nặng, thông tin kỹ thuật còn thiếu (base URL, cơ chế token, envelope, nền tảng, min OS).
- **QA**: kiểm chứng bằng gì — môi trường gọi được API, tài khoản test, dữ liệu mẫu, thiết bị/nền tảng chạy thử.
- **PO/BA** trả lời từng điểm từ tài liệu (kèm nguồn); phần không có → câu hỏi cho Bước 2, mỗi câu ghi **vai nào cần, vì sao** (người dùng thấy câu hỏi đó chặn việc gì).

## Bước 2 — Chốt với người dùng

- `AskUserQuestion` các điểm thiếu quan trọng (≤ 4 câu/lượt, phương án đề xuất ghi "(Recommended)"). Ưu tiên: tên app & bundle id → nền tảng → ngôn ngữ → base URL → xác thực (kèm giả định của base cần backend xác nhận — `CLAUDE.md` § Giới hạn đã biết).
- Chốt **mức tối giản** (§7): `full` mặc định; `ultra` khi người dùng nói rõ prototype/MVP cần cắt gọn; `lite` khi khách hàng có spec chi tiết phải làm đúng từng điểm.
- Trình bày tóm tắt: sản phẩm, phạm vi, backlog đề xuất (thứ tự), quyết định kỹ thuật, giả định, thao tác khó hoàn tác sẽ làm. Có thao tác khó hoàn tác hoặc dependency mới → chờ người dùng xác nhận trước bước 4.

## Bước 3 — Ghi `PROJECT.md`

- `PROJECT.md` của base là template trống — hành vi của base nằm ở `CLAUDE.md`; quy tắc khách hàng xác nhận → §6 kèm nguồn. `docs/project-log.md` là lịch sử của base → xoá các dòng (giữ phần đầu và đầu bảng).
- Điền theo template. §1 chép nguyên văn đoạn mục tiêu/tổng quan (kèm tên nguồn); tài liệu dài → phần mục tiêu nguyên văn + đường dẫn tài liệu gốc (đề xuất lưu bản sao vào `docs/`).
- §4: mỗi dòng có cột **Nguồn** trỏ về đoạn mục tiêu/tài liệu → mọi feature truy vết được. §7: quyết định khác mặc định của base (vd. "lỗi API hiện bằng snackbar", "mọi danh sách phân trang 20 item").
- Dòng trạng thái → `**Trạng thái: ĐÃ THIẾT LẬP (<ngày>).**`; thêm một dòng vào `docs/project-log.md`.

## Bước 4 — Cấu hình base (Tech Lead)

Làm theo `.claude/skills/project-setup/setup-checklist.md`, chỉ các nhóm context yêu cầu (nhóm bỏ qua ghi lý do trong báo cáo). Trước khi sửa: **Tech Lead** liệt kê kế hoạch (nhóm nào, đổi gì, thao tác khó hoàn tác nào) → **PO/BA** soát có thay đổi nào vượt mục tiêu/phạm vi đã chốt → **QA** ghi cách kiểm chứng từng nhóm; mỗi vai `Nhận` hoặc nêu điểm cần sửa, chốt rồi mới làm.

Thứ tự: **A** Định danh app → **B** Môi trường & base URL → **C** Envelope API & lỗi → **D** Xác thực → **E** Brand → **F** Ngôn ngữ → **G** Nền tảng → **H** Dọn code mẫu & dependency → **I** Khung điều hướng → **J** Quy ước riêng → **K** Cập nhật `CLAUDE.md` (chỉ khi hành vi base đổi). **L** (trước bản phát hành đầu tiên): chỉ liệt kê mục còn thiếu vào báo cáo. Xong mỗi nhóm có sửa code → `make check`, để lỗi không dồn lại.

Không xây màn hình nghiệp vụ ở bước này — chúng vào backlog, làm bằng `/feature-team`. Ngoại lệ: thay đổi bắt buộc để app chạy được (vd. đổi màn đầu sau đăng nhập từ Home mẫu sang màn thật).

## Bước 5 — Kiểm chứng (QA)

```bash
make init && make check   # so với baseline bước 0
# build mọi nền tảng còn giữ (Android bắt buộc --flavor):
flutter build apk --debug --flavor dev --dart-define-from-file=dart_defines/develop.json
flutter build ios --debug --no-codesign --dart-define-from-file=dart_defines/develop.json
```

- Cấu hình đổi hành vi base (envelope, xác thực, ngôn ngữ…) → cập nhật/viết thêm test tương ứng (`CLAUDE.md` § Test).
- Lệnh hỏng → QA báo Tech Lead theo mẫu 4 (chạy lệnh gì, hỏng ở bước nào, log); Tech Lead trả nguyên nhân + cách sửa theo mẫu 5, sửa, QA chạy lại.
- Rà diff theo `.claude/skills/feature-team/review-guide.md` § Trong quy trình team; soát thêm: còn sót tên/bundle id cũ (lệnh grep ở nhóm A), lockfile đổi theo dependency, `CLAUDE.md`/`README.md` khớp cấu hình mới.

## Bước 6 — Báo cáo (bỏ mục trống)

```
### Kết quả
<1–2 câu>
### Hồ sơ dự án
<sản phẩm, nền tảng, ngôn ngữ, backend, xác thực>
### Cấu hình đã thực hiện
| Nhóm | Thay đổi | File |
### Bỏ qua (và lý do)
### Trao đổi & quyết định
<câu hỏi giữa các vai, câu đã hỏi người dùng + câu trả lời, quyết định — mẫu 8>
### Bằng chứng
<baseline → sau cấu hình (`make check`), build từng nền tảng; nền tảng chưa kiểm chứng ghi rõ>
### Giả định / Câu hỏi mở
### Backlog đề xuất
| # | Feature | Lệnh |
| 1 | … | /feature-team <mô tả> |
### Trước bản phát hành đầu tiên
<mục nhóm L còn thiếu>
### Nợ kỹ thuật của base
<`grep -rn "shortcut:" lib` — người dùng quyết giữ hay đưa vào backlog>
```

Kết thúc bằng 1–2 dòng: đã bỏ qua / chưa kiểm tra gì và rủi ro cần biết.

## Chế độ Cập nhật

Khi người dùng đưa context mới (đổi mục tiêu, thêm module, đổi backend, thêm ngôn ngữ…):
1. So với `PROJECT.md`, liệt kê chính xác điều gì đổi.
2. **Không sửa/xoá** §1 cũ — thêm `### Bản cập nhật <ngày>` chép nguyên văn context mới.
3. Feature/quy tắc bị ảnh hưởng → hỏi người dùng trước khi đổi; backlog: không xoá dòng `done`, dòng bị bỏ đánh dấu `superseded` kèm lý do.
4. Cấu hình lại chỉ các nhóm bị ảnh hưởng (đọc riêng mục đó của checklist); kiểm chứng như bước 5.
5. Thêm một dòng vào `docs/project-log.md` kèm nguồn của thay đổi.
