class_name LocData
extends RefCounted

const STRINGS := {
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
