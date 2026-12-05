# Trao đổi giữa các vai — bàn giao, phản biện, phản hồi

Dùng chung cho `/feature-team`, `/bugfix-team`, `/project-setup`. Team ra kết quả tốt vì mỗi người **viết cho người sau hiểu** và người sau **dám hỏi lại** trước khi làm. Lỗi rẻ nhất là lỗi bị bắt ở chỗ bàn giao: AC mơ hồ bị DEV hỏi lại trước khi code, thiết kế rủi ro bị Tech Lead chặn trước khi viết, lỗi được kể rõ diễn biến nên DEV không đoán sai nguyên nhân.

## Luật trao đổi

1. **Viết cho người nhận**: mỗi lần chuyển việc là một bàn giao theo mẫu dưới; người nhận không phải hỏi lại thứ mẫu đã có chỗ ghi. Thuật ngữ giải thích ở lần đầu; phần gửi người dùng viết cho người không phải dev cũng hiểu.
2. **Người nhận phản biện trước khi nhận việc** (theo "Người nhận kiểm" của mẫu): `Nhận — không có câu hỏi`, hoặc câu hỏi/góp ý cụ thể, đánh số. Không nhận việc mơ hồ — làm trên chỗ mơ hồ là đoán.
3. **Người gửi trả lời từng điểm**: `Đã sửa: …` · `Giữ nguyên vì …` · `Hỏi người dùng`. Câu trả lời có trong code, tài liệu, `PROJECT.md` → tự trả lời kèm nguồn. **Hỏi người dùng** (gom lại, `AskUserQuestion` ≤ 4 câu, có phương án đề xuất) khi điểm đó đổi hành vi feature khác (kể cả chuỗi/nhãn dùng chung), thêm hành vi không ai yêu cầu, hoặc gây hệ quả người dùng thấy (mất dữ liệu, đổi luồng) mà chỉ có nguồn kỹ thuật (`CLAUDE.md`); còn lại → tự quyết, ghi Giả định.
4. **Bất đồng**: nghiệp vụ → BA quyết theo nguồn (yêu cầu, `PROJECT.md`); kỹ thuật → Tech Lead theo `CLAUDE.md`; nguồn không đủ → người dùng.
5. **Mọi vòng lặp có hợp đồng**: *đích đo bằng máy* (lệnh + kết quả mong đợi: test đỏ → xanh, `make check`, grep ra rỗng — không phải "trông ổn") · *ngân sách*: **mọi vòng tối đa 2 lần** (hỏi–đáp mỗi điểm, sửa QA ↔ DEV, duyệt nguyên nhân, review → sửa → soát lại, nghiệm thu → sửa) · *thoát*: đạt đích → bước kế theo đồ thị dưới; lần 2 vẫn sai → **dừng, báo cáo kết quả** cho người dùng: đích là gì, 2 lần đã thử gì và kết quả chạy của mỗi lần (lệnh + output), đang sai ở đâu, nghi nguyên nhân, đề xuất bước tiếp — không tự thử lần 3. Mỗi vòng phải khác vòng trước (thông tin hoặc giả thuyết mới); thử lại y cách cũ mà kết quả không đổi = hết ngân sách.
6. **Không diễn kịch, tương xứng với việc**: chỉ ghi trao đổi có nội dung — câu hỏi thật, rủi ro thật, quyết định; không có gì để nói → một dòng `Nhận`. **Không chép lại** thứ đã viết (spec, AC, diff, log) — trỏ tới nó (`AC2`, `file:dòng`). **Việc nhỏ** — không thuộc diện review độc lập (`review-guide.md`), không đổi hành vi feature khác hay nghiệp vụ đã xác nhận, bất kể số file → mỗi mục của mẫu một dòng, diễn biến lỗi 1–2 bước.
7. **Ghi lại** mọi câu hỏi, quyết định, góp ý bị bác bỏ vào bảng "Trao đổi & quyết định" (mẫu 8) của báo cáo — người dùng thấy team đã cân nhắc những gì.
8. **Đóng hết vòng trước khi báo cáo**: không còn câu hỏi bỏ lửng; feature thì BA đã nghiệm thu (mẫu 7), bug thì chuỗi nguyên nhân đã khớp diễn biến (mẫu 5). Đây là phần quy trình của "xong", cùng `CLAUDE.md` § Xong khi.

**Đồ thị bước** — mỗi bước của skill là một nút, chỉ đi tiếp khi đích của nó đạt; các cạnh quay lui:

| Khi | Đi tới |
|---|---|
| Yêu cầu thực chất là bug / "bug" mà code đúng spec | `/bugfix-team` / `/feature-team` |
| Câu hỏi phải hỏi người dùng (luật 3) | Người dùng → quay lại đúng nút đã hỏi |
| Test đỏ vì code / vì test sai | implementer (mẫu 4) / test-author sửa, ghi lý do |
| Chuỗi nguyên nhân không giải thích hết diễn biến | DEV điều tra tiếp, chưa được sửa |
| Hiện thực lệch thiết kế đã duyệt (framework chạy khác dự tính, phải đổi file/luồng) | Design review lại phần đổi |
| Review: Phải sửa | DEV sửa → chạy lại máy kiểm → review phần đã sửa |
| Nghiệm thu chưa đạt: code sai AC / AC hiểu sai ý người dùng | DEV / BA sửa spec → đi lại từ đó |
| Việc nhỏ (luật 6) | Người điều phối tự làm các nút; gộp design review + bàn giao thành `Nhận` |

Trạng thái chung giữa các nút là sản phẩm đã viết (spec/AC, thiết kế, test, diff, báo lỗi, chuỗi nguyên nhân) — nút sau đọc đó, không đọc lại hội thoại. Nút kiểm (QA, review, nghiệm thu) chấm bằng sản phẩm và kết quả chạy, **không** bằng lời giải thích của người làm: một ngữ cảnh đóng nhiều vai là tự chấm bài mình — hay tìm ra lỗi rồi tự thuyết phục là ổn; vì vậy mỗi vai là một agent riêng (§ Điều phối bằng agent). Quay lui thì về nút gần nhất còn đúng, không làm lại từ đầu.

Không đọc cả file: tới bước dùng mẫu `n` thì đọc riêng mẫu đó — `sed -n '/^### n\./,/^### /p' .claude/skills/feature-team/team-handoffs.md` (giữ heading mẫu dạng `### <n>. …`).

## Điều phối bằng agent

Skill là **người điều phối**: giữ đồ thị, hỏi người dùng (`AskUserQuestion` — agent không hỏi được), chuyển sản phẩm giữa các nút, tự làm Chuẩn bị, hồ sơ, báo cáo. Mỗi nút giao cho **một** agent ở `.claude/agents/` (mỗi file một vai: việc, vùng được ghi, trả về gì):

| Nút | Agent | Ghi | Model |
|---|---|---|---|
| Spec, trả lời câu hỏi spec, nghiệm thu | `flutter-spec-analyst` | `docs/specs/` | Opus |
| Kế hoạch test, test đỏ trước, test tái hiện, regression | `flutter-test-author` | `test/` | Sonnet → Opus khi không đạt |
| Thiết kế | `flutter-implementer` | — (chỉ trả lời) | Opus (`model: "opus"` khi gọi) |
| Hiện thực, khung, sửa bug | `flutter-implementer` | ngoài `test/` | Sonnet → Opus khi không đạt; diện review độc lập → Opus từ đầu |
| Chuỗi nguyên nhân (bug) | `flutter-root-cause-analyst` | — | Opus |
| Kiểm chứng sau mỗi bàn giao | `flutter-qa-verifier` | — | Opus |
| Design review, duyệt nguyên nhân, review diff | `flutter-reviewer` (+ `flutter-security-reviewer` — review-guide § Review độc lập) | — | Opus |

- **Giao việc**: Agent với `subagent_type` = tên. Agent chỉ biết prompt và file nó tự đọc → đưa đường dẫn sản phẩm (spec, file test, danh sách file đổi), nguyên văn phần trả về của nút trước nó cần (báo lỗi, chuỗi nguyên nhân, thiết kế), mốc số test, và cho QA kiểm chứng số test đỏ / xanh sẵn nhờ khung mà test-author báo (thiếu → QA báo lệch số giả); lời người dùng nguyên văn cho spec-analyst. Nút kiểm **không** nhận kết luận hay nghi ngờ của người điều phối.
- **Quay lui** về agent đã làm nút đó → `SendMessage` tới chính agent ấy (giữ ngữ cảnh, rẻ hơn agent mới) — trừ nút Sonnet không đạt (dưới). Hai agent có ghi file chỉ chạy song song khi vùng ghi tách rời (vd. spec-analyst `docs/specs/` ‖ implementer `lib/`) — kiểm vùng ghi vẫn phân định theo đường dẫn; không bao giờ hai agent cùng ghi `lib/` hoặc cùng `test/`. Song song tự do: nút chỉ trả lời (kế hoạch test ‖ thiết kế), reviewer ‖ security-reviewer.
- **Vùng ghi — máy kiểm, không tin lời agent**: quanh mỗi nút, `git ls-files -mo --exclude-standard | xargs shasum 2>/dev/null | sort > <scratchpad>/truoc` (sau nút: `…/sau`), `comm -3 truoc sau | awk '{print $NF}' | sort -u` = file nút đã đổi. Ngoài cột "Ghi" (vd. implementer đổi `test/`) → trả về agent đó, tính vào ngân sách luật 5; agent chỉ đọc mà đổi file → báo người dùng.
- **Model**: mặc định là `model:` trong file agent (ID đầy đủ `claude-opus-5-5` / `claude-sonnet-5-5`: alias `opus`/`sonnet` ở Claude Code cũ ra model đời trước — đã đo; có model mới → sửa 7 dòng `model:`), chọn theo 3 vòng chạy thử (`docs/project-log.md`, 2026-12-04): người chấm và người phân tích dùng Opus; người viết test và người code theo bản đã duyệt dùng Sonnet (chất lượng ngang Opus, có QA Opus phá code kiểm lại). Đổi model cho một lượt → tham số `model` của Agent; `SendMessage` giữ model cũ, nên đổi model = agent mới, đưa sản phẩm đã viết.
- **Sonnet không đạt → tự chuyển Opus** (không hỏi người dùng): lần 1 của nút Sonnet chạy Sonnet; lần 2 (luật 5) là agent **mới** với `model: "opus"`, đưa sản phẩm lần 1 và bằng chứng sai. "Không đạt" chỉ tính bằng máy hoặc nút kiểm, không bằng cảm giác:
  - test-author: test không đỏ đúng lý do hoặc lỗi biên dịch; nút kiểm chỉ ra test không đỏ được khi code sai (đột biến sống); đổi file ngoài `test/`.
  - implementer: `make check` đỏ sau bàn giao; Dự đoán lệch kết quả chạy; QA báo lỗi code (mẫu 4); review có Phải sửa; khẳng định về hành vi Dart/Flutter bị chạy thử chứng minh sai.
  Lần 2 (Opus) vẫn sai → dừng, báo cáo (luật 5). Báo cáo ghi nút nào đã chuyển Opus và vì sao — nút nào chuyển thường xuyên thì đổi mặc định của nó sang Opus.
- **Diff cho nút kiểm**: lúc baseline ghi mốc `B=$(git stash create); B=${B:-HEAD}` (chỉ tạo object, không đổi index/working tree) — working tree có sẵn thay đổi chưa commit thì `git diff` trần lẫn cả chúng. Đưa reviewer `git diff $B -- <file…>` (file từ kiểm vùng ghi); file mới chưa track đọc trực tiếp.
- **`CLAUDE.md`, `PROJECT.md` do người điều phối sửa**: agent con từ chối sửa chúng theo lời một agent khác → agent trả dòng đề xuất, người điều phối áp dụng.
- Agent trả **câu hỏi cho người dùng** → gom, `AskUserQuestion`, chuyển câu trả lời về đúng nút. Agent báo hết 2 lần (luật 5) → người điều phối báo cáo, không giao lần 3.
- **Sổ chạy**: xong mỗi lần chạy, thêm một dòng vào `docs/agent-runs.md` (chuyển Opus, nút kiểm bắt được gì của agent nào, bài học); luật dùng sổ để sửa agent ở đầu file đó.
- **Việc nhỏ** (luật 6) → người điều phối tự làm các nút, dùng file agent làm checklist (spec, thiết kế viết ngay trong câu trả lời); vẫn test đỏ trước và máy kiểm. Người điều phối không phải tác giả sản phẩm nút trước, nên tự soát được thiết kế và đặt chuỗi nguyên nhân cạnh diễn biến; diện rủi ro thì gọi reviewer.

## Hồ sơ feature theo task ID

Mỗi feature một file `docs/specs/<id>-<feature>.md` = spec (AC — hành vi đúng) + `## Lịch sử` (mọi lần đã làm). Lần sau làm tiếp hay sửa bug feature đó đọc hồ sơ trước, không phải dựng lại từ code và hội thoại cũ.
- **ID**: mã task người dùng đưa (ticket `APP-12`, `1`…); không có → cột `#` của backlog `PROJECT.md` §4; feature mới chưa có dòng → số kế tiếp, chốt ở Chuẩn bị (dòng backlog thêm ở bước Cập nhật hồ sơ). `<feature>` kebab-case tiếng Anh (`1-notifications`); tra theo ID: `ls docs/specs/<id>-*.md` (tên file bắt đầu bằng ID — không grep số trần). Backlog cột **Hồ sơ** trỏ tới file.
- **Đọc khi bắt đầu** (Chuẩn bị của cả hai skill): theo ID, hoặc `grep -ril '<tên màn / route / chuỗi hiển thị>' docs/specs`. Đọc AC + `sed -n '/^## Lịch sử/,$p' <file>`; đưa đường dẫn hồ sơ cho mọi agent của lần chạy. AC là nguồn của "mong đợi" khi báo lỗi; Lịch sử cho biết quyết định, giả định, nợ còn mở và chỗ đã sửa trước đó (bug quay lại chỗ cũ → nói rõ trong chuỗi nguyên nhân).
- **Ghi khi xong** (người điều phối, bước Cập nhật hồ sơ): thêm **một dòng** cuối `## Lịch sử` (chưa có → tạo heading + dòng tiêu đề bảng ở cuối file), mỗi ô ≤ 2 câu, trỏ `file`/AC, không chép log:
  `| Ngày | Task | Loại (feature · đổi hành vi · bug) | Đã làm · quyết định | File chính · test | Còn mở |` — bug ghi triệu chứng → gốc (`file:dòng`) → cách sửa; "Còn mở": giả định chờ xác nhận, `shortcut:`, việc hẹn sau.
- Đổi hành vi → spec-analyst sửa AC tại chỗ, Lịch sử ghi AC nào đổi và vì sao. Bug lộ edge case chưa có AC → thêm AC nguồn `Bug <id>`. Bug ở feature chưa có hồ sơ → tạo file chỉ có tiêu đề + Lịch sử (AC bổ sung khi feature được làm tiếp). Lỗi hạ tầng không thuộc feature nào (`core/`, `data/services/`) → chỉ `docs/project-log.md`.

## Mẫu bàn giao

### 1. Spec — BA → DEV, QA

Nội dung: bước BA của `/feature-team`. Người nhận kiểm:
- **DEV**: dữ liệu/API của từng AC có thật hay đang là giả định? Có sẵn gì dùng lại? AC nào tốn công bất thường, chạm vùng rủi ro (auth, lưu trữ, `core/`), hoặc buộc phá quy tắc trong `CLAUDE.md`?
- **QA**: từng AC đo được không (không phải "hiển thị hợp lý")? Đủ loading / empty / error? Thiếu edge case nào? Cần dữ liệu test gì?

### 2. Thiết kế — DEV → Tech Lead, QA

```
Bản đồ phạm vi: <file mới/sửa, caller, export, test cũ bị ảnh hưởng>
State / ViewModel: <field; public method ↔ AC>
Luồng dữ liệu: <vào từ đâu → lưu ở đâu → ra đâu>
Dùng lại: <entity / widget / repository có sẵn> · Viết mới: <phần nào, bậc thang dừng ở bậc nào>
Rủi ro DEV thấy: <race, vòng đời, lỗi mạng, hành vi framework chưa chắc…>
```

Người nhận kiểm:
- **Tech Lead**: bậc thang đi đúng chưa (base/SDK làm được mà lại viết mới?), quy tắc phụ thuộc, bảng **Bẫy đã gặp** (`review-guide.md`), có abstraction "để sau" không.
- **QA**: mỗi AC test ở mức nào (ViewModel / page / repository), cần fake gì; chỗ khó test → đề nghị DEV đổi thiết kế để test được (vd. tách logic khỏi widget).

### 3. Bàn giao để test — DEV → QA

```
Đã làm theo AC: <AC → file/method>
Cách kiểm nhanh: <lệnh test / thao tác trên app>
Chỗ DEV lo nhất: <điểm dễ sai và vì sao>
Dự đoán: <test nào chuyển xanh> · <vùng/test nào có thể bị hỏng theo>
Đụng ngoài phạm vi: <base, code dùng chung, tài liệu>
Chưa làm / giới hạn: <…>
```

QA kiểm: đủ AC chưa; test "chỗ DEV lo nhất" trước; đối chiếu **Dự đoán** với kết quả chạy — xanh chỗ không ngờ hay hỏng chỗ không nêu nghĩa là DEV chưa hiểu hết thay đổi. Người làm đoán thứ sẽ xanh tốt hơn nhiều so với thứ sẽ hỏng, nên phần "có thể hỏng" là chỗ soát kỹ nhất.

### 4. Báo lỗi — QA → DEV

Cho lỗi người dùng báo và lỗi QA tìm ra khi test. **Diễn biến** là phần quan trọng nhất: DEV đọc nó để biết lỗi hình thành qua những bước nào, thay vì đoán từ triệu chứng cuối.

```
Lỗi: <1 câu, người không phải dev cũng hiểu>
Môi trường: <nền tảng, OS, ENV, tài khoản, ngôn ngữ, dark mode>
Diễn biến hình thành lỗi:
  Điều kiện ban đầu: <trạng thái app / dữ liệu / phiên đăng nhập>
  1. <hành động hoặc sự kiện> → <app phản ứng thế nào (thấy được)>
  2. …
  → Thực tế: <thấy gì — kèm log / ảnh / test đỏ>
  → Mong đợi: <đúng ra phải thế nào> (nguồn: yêu cầu / BR-x / AC-y)
Ảnh hưởng tới người dùng: <mất dữ liệu, thời gian, bị đăng xuất, không làm tiếp được…>
Mức độ: <Blocker · Critical · Major · Minor> — <ai bị, bao thường xuyên>
Bằng chứng tái hiện: <test đỏ: file + tên test> hoặc <các bước thủ công đã thử>
```

DEV kiểm: tái hiện được đúng theo diễn biến không; thiếu gì để định vị (log, response thật, thứ tự sự kiện, thiết bị) → hỏi lại QA.

### 5. Phân tích nguyên nhân — DEV → QA, Tech Lead

```
Chuỗi hình thành lỗi (theo code):
  1. <sự kiện> — <file:dòng> — <giá trị / trạng thái lúc đó>
  2. <vì bước 1, code làm gì> — <file:dòng>
  …
  n. → <triệu chứng ở dòng "Thực tế" của báo lỗi>
Gốc: <bước nào sai thật sự và vì sao — không phải chỗ ném lỗi>
Vì sao chưa bị bắt: <test / review / tài liệu nào lẽ ra phải bắt>
Chỗ khác cùng lỗi gốc: <kết quả grep>
Cách sửa đề xuất: <phương án nhỏ nhất ở đúng chỗ gốc; phương án đã loại và lý do>
Dự đoán: <test tái hiện chuyển xanh> · <có thể làm hỏng: vùng/caller nào → test nào kiểm>
Harness thiếu gì: <thiếu hướng dẫn (tài liệu sai/thiếu) · thiếu máy kiểm (không test/lint nào bắt) · máy kiểm yếu (test có mà không đỏ được) · đoán hành vi framework>  ← quyết định việc ở Bài học
Giải thích dễ hiểu: <1–2 câu cho người dùng>
```

Người nhận kiểm:
- **QA**: chuỗi có giải thích **mọi** bước trong "Diễn biến" không — một bước không khớp là nguyên nhân còn sai. Test có đỏ đúng ở bước "Gốc" không.
- **Tech Lead**: gốc hay triệu chứng? Cách sửa có thêm trạng thái hay race mới (bảng Bẫy)? Lỗi ở base thì có cần sửa ở base?

### 6. Góp ý review — Tech Lead ↔ DEV

Tech Lead ghi theo `review-guide.md` § Cách ghi. DEV phản hồi **từng** mục: `Đã sửa — <file:dòng>, test <tên>` hoặc `Không đồng ý — <lý do, bằng chứng>` → Tech Lead đọc lại; vẫn giữ ý → Tech Lead quyết (kỹ thuật). Còn mục **Phải sửa** chưa đóng thì chưa ship.

### 7. Nghiệm thu — BA

BA đọc lại **lời người dùng** (không chỉ AC) cùng kết quả: từng AC đạt / chưa — bằng chứng (test, thao tác, ảnh); kết quả làm đúng điều người dùng muốn hay chỉ đúng chữ của AC; có hành vi ngoài phạm vi lọt vào không. Chưa đạt → trả DEV kèm AC chưa đạt và lý do.

### 8. Trao đổi & quyết định — cho báo cáo

| Vòng | Ai → ai | Nội dung | Kết quả |
|---|---|---|---|
| Spec | DEV → BA | AC3: API có phân trang không? | Hỏi người dùng → 20 item/trang |
| Nguyên nhân | QA → DEV | Chuỗi chưa giải thích bước 3 (bấm 2 lần) | DEV sửa chuỗi: request thứ hai ghi đè state |
| Review | TL → DEV | Dùng `ref` sau `await` khi màn đã đóng | Đã sửa, test `…` |

Chỉ ghi dòng có câu hỏi, quyết định hoặc góp ý; bỏ các dòng `Nhận`.
