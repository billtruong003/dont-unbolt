class_name LocData
extends RefCounted

const LEGACY_PROMPT_KEYS := {
	"[E] Tắt Đèn Bàn Xanh": &"PROMPT_LAMP_OFF",
	"[E] Bật Đèn Bàn Xanh": &"PROMPT_LAMP_ON",
	"[E] Đặt Phích Rạng Đông Lên Bàn": &"PROMPT_FLASK_DOWN",
	"[E] Xách Phích Rạng Đông Đi Hứng Nước": &"PROMPT_FLASK_TAKE",
	"[E] Rót Uống Trà Từ Phích": &"PROMPT_FLASK_DRINK",
	"[E] Uống Trà Đá": &"PROMPT_TEA",
	"[E] Đốt Điếu Thuốc Con Ngựa": &"PROMPT_CIG_LIGHT",
	"[E] Bao Thuốc Đã Cạn": &"PROMPT_CIG_EMPTY",
	"[E] Công Tắc Đèn Trần Phòng Trực": &"PROMPT_CEILING",
	"[E] Bảng Cẩm Nang Trực Đêm (Hướng Dẫn)": &"PROMPT_MANUAL_BOARD",
	"[E] Cửa Sắt Lên Lầu Cư Dân (Đã Khóa)": &"PROMPT_STAIR_GATE",
	"[E] Tương tác": &"PROMPT_INTERACT",
}

const STRINGS := {
	&"VERIFY_PHONE": {&"vi": "Điện thoại xác minh", &"en": "Verification call"},
	&"VERIFY_PHONE_PROMPT": {&"vi": "[E] Gọi xác minh (%d lượt)", &"en": "[E] Call to verify (%d left)"},
	&"CCTV_1_CLEAR": {&"vi": "NHÀ XE · Xe giao hàng đã đỗ", &"en": "GARAGE · Delivery bike parked"},
	&"CCTV_1_ODD": {&"vi": "NHÀ XE · Vạch giao hàng trống", &"en": "GARAGE · Delivery bay empty"},
	&"CCTV_2_CLEAR": {&"vi": "HÀNH LANG · Bóng khớp bước chân", &"en": "HALLWAY · Shadow follows the steps"},
	&"CCTV_2_ODD": {&"vi": "HÀNH LANG · Bóng đứng yên", &"en": "HALLWAY · Shadow stands still"},
	&"CCTV_3_CLEAR": {&"vi": "CẦU THANG · Có người qua chiếu nghỉ", &"en": "STAIRS · Someone crossed the landing"},
	&"CCTV_3_ODD": {&"vi": "CẦU THANG · Chiếu nghỉ trống", &"en": "STAIRS · Landing empty"},
	&"CCTV_4_CLEAR": {&"vi": "CỔNG CHÍNH · Vừa có người qua cổng", &"en": "MAIN GATE · Someone just came through"},
	&"CCTV_4_ODD": {&"vi": "CỔNG CHÍNH · Chốt cổng còn nguyên", &"en": "MAIN GATE · Gate still locked"},
	&"HUD_MANUAL_SUFFIX": {&"vi": "  ·  [H] Sổ Tay", &"en": "  ·  [H] Manual"},
	&"HUD_STAND": {&"vi": "[SPACE hoặc W]  Đứng dậy rời khỏi bàn", &"en": "[SPACE or W]  Stand up from desk"},
	&"HUD_DROWSY_EMPTY": {&"vi": "Ngáp... Cơn buồn ngủ kéo tới mà phích trà cạn rồi, phải xách phích ra sảnh hứng nước thôi.", &"en": "Yawn... Getting drowsy and the thermos is dry—gotta carry it out to the lobby water cooler."},
	&"HUD_DROWSY_TEA": {&"vi": "Ngáp... Cay mắt quá. Làm ngụm trà trên bàn cho tỉnh thôi.", &"en": "Yawn... Eyes burning. Better take a sip of tea from the desk."},
	&"HUD_DROWSY_CRITICAL": {&"vi": "Mắt díp cứng lại rồi... Không uống trà hay châm điếu thuốc ngay là gục trên bàn mất!", &"en": "Eyelids turning to lead... Drink tea or light a cigarette right now or I'll pass out on the desk!"},
	&"HUD_SMOKE": {&"vi": "Làm một hơi Con Ngựa đỡ sụp mí mắt hẳn... Chỉ tội khói thuốc hơi mù màn hình.", &"en": "A drag of this cigarette clears the drowsiness right up... though the smoke blurs the room."},
	&"MENU_CCTV_OSD": {&"vi": "CAM-02 [HÀNH LANG LÔ C]  %s REC  23:58:%02d  13.11.1998", &"en": "CAM-02 [BLOCK C HALL]  %s REC  23:58:%02d  NOV 13 1998"},
	&"SET_OFF": {&"vi": "TẮT", &"en": "OFF"},
	&"SET_ON": {&"vi": "BẬT", &"en": "ON"},
	&"MENU_RECORD": {&"vi": "KẾT CỤC ĐÃ MỞ: [ %d / 6 ]   ·   Kỷ lục Ca Vô Tận: %.1f giờ", &"en": "ENDINGS UNLOCKED: [ %d / 6 ]   ·   Endless Record: %.1f hrs"},
	&"DLC_EMPTY": {&"vi": "Chưa phát hiện gói mở rộng (.pck) nào trong thư mục `dlc/`.\n\n• Các chương DLC sắp ra mắt từ Bill Studio (Hầm B1 1997, Khu Tập Thể Lô A...) sẽ tự động xuất hiện tại đây khi bạn tải qua Steam DLC hoặc đặt file `.pck` vào thư mục `dlc/` cạnh DontUnbolt.exe.", &"en": "No expansion packs (.pck) detected in the `dlc/` folder yet.\n\n• Upcoming Bill Studio DLC chapters (Basement B1 1997, Block A...) will appear right here automatically once installed via Steam DLC or placed in `dlc/` beside DontUnbolt.exe."},
	&"DLC_HEADING": {&"vi": "CHƯƠNG MỞ RỘNG / DLC — BILL STUDIO", &"en": "EXPANSIONS / DLC — BILL STUDIO"},
	&"DOOR_FLASHLIGHT_WARNING": {&"vi": "Khoan mở cửa chú em! Cầm cây Đèn Pin sắt trên mặt bàn trực lên tay đã, ngoài hành lang tối đen như mực!", &"en": "Hold on, kid! Grab the iron Flashlight off the desk first—the corridor outside is pitch black!"},
	&"DOOR_REJECT": {&"vi": "[R] Đuổi đi (\"Muộn rồi, không mở!\")", &"en": "[R] Turn Away (\"Too late, door stays shut!\")"},
	&"DOOR_ACCEPT": {&"vi": "[E] Mở cửa cho vào", &"en": "[E] Unbolt Door"},
	&"PROMPT_REFILL": {&"vi": "[Giữ E] Hứng Nước Trà Đá", &"en": "[Hold E] Refill the tea flask"},
	&"PROMPT_BREAKER": {&"vi": "[Giữ E] Gạt Cầu Dao Tổng DP1", &"en": "[Hold E] Reset the breaker (DP1)"},
	&"PROMPT_INCENSE": {&"vi": "[Giữ E] Quẹt Lửa Thắp Nhang DP2", &"en": "[Hold E] Light the stairwell incense (DP2)"},
	&"PROMPT_MIRROR": {&"vi": "[F] Rọi Đèn Pin Qua Gương Đẩy Lùi  ·  [E] Quan Sát", &"en": "[F] Shine the flashlight into the mirror  ·  [E] Inspect"},
	&"PROMPT_PEEPHOLE": {&"vi": "[E] Soi Lỗ Nhìn Trộm", &"en": "[E] Look through the peephole"},
	&"PROMPT_HALLWAY": {&"vi": "[E] Bước ra hành lang", &"en": "[E] Step into the hall"},
	&"PROMPT_BOOTH": {&"vi": "[E] Vào lại phòng trực", &"en": "[E] Return to the guard booth"},
	&"PROMPT_SIT": {&"vi": "[E] Ngồi Vào Bàn Trực", &"en": "[E] Sit at the desk"},
	&"PROMPT_TEA": {&"vi": "[E] Uống trà đá", &"en": "[E] Drink iced tea"},
	&"PROMPT_COFFEE": {&"vi": "[E] Uống cà phê sữa đá (+35)", &"en": "[E] Drink iced milk coffee (+35)"},
	&"PROMPT_CIG": {&"vi": "[E] Hút thuốc Con Ngựa", &"en": "[E] Smoke a Con Ngua cigarette"},
	&"PROMPT_RULES": {&"vi": "[E] Đọc tờ ghi chú ca đêm", &"en": "[E] Read the night shift rules"},
	&"PROMPT_PHONE": {&"vi": "[E] Nhấc điện thoại bàn", &"en": "[E] Use the desk phone"},
	&"PROMPT_FLASHLIGHT": {&"vi": "[E] Cầm đèn pin", &"en": "[E] Pick up the flashlight"},
	&"PROMPT_FAN": {&"vi": "[E] Bật hoặc tắt quạt bàn", &"en": "[E] Toggle the desk fan"},
	&"PROMPT_ALARM": {&"vi": "[E] Xem hộp báo động và đồng hồ ca", &"en": "[E] Check the alarm and shift clock"},
	&"PROMPT_LOG": {&"vi": "[E] Xem sổ biên bản kỷ luật", &"en": "[E] Check the disciplinary log"},
	&"PROMPT_FLASK": {&"vi": "[E] Phích nước Rạng Đông (1/2)", &"en": "[E] Rang Dong flask (1/2)"},
	&"PROMPT_LAMP": {&"vi": "[E] Bật hoặc tắt đèn bàn xanh", &"en": "[E] Toggle the green desk lamp"},
	&"PROMPT_CRT": {&"vi": "[E] Ngồi Sát Màn Hình CRT & Dò Sóng", &"en": "[E] Sit at the CRT and tune"},
	&"PROMPT_VISITOR": {&"vi": "[E] Kiểm tra người đang gõ cửa", &"en": "[E] Check who is knocking"},
	&"PROMPT_SHELF": {&"vi": "[E] Xem Kệ Vật Chứng", &"en": "[E] Inspect the evidence shelf"},
	&"PROMPT_SHELF_COUNT": {&"vi": "[E] Soi kệ vật chứng (%d/12)", &"en": "[E] Inspect evidence shelf (%d/12)"},
	&"PROMPT_LAMP_OFF": {&"vi": "[E] Tắt đèn bàn xanh", &"en": "[E] Switch off the green desk lamp"},
	&"PROMPT_LAMP_ON": {&"vi": "[E] Bật đèn bàn xanh", &"en": "[E] Switch on the green desk lamp"},
	&"PROMPT_FLASK_DOWN": {&"vi": "[E] Đặt phích Rạng Đông lên bàn", &"en": "[E] Set the Rang Dong flask on the desk"},
	&"PROMPT_FLASK_TAKE": {&"vi": "[E] Xách phích Rạng Đông đi hứng nước", &"en": "[E] Take the Rang Dong flask to refill"},
	&"PROMPT_FLASK_DRINK": {&"vi": "[E] Rót trà từ phích", &"en": "[E] Pour tea from the flask"},
	&"PROMPT_CIG_LIGHT": {&"vi": "[E] Châm một điếu Con Ngựa", &"en": "[E] Light a Con Ngua cigarette"},
	&"PROMPT_CIG_EMPTY": {&"vi": "[E] Bao thuốc đã cạn", &"en": "[E] Cigarette pack is empty"},
	&"PROMPT_CEILING": {&"vi": "[E] Bật hoặc tắt đèn trần", &"en": "[E] Toggle booth ceiling light"},
	&"PROMPT_MANUAL_BOARD": {&"vi": "[E] Đọc bảng hướng dẫn trực đêm", &"en": "[E] Read the night shift guide"},
	&"PROMPT_STAIR_GATE": {&"vi": "[E] Cửa sắt lên lầu đã khóa", &"en": "[E] Stairwell gate is locked"},
	&"PROMPT_INTERACT": {&"vi": "[E] Tương tác", &"en": "[E] Interact"},
	&"MENU_CLOSE": {&"vi": "Đóng", &"en": "Close"},
	&"MENU_STUDIO_SITE": {&"vi": "Ghé trang Bill Studio", &"en": "Visit Bill Studio"},
	&"MENU_CREDITS_BODY": {&"vi": "PHÁT TRIỂN VÀ PHÁT HÀNH\nBill Studio (%s) · %s\n\nCÔNG NGHỆ\nBill The Dev Engine (bản Godot 4.8 tùy chỉnh, Vulkan Forward+), hệ thống đồ họa PSX và viền mực MinionsArt.\n\nTÀI NGUYÊN\nMô hình, đạo cụ và âm thanh do Bill Studio sản xuất, kèm các gói được cấp phép và thư viện âm thanh CC0.\n\n© Bill Studio (%s). Giữ toàn bộ bản quyền.", &"en": "DEVELOPMENT AND PUBLISHING\nBill Studio (%s) · %s\n\nTECHNOLOGY\nBill The Dev Engine (custom Godot 4.8, Vulkan Forward+), PSX rendering and the MinionsArt ink outline.\n\nASSETS\nOriginal Bill Studio models, props and audio, with licensed packs and CC0 sound libraries.\n\n© Bill Studio (%s). All rights reserved."},
	&"STATUS_BREAKER": {&"vi": "CẦU DAO", &"en": "BREAKER"},
	&"STATUS_INCENSE": {&"vi": "NHANG", &"en": "INCENSE"},
	&"STATUS_DOOR": {&"vi": "CỬA SẮT", &"en": "IRON DOOR"},
	&"REPORT_TITLE": {&"vi": "BIÊN BẢN CUỐI CA", &"en": "END-OF-SHIFT REPORT"},
	&"REPORT_DECISIONS": {&"vi": "Quyết định đúng: %d · Quyết định sai: %d", &"en": "Correct calls: %d · Wrong calls: %d"},
	&"REPORT_REJECTED": {&"vi": "Cư dân bị từ chối nhầm: %s", &"en": "Residents wrongly turned away: %s"},
	&"REPORT_UNATTENDED": {&"vi": "Khách bỏ đi: %d · Lượt đột nhập: %d", &"en": "Missed residents: %d · Booth intrusions: %d"},
	&"REPORT_CAUSE": {&"vi": "Lý do kết thúc ca: %s", &"en": "Reason the shift ended: %s"},
	&"REPORT_NONE": {&"vi": "Không có", &"en": "None"},
	&"REPORT_RETURN": {&"vi": "QUAY LẠI TRANG ĐẦU", &"en": "BACK TO FIRST PAGE"},
	&"REPORT_PAGE": {&"vi": "TRANG %d / %d", &"en": "PAGE %d / %d"},
	&"REPORT_NEW_ENDING": {&"vi": "MỞ KHÓA KẾT CỤC MỚI (%d/6)", &"en": "NEW ENDING UNLOCKED (%d/6)"},
	&"GUARD_SPEAKER": {&"vi": "Bảo Vệ", &"en": "Guard"},
	&"GAME_TITLE": {
		&"vi": "ĐỪNG MỞ CỬA CHO CHÚNG",
		&"en": "DON'T UNBOLT",
	},
	&"GAME_SUBTITLE": {
		&"vi": "CA TRỰC ĐÊM LÔ C — CHUNG CƯ HOÀNG HÔN (13.11.1998)",
		&"en": "BLOCK C NIGHT WATCH — TWILIGHT APT (NOV 13, 1998)",
	},
	&"MENU_PLAY": {
		&"vi": "VÀO CA TRỰC",
		&"en": "START NIGHT SHIFT",
	},
	&"MENU_DIFFICULTY": {
		&"vi": "ĐỘ KHÓ",
		&"en": "DIFFICULTY",
	},
	&"MENU_ENDLESS": {
		&"vi": "CA TRỰC VÔ TẬN",
		&"en": "ENDLESS SHIFT",
	},
	&"MENU_MANUAL": {
		&"vi": "HƯỚNG DẪN CHƠI",
		&"en": "HOW TO PLAY",
	},
	&"MENU_ARCHIVE": {
		&"vi": "BỘ SƯU TẬP VẬT CHỨNG",
		&"en": "EVIDENCE ARCHIVE",
	},
	&"MENU_SETTINGS": {
		&"vi": "CÀI ĐẶT",
		&"en": "SETTINGS",
	},
	&"MENU_LANGUAGE": {
		&"vi": "NGÔN NGỮ: TIẾNG VIỆT",
		&"en": "LANGUAGE: ENGLISH",
	},
	&"MENU_DLC": {
		&"vi": "NỘI DUNG MỞ RỘNG",
		&"en": "DLC & EXPANSIONS",
	},
	&"MENU_CREDITS": {
		&"vi": "THÔNG TIN & BẢN QUYỀN",
		&"en": "CREDITS",
	},
	&"MENU_QUIT": {
		&"vi": "THOÁT GAME",
		&"en": "QUIT GAME",
	},
	&"MENU_BACK": {
		&"vi": "← QUAY LẠI",
		&"en": "← BACK",
	},
	&"DIFF_EASY": {
		&"vi": "DỄ (TRẢI NGHIỆM CỐT TRUYỆN)",
		&"en": "EASY (STORY MODE)",
	},
	&"DIFF_NORMAL": {
		&"vi": "TIÊU CHUẨN",
		&"en": "STANDARD",
	},
	&"DIFF_HARD": {
		&"vi": "KHÓ (CA ĐÊM RẰM)",
		&"en": "HARD (BLOOD MOON)",
	},
	&"DIFF_DESC_EASY": {
		&"vi": "Ít buồn ngủ hơn · Không hỏng điện và tắt nhang cùng lúc · Chịu được tối đa 4 lần bị khiếu nại.",
		&"en": "Slower fatigue · Never double-faults · Up to 4 resident complaints allowed.",
	},
	&"DIFF_DESC_NORMAL": {
		&"vi": "Nhịp độ cân bằng · 2 quy tắc đêm · Từ 2:30 sáng có thể gặp sự cố kép · Tối đa 3 lần bị khiếu nại.",
		&"en": "Balanced pacing · 2 night rules · Dual faults after 2:30 AM · Up to 3 complaints allowed.",
	},
	&"DIFF_DESC_HARD": {
		&"vi": "3 quy tắc đêm · Có cuộc gọi giả mạo · Nhang tắt nhanh · Chỉ chịu được 2 lần khiếu nại · Sóng nhiễu mạnh.",
		&"en": "3 night rules · Deceptive phone traps · Fast incense burnout · Only 2 complaints allowed · Heavy static.",
	},
	&"SET_MASTER_VOL": {
		&"vi": "ÂM LƯỢNG TỔNG",
		&"en": "MASTER VOLUME",
	},
	&"SET_AMBIENT_VOL": {
		&"vi": "TIẾNG MÔI TRƯỜNG",
		&"en": "AMBIENT VOLUME",
	},
	&"SET_SFX_VOL": {
		&"vi": "HIỆU ỨNG ÂM THANH",
		&"en": "SFX VOLUME",
	},
	&"SET_SCARE_VOL": {
		&"vi": "ÂM LƯỢNG HÙ DỌA",
		&"en": "JUMPSCARE VOLUME",
	},
	&"SET_MOUSE_SENS": {
		&"vi": "ĐỘ NHẠY CHUỘT",
		&"en": "MOUSE SENSITIVITY",
	},
	&"SET_GAMMA": {
		&"vi": "ĐỘ SÁNG MÀN HÌNH",
		&"en": "BRIGHTNESS",
	},
	&"SET_SHAKE": {
		&"vi": "RUNG MÀN HÌNH",
		&"en": "CAMERA SHAKE",
	},
	&"PAUSE_TITLE": {
		&"vi": "TẠM DỪNG",
		&"en": "PAUSED",
	},
	&"PAUSE_RESUME": {
		&"vi": "TIẾP TỤC",
		&"en": "RESUME",
	},
	&"PAUSE_RETRY": {
		&"vi": "CHƠI LẠI TỪ 00:00",
		&"en": "RESTART SHIFT",
	},
	&"PAUSE_MENU": {
		&"vi": "VỀ MÀN HÌNH CHÍNH",
		&"en": "MAIN MENU",
	},
	&"SIGN_TJUNCTION": {
		&"vi": "← NHÀ XE (DP1) / SẢNH     |     CẦU THANG (DP2) →",
		&"en": "← GARAGE (DP1) / LOBBY    |    STAIRWELL (DP2) →",
	},
	&"HUD_OBJ_DEFAULT": {
		&"vi": "● ĐANG TRỰC  •  Cầm cự tới 06:00 sáng",
		&"en": "● ON DUTY  •  Survive until 6:00 AM",
	},
	&"HUD_OBJ_RINGING": {
		&"vi": "● ĐANG TRỰC  •  Nghe điện thoại bàn [E]",
		&"en": "● ON DUTY  •  Answer the desk phone [E]",
	},
	&"HUD_OBJ_TUNE_CH1": {
		&"vi": "● ĐANG TRỰC  •  Dò rõ kênh camera CH-1 trên TV",
		&"en": "● ON DUTY  •  Tune camera CH-1 clearly on the TV",
	},
	&"HUD_OBJ_FIRST_KNOCK": {
		&"vi": "● ĐANG TRỰC  •  Nhìn qua lỗ cửa kiểm tra người gõ",
		&"en": "● ON DUTY  •  Check the peephole for the visitor",
	},
	&"HUD_OBJ_FIX_BREAKER": {
		&"vi": "● ĐANG TRỰC  •  Cầm đèn pin xuống Nhà Xe đóng lại cầu dao",
		&"en": "● ON DUTY  •  Take your flashlight to the Garage & reset the breaker",
	},
	&"HUD_OBJ_BOTH_DOWN": {
		&"vi": "● NGUY HIỂM: Cả điện Nhà Xe và nhang Miếu Cầu Thang đều đã TẮT!",
		&"en": "● CRITICAL: Both Garage Power and Stairwell Incense are OUT!",
	},
	&"HUD_OBJ_KNOCK": {
		&"vi": "● ĐANG TRỰC  •  Có người đang gõ cửa sắt bên ngoài",
		&"en": "● ON DUTY  •  Someone is knocking at the iron door",
	},
	&"HUD_OBJ_DP1": {
		&"vi": "● ĐANG TRỰC  •  Cầu dao tổng dưới Nhà Xe vừa bị sập",
		&"en": "● ON DUTY  •  The Garage main breaker just tripped",
	},
	&"HUD_OBJ_DP2": {
		&"vi": "● ĐANG TRỰC  •  Nhang dưới cầu thang đã tắt — Mau ra thắp lại!",
		&"en": "● ON DUTY  •  Stairwell incense went out — Relight it now!",
	},
	&"HUD_OBJ_DROWSY": {
		&"vi": "● ĐANG TRỰC  •  Mắt díu lại rồi — Uống trà hoặc hút thuốc ngay",
		&"en": "● ON DUTY  •  Growing drowsy — Drink tea or smoke now",
	},
	&"HUD_HINT_SEATED": {
		&"vi": "[E / Chuột Trái] Tương tác  ·  [SPACE] Đứng dậy  ·  [Giữ TAB] Đồng hồ",
		&"en": "[E / L-Click] Interact  ·  [SPACE] Stand up  ·  [Hold TAB] Wristwatch",
	},
	&"HUD_HINT_CRT": {
		&"vi": "[1-4] Đổi kênh  ·  [Cuộn / A-D] Vặn sóng  ·  [Chuột Phải] Rời màn hình",
		&"en": "[1-4] Channel  ·  [Wheel / A-D] Tune dial  ·  [R-Click] Step back",
	},
	&"HUD_HINT_WALK": {
		&"vi": "[E / Chuột Trái] Tương tác  ·  [F] Đèn pin  ·  [Giữ TAB] Đồng hồ",
		&"en": "[E / L-Click] Interact  ·  [F] Flashlight  ·  [Hold TAB] Wristwatch",
	},
	&"HUD_HINT_PEEP": {
		&"vi": "[Chuột Phải] Rút mắt khỏi lỗ nhìn trộm",
		&"en": "[R-Click] Pull back from peephole",
	},
	&"INTRO_SHOT_1": {
		&"vi": "Chung cư Hoàng Hôn — Lô C. Đêm 13 tháng 11 năm 1998.\nCa trực thử việc đầu tiên: 00:00 – 06:00 sáng.",
		&"en": "Twilight Apartment — Block C. Night of November 13, 1998.\nFirst probationary night shift: 00:00 – 06:00 AM.",
	},
	&"INTRO_SHOT_2": {
		&"vi": "Một năm sau đêm mưa lũ nhấn chìm tầng hầm B1, lối xuống hầm đã bị trát kín xi măng.\nNgười nhận ca chỉ được dặn: tuyệt đối đừng để ba nén hương dưới chân cầu thang tắt.",
		&"en": "One year after stormwaters drowned Basement B1, its stairwell was sealed in concrete.\nNight guards are told just one rule: never let the three incense sticks at the stairs go out.",
	},
	&"INTRO_SHOT_3": {
		&"vi": "Tiền công trả đủ lúc bình minh. Còn chuyện gì gõ cửa sau nửa đêm... tự bạn sẽ thấy.",
		&"en": "Cash paid at dawn. As for whatever knocks after midnight... you'll see for yourself.",
	},
	&"INTRO_SKIP": {
		&"vi": "[Giữ SPACE để bỏ qua mở đầu]",
		&"en": "[Hold SPACE to skip intro]",
	},
	&"END_BTN_RETRY": {
		&"vi": "TRỰC LẠI CA ĐÊM",
		&"en": "REPLAY NIGHT SHIFT",
	},
	&"END_BTN_MENU": {
		&"vi": "VỀ BĂNG CHÍNH",
		&"en": "RETURN TO MAIN TAPE",
	},
}
