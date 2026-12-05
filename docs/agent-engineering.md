# Harness · Loop · Graph engineering — áp vào skill của base

Ghi chú nghiên cứu (2026-11-28) để biết **vì sao** skill được viết như hiện tại. Không nạp vào ngữ cảnh mỗi phiên; quy tắc thật nằm ở nguồn ghi trong cột "Áp ở đâu".

Các tầng (survey Graph Engineering, arXiv 2608.21156): *Agent = Loop(LLM + Harness)*. Prompt → Context → **Harness** (mọi thứ quanh model: hướng dẫn, công cụ, bộ nhớ, máy kiểm) → **Loop** (lặp có đích, kiểm, thoát) → **Graph** (nhiều vòng/vai nối bằng cạnh rõ ràng, trạng thái chung).

## Nguyên tắc → áp ở đâu

| # | Nguyên tắc (mức bằng chứng) | Áp ở đâu |
|---|---|---|
| H1 | Harness = **hướng dẫn** (đi trước: tài liệu, skill) + **máy kiểm** (đi sau: test, lint, review). Chỉ có hướng dẫn → luật không ai kiểm; chỉ có máy kiểm → lặp lại cùng lỗi. Máy kiểm tính toán (nhanh, rẻ, chạy mọi thay đổi) trước, kiểm bằng LLM (đắt, không tất định) sau. *(Böckeler; quan điểm + kinh nghiệm)* | `review-guide.md` § Trong quy trình team, bước 0 |
| H2 | Lỗi lặp lại → sửa harness, ưu tiên **chặn bằng máy** hơn thêm chữ. *(Böckeler "steering loop"; OpenAI: đưa góp ý review thành lint/tài liệu)* | `review-guide.md` cuối § Bẫy đã gặp; `bugfix-team` § Bài học |
| H3 | Thông báo của máy kiểm viết **cho agent đọc**: nói cách sửa. *(OpenAI: lint "inject remediation instructions")* | `CLAUDE.md` § Test |
| H4 | Bản đồ, không phải sách hướng dẫn; mở dần theo nhu cầu. Một file chỉ dẫn khổng lồ "rots", lấn chỗ của việc cần làm. *(OpenAI: AGENTS.md ~100 dòng trỏ vào docs/)* | Skill đọc từng mục của `team-handoffs`, grep guide. `CLAUDE.md` ~20 KB chỉ giữ điều bắt buộc biết: cơ chế ở doc comment của code, bảng/mẫu test ở `test/README.md`, lệnh chạy/build ở `README.md`, quy tắc phụ thuộc kiểm bằng `test/architecture_test.dart` |
| H5 | Tự chấm không đáng tin: agent "tìm ra lỗi rồi tự thuyết phục là ổn". Tách người làm và người chấm. *(Anthropic 2026 — có số liệu chi phí/chất lượng; IBM)* | `team-handoffs` § Đồ thị bước (nút kiểm); `review-guide` § Review độc lập |
| H6 | Mỗi thay đổi là **hợp đồng kiểm được**: dự đoán sẽ xanh gì, có thể hỏng gì, kiểm ở vòng sau. Agent đoán regression rất kém (precision ~11% so với ~34% khi đoán thứ sẽ sửa được). *(AHE, arXiv 2604.25850 — thực nghiệm Terminal-Bench 2)* | `team-handoffs` mẫu 3, mẫu 5 (dòng Dự đoán) |
| H7 | Quy kết trước khi sửa: thiếu sót thuộc loại nào của harness (ngữ cảnh, công cụ, phản hồi, kiểm, …). *(arXiv 2605.13357 — khung khái niệm, 1 ca minh hoạ)* | `team-handoffs` mẫu 5 (Harness thiếu gì) → `bugfix-team` § Bài học |
| H8 | Mỗi thành phần harness mã hoá một giả định về điều model chưa làm được → giữ đơn giản, chỉ thêm khi cần, thử bỏ từng phần khi model mạnh hơn. *(Anthropic 2026 — ablation)* | Luật 6 (việc nhỏ), diện review độc lập |
| L1 | Vòng lặp = **đích kiểm bằng máy** + **ngân sách** + **thoát** (đạt / hết ngân sách → báo người với đã thử gì, kẹt đâu, đề xuất). Không tiến triển giữa hai vòng = dừng. *(IBM, Ralph loop, arXiv 2509.06216 "consultation request")* | `team-handoffs` luật 5 — base: **mọi vòng tối đa 2 lần**, lần 2 vẫn sai thì dừng và báo cáo kết quả (người dùng chốt 2026-11-28) |
| L2 | Trạng thái nằm trên đĩa, không nằm trong ngữ cảnh: phiên mới đọc file tiến độ + chạy mốc trước khi làm tiếp; chỉ đánh dấu xong khi có bằng chứng chạy. Lỗi hay gặp: "nhìn thấy đã làm nhiều rồi tuyên bố xong". *(Anthropic 2025: progress file, feature list; Ralph)* | `feature-team` § Chuẩn bị bước 2, 6 + `team-handoffs.md` § Hồ sơ feature theo task ID (`docs/specs/<id>-<feature>.md`) |
| L3 | Test xanh chưa đủ: ~30% bản sửa "hợp lý" vẫn gây regression khi kiểm kỹ. *(arXiv 2509.06216 trích nghiên cứu khác)* | Kiểm regression ở QA, `make check` toàn bộ, review độc lập |
| G1 | Luồng là **đồ thị lộ rõ**: nút có đích, cạnh có điều kiện; không giấu định tuyến trong lời nhắc. *(allthingsopen; survey §4)* | `team-handoffs` § Đồ thị bước |
| G2 | Nút kiểm đọc sản phẩm (spec, diff, kết quả test), không đọc lập luận của người làm. Lỗi lan truyền → kiểm ở mỗi nút, không chỉ cuối. *(survey §3.5)* | `team-handoffs` § Đồ thị bước |
| G3 | Thêm vai/cạnh không tự làm tốt hơn; bắt đầu thưa, thêm khi có bằng chứng. *(survey §4.3, Anthropic)* | Luật 6, review độc lập chỉ khi thuộc diện |
| G4 | Lưu vết quyết định (quyết định, bằng chứng, kết quả). *(Neo4j "decision traces")* | Mẫu 8 (Trao đổi & quyết định), `docs/project-log.md` |

## Chưa áp (cân nhắc sau)
- Tách tiếp `CLAUDE.md` thành file rule theo đường dẫn (H4) — đã dời cơ chế về code và test (2026-11-29); phần còn lại là điều mọi việc cần, tách nữa thì rủi ro rule không nạp khi chỉ grep.
- Dọn "entropy" định kỳ bằng agent nền (OpenAI) — base đã có sổ nợ `grep -rn "shortcut:" lib`.
- Tự động tiến hoá harness theo trace (AHE) — cần bộ đánh giá lặp lại được; base chưa có.

## Nguồn
- Böckeler, *Harness engineering for coding agent users* — https://martinfowler.com/articles/harness-engineering.html; Thoughtworks, *exploring AI coding sensors* — https://www.thoughtworks.com/insights/blog/generative-ai/harness-engineering-agent-feedback-exploring-ai-coding-sensors
- OpenAI, *Harness engineering: leveraging Codex in an agent-first world* — https://openai.com/index/harness-engineering/
- Anthropic, *Effective harnesses for long-running agents* — https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents; *Harness design for long-running application development* — https://www.anthropic.com/engineering/harness-design-long-running-apps
- Lin et al., *Agentic Harness Engineering* — https://arxiv.org/abs/2604.25850; Zhong & Zhu, *AI Harness Engineering* — https://arxiv.org/abs/2605.13357
- *Graph Engineering in the Era of LLM Agents* — https://arxiv.org/abs/2608.21156; *Graph engineering: what comes after loop engineering* — https://allthingsopen.org/articles/graph-engineering-ai-agents; Neo4j, *What is a context graph* — https://neo4j.com/blog/agentic-ai/what-is-context-graph/
- IBM, *What is loop engineering* — https://www.ibm.com/think/topics/loop-engineering; Huntley, *Ralph* — https://ghuntley.com/ralph/; *Agentic Software Engineering: Foundational Pillars and a Research Roadmap* — https://arxiv.org/abs/2509.06216
