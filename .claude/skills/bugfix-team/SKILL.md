---
name: bugfix-team
description: Sửa bug theo team QA → DEV → Tech Lead (test đỏ, nguyên nhân gốc, sửa tối thiểu). Dùng khi báo lỗi, crash, log/stack trace, màn hình/hành vi sai, test đỏ — kể cả "màn X bị lỗi", "bấm Y không chạy" — hoặc /bugfix-team. Feature mới dùng /feature-team.
argument-hint: <mô tả lỗi / các bước tái hiện / log, stack trace / ảnh chụp>
---

# Bugfix Team — Tiếp nhận → Tái hiện → Nguyên nhân gốc → Sửa → Kiểm chứng

Skill này **điều phối** — mỗi vai là một agent ở `.claude/agents/`: **QA** `flutter-test-author` (tái hiện, regression) + `flutter-qa-verifier` (kiểm chứng), **DEV** `flutter-root-cause-analyst` (điều tra) + `flutter-implementer` (sửa), **Tech Lead** `flutter-reviewer` (+ `flutter-security-reviewer`). Người điều phối tự tiếp nhận (cần hỏi người dùng) và đặt chuỗi nguyên nhân cạnh diễn biến. Cách giao việc, kiểm vùng ghi, quay lui, việc nhỏ: `team-handoffs.md` § Điều phối bằng agent. Lúc bắt đầu chỉ đọc § Luật trao đổi tới hết § Điều phối (`sed -n '/^## Luật trao đổi/,/^## Mẫu/p' .claude/skills/feature-team/team-handoffs.md`); mẫu `n` đọc riêng khi cần. Cốt lõi là hai bản viết phải **khớp nhau từng bước**: **báo lỗi kèm diễn biến hình thành lỗi** (mẫu 4) và **chuỗi nguyên nhân trong code** (mẫu 5) — chỗ không khớp là chỗ hiểu sai lỗi.

Tiến độ: `## 🐞 Tiếp nhận`, `## 🔁 Tái hiện`, `## 🔍 Nguyên nhân`, `## 🛠 Sửa`, `## 🧪 Kiểm chứng`, `## ✅ Review`, `## 📚 Bài học`; mỗi lượt giao việc một khối ngắn (`**→ root-cause-analyst**: …` / `**trả**: …`), không chép lại sản phẩm — trỏ tới file.

Input: `$ARGUMENTS` (trống → context vừa đưa; log/ảnh/file → đọc).

Luật chung (test đỏ trước khi sửa, không nới test…), mức tối giản, "xong khi nào": `CLAUDE.md` (§ Luật làm việc, § Nguyên tắc tối giản, § Xong khi). Riêng skill này:
1. Không tái hiện được bằng test (native, thiết bị, thời gian thực) → ghi cách tái hiện thủ công thay cho test đỏ.
2. **Sửa nguyên nhân gốc, một lần, ở chỗ dùng chung** — không vá triệu chứng từng nơi; sửa/xoá code sai tốt hơn bọc thêm lớp kiểm tra.
3. Không refactor, không "tiện tay" sửa thứ ngoài bug; vấn đề khác phát hiện được → ghi vào báo cáo.

## 0. Chuẩn bị

Dùng `CLAUDE.md`, `PROJECT.md` đã nạp sẵn; đọc mọi bằng chứng người dùng đưa và **hồ sơ feature** bị lỗi (`team-handoffs.md` § Hồ sơ feature theo task ID — AC là nguồn của mong đợi, Lịch sử cho biết lần sửa trước). Hành vi hiện tại đúng với `PROJECT.md`/AC (thực chất là yêu cầu mới / đổi nghiệp vụ) → nói rõ, chuyển `/feature-team`. **Baseline** (`CLAUDE.md` § Xong khi) để tách test đỏ do lỗi này với test đỏ sẵn; chưa chạy được test thì không tuyên bố đã tái hiện hay đã sửa. **Việc nhỏ** (luật 6) → tự làm các nút dưới, file agent làm checklist.

## 1. 🐞 Tiếp nhận (người điều phối)

**Báo lỗi theo mẫu 4**. Diễn biến ở mức người dùng **thấy được** (bấm gì, mạng thế nào, màn nào mở) — chuỗi trong code là việc của bước 3; mong đợi phải có nguồn (báo lỗi / BR-x / AC). Người dùng chỉ kể triệu chứng → dựng lại từ log/ảnh/stack trace, đánh dấu bước nào là suy luận. Mong đợi không có nguồn, hoặc điểm phải hỏi (luật 3 — kể cả hệ quả người dùng thấy mà chỉ có nguồn kỹ thuật), hoặc thiếu bước tái hiện mà không dựng lại được (log debug, dữ liệu, thiết bị, thời điểm) → `AskUserQuestion` trước khi đi tiếp.

## 2. 🔁 Tái hiện

`flutter-test-author` (đưa báo lỗi mẫu 4) khoanh vùng và viết **test tái hiện** đỏ đúng lý do. Kiểm vùng ghi. Không tái hiện được sau 2 lần → báo người dùng đã thử gì, cần thêm gì (log `LoggerHelper` ở debug, response thật…).

## 3. 🔍 Nguyên nhân gốc

1. `flutter-root-cause-analyst` (đưa báo lỗi + test đỏ) → mẫu 5.
2. **Duyệt nguyên nhân trước khi sửa** — sửa nhầm nguyên nhân là sửa hai lần: người điều phối đặt chuỗi cạnh diễn biến (một bước không giải thích được → `SendMessage` điều tra tiếp); lỗi ở base (`core/`, `utils/`, `data/services/`, `view/entities/`) hoặc thuộc diện review độc lập → `flutter-reviewer` duyệt chuỗi và cách sửa đề xuất. Chỉ sửa khi cả hai `Nhận`.
3. "Chỗ khác cùng lỗi gốc" / biến thể lân cận (vd. cả `null` lẫn chuỗi rỗng; cả hai ngôn ngữ) → `SendMessage` test-author thêm regression test, đỏ trước khi sửa.

## 4. 🛠 Sửa

`flutter-implementer` (đưa mẫu 5 đã duyệt + test đỏ; model mặc định Sonnet, lỗi ở base hoặc thuộc diện review độc lập → `model: "opus"`) sửa đúng bước gốc, bàn giao mẫu 3 có **Dự đoán**. Kiểm vùng ghi. Không sửa triệt để được trong phạm vi bug → chặn lỗi + `// shortcut:`, nêu trong báo cáo.

## 5. 🧪 Kiểm chứng

`flutter-qa-verifier` (đưa báo lỗi, bàn giao, mốc số test): test tái hiện + regression xanh, đi lại diễn biến, feature dùng chung code đã sửa còn xanh. Còn sai → báo lỗi mới (mẫu 4, ghi khác lần trước ở bước nào) → implementer. Test cũ đỏ: sửa test (test-author) chỉ khi nó sai so với hành vi mong đợi (ghi lý do + nguồn); không thì bản sửa đang làm hỏng hành vi khác → quay lại bước 3.

## 6. ✅ Review (Tech Lead)

Theo review-guide § Trong quy trình team. Đưa reviewer thêm phần soát riêng: sửa gốc, không có thay đổi ngoài bug · chỗ khác cùng lỗi gốc (mẫu 5) đã xử lý · test tái hiện đỏ → xanh, regression đủ · đạt § Xong khi. Phải sửa → implementer → qa-verifier → `SendMessage` reviewer soát phần đã sửa.

## 7. 📚 Bài học

Người điều phối viết, mỗi vai một câu về **khâu của mình** + một hành động cụ thể (hoặc "không cần"): **QA** — vì sao test hiện có không bắt được? **DEV** — giả định sai / hành vi framework bị đoán nào cho phép lỗi xảy ra? **Tech Lead** — vì sao review/tài liệu không chặn được? Hành động theo dòng "Harness thiếu gì" của mẫu 5, ưu tiên theo thứ tự:
- Thiếu máy kiểm / máy kiểm yếu → **chặn bằng máy** để lỗi cùng loại không quay lại được: test hồi quy đã có; thêm nếu cần test cấu hình, lint, `assert` (review-guide § Bẫy đã gặp, đoạn cuối). Thiếu hướng dẫn → sửa tài liệu ở nguồn (`CLAUDE.md` / guide).
- Triệu chứng chưa có trong `diagnosis-guide.md` → thêm một dòng (triệu chứng → nguyên nhân → chỗ xem).
- Review lẽ ra bắt được → cập nhật bảng **Bẫy đã gặp** của review-guide (thêm dòng, hoặc sửa dòng cùng vùng nếu đã có).
- Dự án đã tách từ base (`PROJECT.md` ĐÃ THIẾT LẬP) và lỗi ở phần base (`$BASE` ở `README.md` § Bước 1) → báo người dùng: mọi dự án dựng từ base có cùng lỗi, nên đưa bản sửa kèm test về repo base gốc (`git format-patch` → `git apply`, cùng chỗ).

## 8. Cập nhật hồ sơ

Quy tắc nghiệp vụ lộ ra: người dùng đã xác nhận → `PROJECT.md` §6 (kèm nguồn); đã làm theo nhưng chưa xác nhận → §9 Giả định; còn chưa rõ → §10. Hồ sơ feature: một dòng `## Lịch sử` (bug ID, gốc, cách sửa; edge case mới → AC nguồn `Bug <id>`). Thêm một dòng ngắn cuối `docs/project-log.md` (bug + hành vi đã đổi) và một dòng vào `docs/agent-runs.md` (không cần đọc cả file).

## 9. Báo cáo (bỏ mục trống)

```
### Lỗi
<1 câu> — mức độ, ai bị ảnh hưởng
### Diễn biến hình thành lỗi (người dùng thấy)
<phần diễn biến của mẫu 4: điều kiện ban đầu, các bước, thực tế, mong đợi (nguồn)>
### Chuỗi nguyên nhân (trong code)
<các bước `file:dòng` của mẫu 5 → Gốc · Vì sao chưa bị bắt · Giải thích dễ hiểu 1–2 câu>
### Cách sửa
<đổi gì, ở đâu; phương án đã loại và lý do>
### Test
| Test | Trước sửa | Sau sửa |
### Bằng chứng
<lệnh + kết quả: `make check` (test trước → sau); reviewer (+ security): N phát hiện — sửa / bác bỏ (lý do)>
### Trao đổi & quyết định
<chỉ câu hỏi, quyết định, góp ý bị bác bỏ — mẫu 8>
### Ảnh hưởng & khả năng tái phát · Bài học
<mỗi vai một câu + hành động: dòng đã thêm vào diagnosis-guide / review-guide; có cần đưa về base gốc>
### File thay đổi · Nợ kỹ thuật
```

Kết thúc bằng 1–2 dòng: đã bỏ qua / chưa kiểm tra gì (vd. chưa thử thiết bị thật / nền tảng X) và rủi ro cần biết.
