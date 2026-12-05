# PROJECT.md — Hồ sơ dự án

> **Trạng thái: CHƯA THIẾT LẬP.** Chạy `/project-setup <context dự án>` để điền.
>
> File này là nguồn sự thật về **mục tiêu và quy tắc nghiệp vụ** của dự án (CLAUDE.md lo phần kỹ thuật của base).
> Mọi skill (`/project-setup`, `/feature-team`, `/bugfix-team`) làm việc dựa trên file này (nạp sẵn qua `@PROJECT.md` trong `CLAUDE.md`).
>
> Quy tắc ghi:
> - **Mục 1 chép NGUYÊN VĂN** từ người dùng/tài liệu gốc. Không diễn giải, không rút gọn, không sửa. Mục tiêu đổi → thêm bản mới có ngày ở cuối mục 1, giữ nguyên bản cũ.
> - Điều gì chưa được người dùng xác nhận phải nằm ở mục **Giả định** hoặc **Câu hỏi mở**, không được ghi như sự thật.
> - Mỗi lần cập nhật → thêm một dòng ngắn vào `docs/project-log.md` (§11).

## 1. Mục tiêu gốc (nguyên văn)

_(chưa có)_

## 2. Tóm tắt sản phẩm (đã xác nhận)

| Mục | Giá trị |
|---|---|
| Tên app | |
| Mục đích / giá trị chính | |
| Người dùng mục tiêu | |
| Nền tảng | |
| Ngôn ngữ hỗ trợ (mặc định) | |
| Bundle id / applicationId | |

## 3. Phạm vi

- **Trong phạm vi (MVP):**
- **Ngoài phạm vi:**

## 4. Backlog feature

| # | Feature / màn hình | Mô tả ngắn | Nguồn (mục tiêu/tài liệu) | Ưu tiên | Trạng thái | Hồ sơ |
|---|---|---|---|---|---|---|

`#` = task ID (mã ticket nếu có). Trạng thái: `todo` · `in-progress` · `done` · `blocked`. Hồ sơ: `docs/specs/<id>-<feature>.md` — spec + lịch sử mọi lần làm/sửa (`team-handoffs.md` § Hồ sơ feature theo task ID).

## 5. Backend / API

| Mục | Giá trị |
|---|---|
| Base URL dev / prod | |
| Xác thực | |
| Envelope response | |
| Định dạng lỗi | |
| Phân trang | |
| Tài liệu API | |

## 6. Quy tắc nghiệp vụ (đã xác nhận)

| ID | Quy tắc | Nguồn |
|---|---|---|

## 7. Quy ước riêng của dự án

Bổ sung hoặc ghi đè quy tắc mặc định trong CLAUDE.md cho riêng dự án này (UI pattern, validate, analytics, …). Skill áp dụng mục này; nếu mâu thuẫn với yêu cầu hiện tại thì hỏi người dùng.

- **Mức tối giản (ponytail):** `full` _(mặc định — `lite` | `full` | `ultra`, xem CLAUDE.md)_

## 8. Thuật ngữ

| Thuật ngữ | Nghĩa | EN | VI |
|---|---|---|---|

## 9. Giả định

- _(chưa có)_

## 10. Câu hỏi mở

- _(chưa có)_

## 11. Nhật ký thay đổi

Ở `docs/project-log.md` (không tự nạp vào ngữ cảnh). Mỗi lần cập nhật → thêm một dòng ngắn ở cuối file đó.
