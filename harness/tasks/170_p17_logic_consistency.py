"""Phase P17: Logic Consistency Pass - unified camera names, evidence-driven CCTV clues, FTUE hardening, lossless testimony, honest endings & config-driven rule text."""
from dsl import T, C, cmd, gate_task

PHASE = {
    "key": "P17",
    "order": 17,
    "name": "Logic & Consistency Pass (Camera, CCTV Clues, FTUE, Testimony Log, Endings, Rule Text)",
    "goal": "Sua cac mau thuan logic/noi dung do audit GPT chi ra va Bill da duyet: (1) Ten 4 kenh camera dong nhat o OSD/so tay/clue; (2) CCTV clue theo vat the that cua tung loai ke gia (khong doc thang is_real); (3) FTUE tieng Anh khong roi ve tieng Viet va FTUE giu dong ho cho toi khi xong buoc huong dan; (4) Thoai P0 khong xoa loi khai + them nhat ky Loi khai trong so truc; (5) Ending noi dung dung voi thu nguoi choi co (EV_12 moi la ban True day du); (6) Bo gio hardcode 03:33 + ly giai dien thoai sau 1h; (7) Thoai cam on khop phan thuong that + mo ta do kho/khieu nai sinh tu config.",
    "gate": "Full regression P17 + EN/VI FTUE + CCTV deduction + honest endings + Live Vulkan PASS - Bill choi thu va duyet!",
    "armed": True,
}

TASKS = [
    T("T-P17-01", "Unify the 4 CCTV Channel Names (OSD, Notebook, Clues) from One Source", "P17", 1, "S",
      deps=["T-P16-05"],
      new=[
          "tests/test_p17_camera_names.gd",
      ],
      owns=[
          "data/loc_data.gd",
          "scripts/note_overlay.gd",
          "scripts/diorama_stage.gd",
      ],
      work="Chot ten kenh theo noi dung clue: CH-1 Nha xe, CH-2 Hanh lang, CH-3 Cau thang, CH-4 Cong chinh. Sua CAM_OSD_1..4, so tay (note_overlay) va moi mo ta kenh de cung dung 1 bo key trong LocData (VI+EN).",
      criteria=[
          C("Camera Names Unified VI/EN Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p17_camera_names.gd"], name="test_p17_01_cam", expect="PASS:")),
          C("Regression P15 Clean UI PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p15_clean_ui_captions.gd"], name="test_p17_01_p15", expect="PASS:")),
      ]),

    T("T-P17-02", "Evidence-Driven CCTV Clues per Mimic Type (No More is_real Oracle)", "P17", 2, "M",
      deps=["T-P17-01"],
      new=[
          "tests/test_p17_cctv_clues.gd",
      ],
      owns=[
          "data/npc_catalog.gd",
          "scripts/radar_controller.gd",
          "tests/test_p14_tv_clues.gd",
          "tests/test_p2_radar.gd",
      ],
      work="Doi NpcCatalog.get_cctv_clue: nguoi that -> CLEAR; ch2_phantom -> ODD chi o CH-2; wrong_evidence -> ODD o kenh cam_channel cua NPC; doppelganger va rule_violated -> CLEAR o moi kenh (phai dung dien thoai / to luat). Cap nhat 2 test cu cho khop.",
      criteria=[
          C("CCTV Clue per Mimic Type Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p17_cctv_clues.gd"], name="test_p17_02_cctv", expect="PASS:")),
          C("Regression P14 TV Clues PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p14_tv_clues.gd"], name="test_p17_02_p14", expect="PASS:")),
          C("Regression P2 Radar PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p2_radar.gd"], name="test_p17_02_p2", expect="PASS:")),
      ]),

    T("T-P17-03", "FTUE Hardening (EN Dialogue Fallback Fix + Hold Clock Until Tutorial Done)", "P17", 3, "M",
      deps=["T-P17-02"],
      new=[
          "tests/test_p17_ftue_en.gd",
      ],
      owns=[
          "scripts/ftue_phone.gd",
          "scripts/event_director.gd",
          "scripts/door_controller.gd",
          "autoload/GameState.gd",
          "tests/test_p14_hints_audio_ftue.gd",
          "tests/test_p9_pacing_onboarding.gd",
      ],
      work="Case FTUE cua Hau phai truyen dialogue theo ngon ngu hien tai (khong roi ve npc.dialogue tieng Viet); door_controller fallback chon bien the dung ngon ngu. Dong ho ca truc dung (hoac khong tu finish_ftue) cho toi khi nguoi choi xong buoc huong dan, khong tu ket thuc luc 01:00.",
      criteria=[
          C("FTUE EN Fallback + Clock Hold Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p17_ftue_en.gd"], name="test_p17_03_ftue", expect="PASS:")),
          C("Regression P14 Hints/FTUE PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p14_hints_audio_ftue.gd"], name="test_p17_03_p14", expect="PASS:")),
          C("Regression P13 Shift Pacing PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p13_shift_pacing.gd"], name="test_p17_03_p13", expect="PASS:")),
      ]),

    T("T-P17-04", "Lossless Testimony (P0 No Longer Clears Queue) + Testimony Log in Logbook", "P17", 4, "M",
      deps=["T-P17-03"],
      new=[
          "tests/test_p17_testimony_log.gd",
      ],
      owns=[
          "scripts/visual_voice_box.gd",
          "scripts/note_overlay.gd",
          "data/loc_data.gd",
          "tests/test_p6_ui_voice.gd",
      ],
      work="Tach uu tien: canh bao khan cap (xoa hang doi) khac loi khai cua cu dan (khong bi xoa). Moi loi khai cua NPC duoc ghi vao muc Loi khai trong so truc de xem lai (toi da ~12 dong, VI+EN).",
      criteria=[
          C("Testimony Never Dropped + Log Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p17_testimony_log.gd"], name="test_p17_04_log", expect="PASS:")),
          C("Regression P6 UI Voice PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p6_ui_voice.gd"], name="test_p17_04_p6", expect="PASS:")),
      ]),

    T("T-P17-05", "Honest Endings (EV_12 = Full True Ending, Otherwise Partial Account) + Outcome Wording", "P17", 5, "M",
      deps=["T-P17-04"],
      new=[
          "tests/test_p17_endings_honest.gd",
      ],
      owns=[
          "autoload/GameState.gd",
          "scripts/ending_screen.gd",
          "data/loc_story_data.gd",
          "tests/test_p10_endings_2page.gd",
          "tests/test_p8_narrative_endings.gd",
      ],
      work="Ending 1C chi ke 'da co bien ban goc' khi run_evidence co EV_12; neu khong co thi dung ban ke mot phan (nghi ngo, ke lai nhung gi da thay, cong an chua pha ham). Trang 2 viet nhu ket qua sau ca truc thay vi 'ban da quyet dinh'. Them co has_basement_report vao stats; giu nguyen 6 ending va bo dem X/6.",
      criteria=[
          C("Honest Endings EV_12 vs Partial Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p17_endings_honest.gd"], name="test_p17_05_end", expect="PASS:")),
          C("Regression P10 Endings 2-Page PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p10_endings_2page.gd"], name="test_p17_05_p10", expect="PASS:")),
          C("Regression P8 Narrative Endings PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p8_narrative_endings.gd"], name="test_p17_05_p8", expect="PASS:")),
      ]),

    T("T-P17-06", "Remove Hardcoded 03:33 + Reframe Phone as Internal Intercom After 1 AM", "P17", 6, "S",
      deps=["T-P17-05"],
      new=[
          "tests/test_p17_lore_consistency.gd",
      ],
      owns=[
          "data/loc_story_data.gd",
          "data/loc_data.gd",
          "scripts/verify_phone.gd",
          "scripts/event_director.gd",
          "tests/test_p14_phone_verify.gd",
      ],
      work="Bo gio phut cu the (03:33) khoi loi thoai/canh bao (chi giu trong OSD that). Giai thich lai dien thoai: duong day ngoai dut luc 01:00 nhung bo dam noi bo goi len can ho van hoat dong; chinh lai VI+EN cho khop.",
      criteria=[
          C("Lore Consistency (No Hardcoded Time, Intercom) Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p17_lore_consistency.gd"], name="test_p17_06_lore", expect="PASS:")),
          C("Regression P14 Phone Verify PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p14_phone_verify.gd"], name="test_p17_06_p14", expect="PASS:")),
      ]),

    T("T-P17-07", "Thank-You Lines Match Real Rewards + Difficulty/Complaint Text Generated from Config", "P17", 7, "M",
      deps=["T-P17-06"],
      new=[
          "tests/test_p17_rule_text_config.gd",
      ],
      owns=[
          "scripts/door_controller.gd",
          "scripts/social_deduction.gd",
          "scripts/main_menu.gd",
          "scripts/note_overlay.gd",
          "data/shift_config.gd",
          "data/loc_data.gd",
          "data/loc_story_data.gd",
          "autoload/GameState.gd",
          "tests/test_p13_door_consequences.gd",
      ],
      work="Moi cu dan co dong cam on khop phan thuong that (nhang/cau chi/ca phe/ly tra). Mo ta do kho va so lan khieu nai trong menu/so truc duoc sinh tu config (ngung sa thai that, he so doc so tay 0.2x/0.5x, su co kep) va co test doi chieu; hien thi muc khieu nai nhu thanh do thay vi 'lan'.",
      criteria=[
          C("Rewards + Config-Driven Rule Text Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p17_rule_text_config.gd"], name="test_p17_07_rules", expect="PASS:")),
          C("Regression P13 Door Consequences PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p13_door_consequences.gd"], name="test_p17_07_p13", expect="PASS:")),
      ]),

    T("T-P17-08", "Live Vulkan Verification (sheet_P17.png) + Playtest Build", "P17", 8, "S",
      deps=["T-P17-07"],
      new=[
          "tools/capture_p17_live.gd",
      ],
      owns=[
          "export_presets.cfg",
      ],
      work="Chup sheet_P17.png (4 kenh camera khop ten, phieu khach, so truc co muc Loi khai, ending 1C day du vs mot phan, FTUE EN) o muc scale thap; chay QA Quality Gate.",
      criteria=[
          C("Live Full Quality Gate PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tools/qa_quality_gate.gd", "-Live", "-TimeoutSec", "90"], name="qa_p17_final", expect="ALL_QUALITY_GATES_PASS")),
      ]),

    gate_task("P17", 9, "Logic & Consistency Pass (Camera, CCTV Clues, FTUE, Testimony Log, Endings, Rule Text) PASS - Bill duyet!"),
]
