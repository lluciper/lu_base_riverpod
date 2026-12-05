---
name: feature-team
description: Làm feature/màn hình mới hoặc đổi hành vi theo team BA → DEV → QA → Tech Lead. Dùng khi có yêu cầu, user story, ticket, API spec, Figma — kể cả "thêm màn X", "làm chức năng Y" — hoặc /feature-team. Lỗi dùng /bugfix-team, dự án mới dùng /project-setup.
argument-hint: <yêu cầu feature / ticket / API spec / Figma / đường dẫn file>
---

# Feature Team — BA → DEV → QA → Review → Nghiệm thu

Skill này **điều phối** team 4 vai — mỗi vai là một agent ở `.claude/agents/`: **BA** `flutter-spec-analyst`, **QA** `flutter-test-author` + `flutter-qa-verifier`, **DEV** `flutter-implementer`, **Tech Lead** `flutter-reviewer` (+ `flutter-security-reviewer`). Cách giao việc, kiểm vùng ghi, quay lui, việc nhỏ: `team-handoffs.md` § Điều phối bằng agent. Lúc bắt đầu chỉ đọc § Luật trao đổi tới hết § Điều phối (`sed -n '/^## Luật trao đổi/,/^## Mẫu/p' .claude/skills/feature-team/team-handoffs.md`); mẫu `n` đọc riêng khi cần (lệnh ở cuối § Luật trao đổi).

Tiến độ: `## 🧭 Chuẩn bị`, `## 🧑‍💼 BA`, `## 👨‍💻 DEV`, `## 🧪 QA`, `## ✅ Review`, `## 🤝 Nghiệm thu`; mỗi lượt giao việc một khối ngắn (`**→ implementer**: …` / `**implementer trả**: …`), không chép lại sản phẩm — trỏ tới file.

Input: `$ARGUMENTS` (trống → context vừa đưa; file/ảnh → đọc; link public → WebFetch).

Luật chung, mức tối giản, "xong khi nào": `CLAUDE.md` (§ Luật làm việc, § Nguyên tắc tối giản, § Xong khi). Riêng skill này: **mọi hành vi trong code truy vết được** về yêu cầu, quy tắc đã xác nhận trong `PROJECT.md`, hoặc giả định đã nêu rõ.

## 0. 🧭 Chuẩn bị (người điều phối)

1. Dùng `CLAUDE.md` và `PROJECT.md` đã nạp sẵn (§2–§8). `PROJECT.md` chưa thiết lập → vẫn làm, khuyên chạy `/project-setup`; quy tắc nghiệp vụ tự suy ra ghi là Giả định.
2. **Hồ sơ feature** (`team-handoffs.md` § Hồ sơ feature theo task ID): tìm theo task ID / tên màn; có → đọc AC + Lịch sử trước khi làm. Đọc lướt code liên quan đủ để căn chỉnh và chia lát: feature tương tự trong `lib/view/features/` (mẫu: `login`), repository/endpoint, entity, widget dùng lại được.
3. **Baseline** (`CLAUDE.md` § Xong khi). Đỏ sẵn → báo người dùng, không sửa lẫn vào việc này.
4. **Căn chỉnh**: trong phạm vi §3 / backlog §4? mâu thuẫn §6/§7? feature mới, mở rộng, hay **đổi hành vi** (test cũ phải sửa có chủ đích)? thực chất là bug → chuyển `/bugfix-team`. Ngoài phạm vi / mâu thuẫn → `AskUserQuestion` trước khi làm.
5. **Việc nhỏ** (luật 6) → tự làm các nút dưới, file agent làm checklist. Còn lại → giao agent.
6. Lớn hơn ~1 màn hoặc nhiều luồng → chia **lát dọc** (model → VM → UI → test, tự chạy được); đi hết đồ thị bước 1–5 cho từng lát. `docs/specs/<id>-<feature>.md` là trạng thái chung — AC, mỗi lát `todo / đang / xong` kèm bằng chứng, câu hỏi mở; phiên mới hoặc sau khi ngữ cảnh bị rút gọn đọc file này trước rồi làm tiếp.

## 1. 🧑‍💼 BA — Spec

1. `flutter-spec-analyst` viết `docs/specs/<id>-<feature>.md` — đã có hồ sơ thì sửa AC tại chỗ (đưa lời yêu cầu nguyên văn, đường dẫn file đính kèm, mức §7, task ID).
2. **Phản biện spec** (mẫu 1), song song: `flutter-test-author` → kế hoạch test + câu hỏi về AC; `flutter-implementer` với `model: "opus"` → thiết kế (mẫu 2) + câu hỏi về dữ liệu/API. Cả hai chưa ghi file.
3. Câu hỏi → `SendMessage` spec-analyst trả lời từng điểm; câu cho người dùng → gom, `AskUserQuestion`. Spec chốt khi không còn câu hỏi về hành vi — API chưa có hay AC không đo được rẻ nhất khi sửa trên spec.

## 2. 👨‍💻 DEV — Thiết kế & hiện thực

1. **Design review**: người điều phối soát thiết kế của implementer theo bậc thang (`CLAUDE.md` § Nguyên tắc tối giản), § Cấu trúc thư mục, review-guide § Bẫy đã gặp, và AC nào chưa có chỗ trong state/VM; diện review độc lập → `flutter-reviewer` soát thiết kế. Góp ý → implementer sửa thiết kế **trước khi code**. Spec đổi sau phản biện → implementer cập nhật thiết kế.
2. **Test trước cho logic** (VM, repository có xử lý, parser, tiền, bảo mật): `flutter-test-author` viết test theo kế hoạch, đỏ đúng lý do (chưa có class → implementer tạo khung ném `UnimplementedError` trước) — test viết sau code dễ chỉ mô tả lại code. Kiểm vùng ghi.
3. **Hiện thực**: `flutter-implementer` agent mới, model mặc định (Sonnet), đưa spec + thiết kế đã duyệt + file test — cũng là agent tạo khung ở bước 2. Diện review độc lập → **cả khung lẫn hiện thực** do agent thiết kế (Opus) làm tiếp qua `SendMessage`. Code cho xanh, bàn giao mẫu 3 có **Dự đoán**. Kiểm vùng ghi. Lệch thiết kế đã duyệt → design review lại phần đổi.

## 3. 🧪 QA — Kiểm chứng

`flutter-qa-verifier` (đưa spec, bàn giao mẫu 3, mốc số test). Kết quả:
- Đạt → Review.
- Đỏ vì **code** → báo lỗi mẫu 4 → implementer trả **chuỗi nguyên nhân** (mẫu 5) + sửa; người điều phối đặt chuỗi cạnh diễn biến; qa-verifier kiểm lại.
- Đỏ vì **test** sai / AC thiếu test / edge case lộ ra khi code → `flutter-test-author` sửa hoặc thêm (ghi lý do + nguồn), chạy thấy đỏ được.
- Ngân sách, điều kiện thoát: luật 5.

## 4. ✅ Review — Tech Lead

Theo review-guide § Trong quy trình team (máy kiểm đã qua ở bước 3). Đưa reviewer thêm phần soát riêng: mỗi AC có test xanh và nguồn, không có hành vi ngoài spec · i18n đủ ngôn ngữ, icon button có `tooltip`/semantics · đạt § Xong khi. Phải sửa → implementer → qa-verifier → `SendMessage` reviewer soát phần đã sửa.

## 5. 🤝 Nghiệm thu — BA

`SendMessage` spec-analyst theo mẫu 7, đưa lời người dùng gốc và bằng chứng (báo cáo QA, danh sách file đổi). Chưa đạt → code sai AC: implementer; AC hiểu sai ý: spec-analyst sửa spec → đi lại từ đó. (Test xanh chỉ chứng minh code đúng với AC như team hiểu; BA kiểm team có hiểu đúng điều người dùng muốn.)

## 6. Cập nhật hồ sơ

Hồ sơ feature: thêm một dòng `## Lịch sử` (`team-handoffs.md` § Hồ sơ feature theo task ID). `PROJECT.md`: §4 trạng thái backlog + cột Hồ sơ (feature mới người dùng xác nhận → thêm dòng kèm nguồn), §6 quy tắc vừa xác nhận, §8 thuật ngữ, §9 giả định, §10 câu hỏi mở. Thêm một dòng ngắn cuối `docs/project-log.md` và một dòng vào `docs/agent-runs.md` (không cần đọc cả file).

## 7. Báo cáo (bỏ mục trống)

```
### Kết quả
<1–2 câu>
### AC → Test → Nghiệm thu
| AC | Nguồn | Test | Kết quả | BA |
### Trao đổi & quyết định
<chỉ câu hỏi, quyết định, góp ý bị bác bỏ, lỗi QA tìm ra — mẫu 8>
### File thay đổi (kể cả `docs/specs/`) · PROJECT.md đã cập nhật
### Review
<Ship / đã sửa gì; reviewer (+ security): N phát hiện — sửa / bác bỏ (lý do)>
### Bằng chứng
<lệnh + kết quả: `make check` (test trước → sau), build nếu có; thứ chưa chạy ghi là chưa chạy>
### Nợ kỹ thuật · Giả định / Câu hỏi mở
```

Kết thúc bằng 1–2 dòng: đã bỏ qua / chưa kiểm tra gì và rủi ro cần biết.
