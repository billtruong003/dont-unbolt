# Bàn giao DON'T UNBOLT / ĐỪNG MỞ CỬA CHO CHÚNG

Nhánh `main`, mốc `efb0bcb`. Đã tích hợp **3/30 task** (`T-P13-01` đến `T-P13-03`). Điểm tiếp tục là **`T-P13-04`**. Bộ kiểm thử hồi quy cũ và phạm vi tệp của các task cần Bill xử lý để tiếp tục theo đúng yêu cầu 0 hồi quy.

## Commit từ mốc ban đầu

| Phase / Task | Commit | Nội dung |
| --- | --- | --- |
| P13 / T-P13-01 | `8cb7de9d87228e35c0ad44dc424d27672d832a99` | Ca trực 24 phút, đồng hồ theo trọng số và nhịp khách. |
| P13 / T-P13-01 | `54c4d0e1160044fd12925fa71652991824dc1a14` | Trạng thái Harness sau tích hợp. Giữ lại bản ghi audit P12 có sẵn trong cây làm việc lúc bắt đầu. |
| P13 / T-P13-02 | `35868b93966dbe9b9badf716097af7001f5ed705` | Nhang hữu hạn, bó nhang và cầu chì trên bàn, đồ tiếp tế khi mở cửa cho người thật. |
| P13 / T-P13-02 | `285c4cdd3187eb7e1a779fba4b3c157f675169d7` | Trạng thái Harness sau tích hợp, kèm các lượt audit chẩn đoán đã chạy. |
| P13 / T-P13-03 | `9b253e35559f77c65257e4b5ed3b009380383d90` | Hậu quả khi mở nhầm cửa và khả năng kẻ giả quay lại với danh tính của người bị đuổi. |
| P13 / T-P13-03 | `84882f55d3eae3ed910b351aff6cc52cfcf53927` | Trạng thái Harness sau tích hợp. |
| P13 / Audit | `4def373b597f004e399522acb6d53d11a63e2b12` | Ghi lượt audit P13 với ba task đã tích hợp. |
| Bàn giao | `docs: record P13 handoff and scope blockers` | Commit chứa hồ sơ này, ở `HEAD` lúc bàn giao. |

Chưa có commit triển khai P14, P15 hoặc P16. Bốn cổng `T-P13-GATE` đến `T-P16-GATE` vẫn chờ Bill thực hiện quy trình duyệt. Phần chênh lệch từ `efb0bcb` giữ nguyên `harness/approvals/`, `harness/lib/`, `harness/thresholds.json` và `harness/tasks/`.

## Kiểm thử và audit

| Lệnh hoặc task | Kết quả |
| --- | --- |
| `harness/run.ps1 audit --phase P13` | Mã thoát `0`. **3 task, 0 hồi quy, 0 task còn nợ duyệt** trong nhóm đã tích hợp. Log `harness/logs/audit/20261212T021003/audit.json`. Đây là lượt audit giữa phase. |
| `harness/run.ps1 audit --phase P14` | Chưa chạy vì chưa tích hợp task P14. |
| `harness/run.ps1 audit --phase P15` | Chưa chạy vì chưa tích hợp task P15. |
| `harness/run.ps1 audit --phase P16` | Chưa chạy vì chưa tích hợp task P16. |
| `T-P13-07`, `T-P14-07`, `T-P15-07` | Chưa chạy cả ba đợt quét VI/EN. Chưa có kết quả về chuỗi viết cứng hoặc tính đầy đủ của khóa bản dịch. |
| `T-P13-01` | `post --dry`, `post` và `finish` đạt. `test_p13_shift_pacing` đạt 12 điều kiện, `test_p2_gamestate` đạt 9 điều kiện. |
| `T-P13-02` | `post --dry`, `post` và `finish` đạt. `test_p13_incense_economy` đạt 26 điều kiện. |
| `T-P13-03` | `post --dry`, `post` và `finish` đạt. `test_p13_door_consequences` đạt 10 điều kiện. |
| Kiểm tra Vulkan giữa P13 | `tools/qa_quality_gate.gd` chạy trực tiếp qua `tools/btd_check.ps1 -Live`, kết quả `ALL_QUALITY_GATES_PASS` trên Forward+ và RTX 3060. Kiểm tra hình học, CCTV và người đứng sau cửa đều đạt. |

## Vướng mắc cần Bill xử lý

1. **P4 đang đỏ sau khi đổi đồng hồ.** `audit --phase P4` ghi **1 lỗi trên 4 task**. `tests/test_p4_tempo.gd` mô phỏng 590 giây rồi đòi mốc 04:00. Theo spec mới, 04:00 đến sau 1.020 giây. Log `harness/logs/audit/20261212T020214/cmd_test_p4_tempo.log` ghi `ASSERT_FAIL: 4AM drift applied`. Tệp kiểm thử này nằm ngoài phạm vi cả 30 task. Cần cập nhật mô phỏng theo mốc đồng hồ mới và giữ kiểm tra hành vi ở 04:00.
2. **P10 và T-P13-04 yêu cầu hai hành vi trái nhau.** `tests/test_p10_watch_fear.gd` hiện đạt 16 điều kiện. Dòng 69 bắt buộc Hoảng sợ tự giảm trong phòng trực, còn T-P13-04 bắt buộc bỏ cơ chế đó. Dòng 63 cũng ràng buộc mức hồi của thuốc lá trước khi cân bằng lại. Tệp kiểm thử này nằm ngoài phạm vi T-P13-04 và các task còn lại. Cần cập nhật hai kiểm tra cùng thay đổi hành vi.
3. **P8 có lỗi từ trước mốc bàn giao.** `tests/test_p8_loc_diff.gd` hiện đạt 8 và trượt 2 điều kiện vì còn đòi tên `TỌA ĐỘ ÂM` / `NEGATIVE COORDINATE`. Mã và bài kiểm thử ngay tại `efb0bcb` đã mâu thuẫn với thương hiệu hiện hành. Tệp kiểm thử nằm ngoài phạm vi cả 30 task. Cần cập nhật kỳ vọng VI/EN trước lượt hồi quy P1–P16.
4. **Đăng ký P13 thiếu phạm vi cho bản địa hóa.** T-P13-06 cần nội dung mới cho bảng đèn, biên bản và banner kết cục, nhưng hai tệp `data/loc_data.gd` và `data/loc_story_data.gd` chỉ được mở ở T-P13-07, vốn phụ thuộc vào T-P13-06. Mục 13 của tài liệu thiết kế cũng yêu cầu quét `scenes/prefabs/*.tscn`. Các tệp còn chuỗi viết cứng như `scenes/prefabs/iron_door.tscn`, `scenes/prefabs/water_cooler.tscn` và `scenes/prefabs/convex_mirror.tscn` nằm ngoài phạm vi lượt quét và cả 30 task. Bill cần cấp ngoại lệ cụ thể hoặc điều chỉnh đăng ký để có thể thêm bản dịch đúng thứ tự và quét đủ các prefab.
5. **Giới hạn 280 dòng trong `harness/memory/core.md` cần xử lý riêng.** Ba tệp nguồn đã vượt giới hạn tại `efb0bcb` và tiếp tục vượt sau P13-03 (`GameState.gd` từ 453 lên 495 dòng, `event_director.gd` từ 521 lên 567 dòng, `door_controller.gd` từ 431 lên 460 dòng). Các thay đổi đi qua điểm gọi sẵn có. Tách tiếp để đạt giới hạn cần phạm vi cho các tệp nguồn mới.

## Ảnh và bản dựng

| Hạng mục | Trạng thái lúc bàn giao |
| --- | --- |
| `D:\Project\ToaDoAm\qa_artifacts\sheet_P13.png` | Chưa tạo. T-P13-09 chưa chạy. |
| `D:\Project\ToaDoAm\qa_artifacts\sheet_P14.png` | Chưa tạo. T-P14-08 chưa chạy. |
| `D:\Project\ToaDoAm\qa_artifacts\sheet_P15.png` | Chưa tạo. T-P15-08 chưa chạy. |
| `D:\Project\ToaDoAm\qa_artifacts\sheet_P16.png` và `sheet_FINAL_v6.png` | Chưa tạo. T-P16-05 chưa chạy. |
| ZIP Playtest và Release | Chưa xuất bản dựng mới. ZIP hiện có là `D:\Project\ToaDoAm_Build\DontUnbolt_v5.0_Win64_Playtest.zip` từ lượt trước, kích thước 45.406.189 byte. |
| Bộ Itch.io VI & EN | Chưa tạo. Thư mục `D:\Project\ToaDoAm_Build\Itch_Templates` có sẵn từ trước khi bắt đầu. |

Preset xuất Windows vẫn trỏ đến mẫu LTO tại `D:\Project\godot-remaster\bin\godot.windows.template_release.x86_64.exe`. Đã xác nhận có tệp mẫu trên máy. Cả bốn clip nghiệm thu phase còn chờ.

## Điểm Antigravity cần soi trong `git diff efb0bcb..HEAD`

- **Nhịp khách.** Mốc mỗi giờ là 300, 540, 780, 1.020, 1.230 và 1.440 giây. Bài kiểm thử đạt mục tiêu 12–14 lượt với nhịp xử lý 45 giây mỗi khách, trong điều kiện phòng trực được canh và hệ thống phòng thủ được duy trì. Cần chơi trọn ca để xác nhận nhịp khi phải sửa cầu dao, đứng ngoài hành lang hoặc bỏ qua hướng dẫn.
- **Đọc bó nhang và cân bằng tiếp tế.** Khởi đầu ba nén dự trữ, tối đa sáu. Một lượt thắp tiêu một nén. Cầu chì dự phòng kéo dài chu kỳ cầu dao kế tiếp 45%. Hãy soi khả năng đếm nhang từ ghế ngồi và thử một ca để xác nhận nhang hết đủ sớm nếu liên tục từ chối tiếp tế. Ly cà phê vẫn theo luồng phần thưởng sẵn có, gồm cả phần hồi tức thì ở `SocialDeduction` và ly trên bàn.
- **Hậu quả ở cửa.** Cú hù sau khi mở nhầm cho người chơi cơ hội sửa thiệt hại. Kẻ giả có 35% cơ hội quay lại sau một lần đuổi nhầm đủ điều kiện, chiếm một lượt khách sau ít nhất 95 giây. Kiểm tra trực quan cảnh chốt cửa sau phá hoại, mức dễ hiểu của hậu quả khi chưa có câu thoại T-P13-06 và trường hợp hai hệ thống phòng thủ cùng tắt.
