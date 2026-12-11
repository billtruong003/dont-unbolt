"""Phase P14: Verification Depth, Hour-by-Hour Rule Escalation, Intensity Director & Full VI/EN Localization Sweep #2."""
from dsl import T, C, cmd, gate_task

PHASE = {
    "key": "P14",
    "order": 14,
    "name": "Verification Depth, Hourly Escalation, Intensity Director & Full VI/EN Localization Sweep #2",
    "goal": "Nang chieu sau kiem chung va nhip do cang thang: (1) Mo luat theo tung khung gio trong 1 dem 24 phut; (2) Moi kenh TV 1 manh moi rieng, Ke gia giong nguoi that o lo mat meo; (3) Goi dien xac minh gioi han 2-3 luot/ca; (4) Phieu khach + Checklist tu tich + kenh goi y nhap nhay gio 1-2; (5) Intensity Director tranh chong cheo + false-positive scare; (6) Goi y khi ket (tat o Hard) + 1 am thanh rieng/moi nguy + FTUE 0-1h Anh Tuan; (7) Quet 100% Localize VI/EN Sweep #2; (8) QA Vulkan Live.",
    "gate": "Full regression P14 + Verification Loop + Intensity Director + 100% VI/EN Localization Sweep #2 + Live Vulkan PASS — Bill duyet!",
    "armed": True,
}

TASKS = [
    T("T-P14-01", "Hour-by-Hour Rule Escalation (0-1h FTUE -> 1-2h TV -> 2-3h Phone -> 3-4h Subtle Mimics -> 4-6h Climax)", "P14", 1, "M",
      deps=["T-P13-09"],
      new=[
          "tests/test_p14_hourly_rules.gd",
      ],
      owns=[
          "data/shift_config.gd",
          "autoload/GameState.gd",
          "scripts/event_director.gd",
      ],
      work="Trien khai mo khoa luat theo tung khung gio trong cung 1 dem: 0-1h FTUE an toan, 1-2h bat buoc soi TV, 2-3h mo goi dien xac minh, 3-4h Ke gia tinh vi hon, 4-6h cao trao don dap.",
      criteria=[
          C("Hourly Rule Escalation Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p14_hourly_rules.gd"], name="test_p14_01_hr", expect="PASS:")),
      ]),

    T("T-P14-02", "Distinct Clues per TV Channel (CH-1..CH-4) & Peephole-Identical Mimics", "P14", 2, "M",
      deps=["T-P14-01"],
      new=[
          "tests/test_p14_tv_clues.gd",
      ],
      owns=[
          "scripts/radar_controller.gd",
          "scripts/door_controller.gd",
          "data/loc_data.gd",
          "data/npc_catalog.gd",
          "scenes/prefabs/crt_rig.tscn",
      ],
      work="Gan manh moi rieng cho tung kenh TV (CH-1 Nha xe giao hang, CH-2 Bong hanh lang, CH-3 Cau thang, CH-4 Cong chinh) va lam Ke gia trong giong nguoi that o lo mat meo de buoc nguoi choi phai soi TV.",
      criteria=[
          C("TV Channel Clues & Mandatory Verification Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p14_tv_clues.gd"], name="test_p14_02_tv", expect="PASS:")),
      ]),

    T("T-P14-03", "Limited Apartment Phone Verification System (2-3 Calls/Shift)", "P14", 3, "M",
      deps=["T-P14-02"],
      new=[
          "scripts/verify_phone.gd",
          "tests/test_p14_phone_verify.gd",
      ],
      owns=[
          "autoload/GameState.gd",
          "scripts/ftue_phone.gd",
          "scripts/door_controller.gd",
          "data/loc_data.gd",
          "data/loc_story_data.gd",
      ],
      work="Them co che goi dien len can ho cu dan xac minh (gioi han 2-3 luot/ca), co tieng chuong dien thoai va cau tra loi ngan xac nhan cu dan dang o nha hay dang ra ngoai.",
      criteria=[
          C("Limited Phone Verification Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p14_phone_verify.gd"], name="test_p14_03_pv", expect="PASS:")),
      ]),

    T("T-P14-04", "Visitor Slip & Auto-Check Verification Checklist + Early Channel Hint Flash", "P14", 4, "M",
      deps=["T-P14-03"],
      new=[
          "scripts/visitor_slip_ui.gd",
          "tests/test_p14_visitor_slip.gd",
      ],
      owns=[
          "scripts/hud_controller.gd",
          "scripts/radar_controller.gd",
          "scripts/door_controller.gd",
          "data/loc_data.gd",
      ],
      work="Hien phieu khach nho (ten tu xung, so phong) kem 3 o checklist tu tich (Mat meo, TV, Dien thoai); o gio 1-2, kenh TV can xem nhap nhay nhe tren bang kenh de day khong can chu.",
      criteria=[
          C("Visitor Slip & Auto-Check Checklist Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p14_visitor_slip.gd"], name="test_p14_04_vs", expect="PASS:")),
      ]),

    T("T-P14-05", "Intensity Director (Single Primary Threat, 5-10s Telegraphing & False-Positive Scare Pool)", "P14", 5, "M",
      deps=["T-P14-04"],
      new=[
          "scripts/intensity_director.gd",
          "tests/test_p14_intensity_director.gd",
      ],
      owns=[
          "scripts/event_director.gd",
          "autoload/GameState.gd",
      ],
      work="Xay dung IntensityDirector dam bao toi da 1 moi nguy chinh tai 1 thoi diem (het chong cheo), luon bao truoc 5-10s bang am thanh/hinh anh, va bo sung kho hu gia (false-positive) ngau nhien.",
      criteria=[
          C("Intensity Director & Non-Overlap Pacing Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p14_intensity_director.gd"], name="test_p14_05_id", expect="PASS:")),
      ]),

    T("T-P14-06", "Adaptive Stuck Hints (Disabled on Hard), 1-Sound-Per-Threat Audio Language & Guided 0-1h FTUE", "P14", 6, "M",
      deps=["T-P14-05"],
      new=[
          "tests/test_p14_hints_audio_ftue.gd",
      ],
      owns=[
          "scripts/ftue_phone.gd",
          "scripts/hud_controller.gd",
          "autoload/AudioSynth.gd",
          "scripts/event_director.gd",
          "data/loc_data.gd",
          "data/loc_story_data.gd",
      ],
      work="Them goi y tu lam bam khi nguoi choi bi ket (tat o che do Hard), tach biet am thanh tung moi nguy (mo go = nhang, rup = cau dao, keo ket = ke len vao) va viet lai FTUE 0-1h Anh Tuan dan tung buoc an toan.",
      criteria=[
          C("Adaptive Hints, Distinct Threat Audio & FTUE Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p14_hints_audio_ftue.gd"], name="test_p14_06_hf", expect="PASS:")),
      ]),

    T("T-P14-07", "Full VI/EN Localization Sweep #2 (All P14 Phone, Visitor Slip, FTUE & Hint Strings)", "P14", 7, "M",
      deps=["T-P14-06"],
      new=[
          "tests/test_p14_localization_sweep2.gd",
      ],
      owns=[
          "data/loc_data.gd",
          "data/loc_story_data.gd",
          "scripts/verify_phone.gd",
          "scripts/visitor_slip_ui.gd",
          "scripts/ftue_phone.gd",
          "scripts/hud_controller.gd",
      ],
      work="Dich chuan 100% VI/EN toan bo thoai goi dien xac minh, phieu khach, checklist, huong dan FTUE Anh Tuan, goi y khi ket va thong bao khung gio + chay test tu dong kiem tra 0 hardcoded string & 100% parity VI/EN.",
      criteria=[
          C("Full VI/EN Localization Sweep #2 Audit PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p14_localization_sweep2.gd"], name="test_p14_07_loc", expect="PASS:")),
      ]),

    T("T-P14-08", "Live Vulkan Verification (sheet_P14.png) & Playtest ZIP", "P14", 8, "M",
      deps=["T-P14-07"],
      new=[
          "tools/capture_p14_live.gd",
      ],
      owns=[
          "export_presets.cfg",
      ],
      work="Chup Live Vulkan sheet_P14.png kiem chung phieu khach, manh moi 4 kenh TV, goi dien xac minh (ca VI & EN), chay QA Quality Gate va cap nhat Playtest ZIP.",
      criteria=[
          C("Live Full Quality Gate PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tools/qa_quality_gate.gd", "-Live", "-TimeoutSec", "90"], name="qa_p14_final", expect="ALL_QUALITY_GATES_PASS")),
      ]),

    gate_task("P14", 9, "Verification Depth, Hourly Escalation, Intensity Director & Full VI/EN Localization Sweep #2 PASS — Bill duyet!"),
]
