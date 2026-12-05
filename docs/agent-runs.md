# Sổ chạy agent

Mỗi lần `/feature-team`, `/bugfix-team` chạy xong, người điều phối thêm **một dòng** cuối bảng (mỗi ô ≤ 1 câu, trỏ `file`/AC, không chép log). Chỉ đọc khi rút kinh nghiệm: `tail -n 12 docs/agent-runs.md`.

Dùng sổ để sửa agent — sửa xong ghi `(đã sửa: <file>)` vào ô Bài học:
- Cùng một agent bị nút kiểm bắt **cùng kiểu lỗi** ≥ 2 lần → thêm một dòng tự soát vào `.claude/agents/<agent>.md`.
- Agent Sonnet phải chuyển Opus ≥ 2 trong 5 lần gần nhất → đổi `model:` mặc định của nó sang Opus.
- Nút kiểm Opus 5 lần liền không bắt được gì ở việc thường → thử Sonnet cho nút đó (chạy song song so trước khi đổi).
- Giữ ≤ 30 dòng: dòng mà mọi bài học đã sửa xong thì xoá (git giữ lịch sử).

| Ngày | Skill — việc | Kết quả (AC · test) | Chuyển Opus | Nút kiểm bắt được (agent làm: lỗi) | Bài học → sửa ở đâu |
|---|---|---|---|---|---|
| 2026-12-04 | feature — Đổi mật khẩu (Sonnet ở vai làm, chạy thử) | Đạt · 168→213 | — | test-author: 3 lỗ test (không test HTTP, `ExcludeFocus`, `valid` thiếu một điều kiện); spec-analyst Sonnet: sai hệ quả (bản dev bị đăng xuất) | model theo vai (đã sửa: `model:` của agents); bẫy `isCurrent` sau dialog → bảng Bẫy (chờ: review-guide); endpoint mới cần test HTTP (đã sửa: flutter-test-author) |
| 2026-12-04 | bugfix — mất query khi qua Login (lỗi cài sẵn, chạy thử) | Đạt · 168→172 | — | implementer, reviewer Sonnet: khẳng định sai về `Uri` mà chưa chạy | khẳng định về Dart/Flutter kèm lệnh đã chạy (chờ: agents); chụp mốc sau `dart format` (chờ: team-handoffs) |
| 2026-12-05 | feature — Chi tiết bài viết theo id (chạy thử) | Đạt 19/19 · 168→206 | test-author: lỗ test `..` | test-author: `Uri.encodeComponent` không mã hoá `.`/`..`; implementer: tai thỏ khi xoay ngang | test-author có lỗ test 3/3 lần → dòng tự soát (đã sửa: flutter-test-author); `CLAUDE.md` "tải trong `onStateCreated`" sai với page `family` (chờ: CLAUDE.md) |
| 2026-12-05 | feature — Đổi tên hiển thị (thử dòng tự soát của test-author) | Đạt 9/9 · 168→195 | — | test-author: 0 lỗ test (QA phá 42 kiểu, bắt 41, 1 tương đương); test-author: `test/README.md` thiếu fake mới | dòng tự soát test-author có tác dụng (1 lần, theo dõi tiếp); QA báo lệch số test vì không biết số xanh sẵn nhờ khung — lần 2 (đã sửa: team-handoffs); spec-analyst ‖ implementer ghi song song vùng tách rời — lần 2 (đã sửa: team-handoffs); `_FakeAdapter` bị dời sang `fakes.dart` lần 2 → dời một lần ở base (đã sửa: `fakes.dart`) |
| 2026-12-05 | bugfix — mật khẩu bị trim (lỗi cài, vòng s6 ×4 trên bản sao) | Đạt · 168→177 | — (DEV Opus từ đầu: base) | reviewer: doc công khai chỉ tiếng Anh | không cần sửa agent; 6 agent, ≈213k |
| 2026-12-05 | bugfix — mất sóng khi refresh bị đăng xuất (lỗi cài, s6) | Đạt · 166→177 | — (DEV Opus từ đầu: base) | security-reviewer: lỗ CÓ SẴN ở base — 401/403 body hỏng → Dio mất status → giữ phiên chết; reviewer: refresh `unknown` không `reportError` | test-author tự khoanh đúng gốc; ≈418k, 1 vòng review→sửa; sửa base thật (đã sửa: `dio_interceptor.dart`, `auth_session.dart`) |
| 2026-12-05 | feature — Thông báo phân trang (s6) | Đạt 18/18 · 168→290 | test-author: đột biến sống (làm mới lỗi, `loadMore` cũ vẫn ghi) → Opus vá | test-author Sonnet: 1 lỗ test nhánh làm mới thất bại | Sonnet→Opus 1/5 lần gần nhất (theo dõi); `_FakeAdapter` dời lần 3 → dời ở base (đã sửa: `fakes.dart` `FakeHttpAdapter`, flutter-test-author); ≈777k, test-author 260k |
| 2026-12-05 | feature — Cài đặt ngôn ngữ/giao diện (s6) | Đạt 16/16 · 168→256 | — | reviewer: `setup-checklist` còn mô tả hành vi cũ; BA: `app_installed` sai kiểu làm app kẹt khi mở (CÓ SẴN ở base — đã sửa: `share_preference.dart`) | người điều phối giao khung cho Sonnet trong diện review độc lập (đã sửa: feature-team SKILL bước 2.3); ≈850k, test-author 324k → test-author chiếm ~40% chi phí feature (F1 308/777k, F2 324/850k) (đã sửa: flutter-test-author — mỗi hành vi một chỗ canh) |
