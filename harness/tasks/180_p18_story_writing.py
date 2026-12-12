"""Phase P18: Story Bible & Writing Pass (VI first, then native EN) - consistent voices, 3-layer evidence, NPC display names, UI terminology, Bill The Dev Studio credits."""
from dsl import T, C, cmd, gate_task

PHASE = {
    "key": "P18",
    "order": 18,
    "name": "Story Bible & Writing Pass (VI Rewrite + Native EN Edit)",
    "goal": "Viet lai toan bo cau chu sau khi logic da on dinh: (1) Story Bible chot timeline 1997-1998, Tuan bo chay, moi NPC biet gi/giong noi; (2) Ten NPC hien thi ngan gon, bo tu lech thoi dai; (3) Viet lai thoai NPC + doc thoai nhan vat chinh theo duong cong cam xuc, chui the nhe toi da 1-2 cho; (4) 12 vat chung tach 3 lop (mo ta / chu tren vat / suy nghi); (5) Viet lai 6 ending va nhat ky; (6) Ban EN native giu dung thong tin; (7) Chuan hoa UI/thuat ngu + credits Bill The Dev Studio.",
    "gate": "Full regression P18 + Story Bible compliance + VI/EN meaning parity + Live Vulkan PASS - Bill doc va duyet van phong!",
    "armed": True,
}

TASKS = [
    T("T-P18-01", "Story Bible (Timeline 1997-1998, Tuan Fled, NPC Knowledge & Voice, Glossary)", "P18", 1, "M",
      deps=["T-P17-08"],
      new=[
          "docs/STORY_BIBLE.md",
          "tools/check_story_bible.py",
      ],
      owns=[],
      work="Soan docs/STORY_BIBLE.md: timeline chuan (dem 13/11/1997 ngap ham B1, tram ham, ca truc 13-14/11/1998 la gio dau), Tuan bo chay vi so (khong bi bat), moi NPC biet gi / khong biet gi / giong noi, duong cong cam xuc nhan vat chinh theo gio, bang thuat ngu cam/nen dung (shipper, gymer, NDA, moktak...), quy tac chui the nhe. tools/check_story_bible.py kiem tra du cac muc bat buoc.",
      criteria=[
          C("Story Bible Required Sections Check PASS",
            cmd(["python", "tools/check_story_bible.py", "docs/STORY_BIBLE.md"], name="check_p18_01_bible", expect="BIBLE_OK")),
      ]),

    T("T-P18-02", "NPC Display Names + Anachronism Cleanup (Gymer, Shipper, NDA, Shaker...)", "P18", 2, "S",
      deps=["T-P18-01"],
      new=[
          "tests/test_p18_names_terms.gd",
      ],
      owns=[
          "data/npc_catalog.gd",
          "data/loc_data.gd",
          "data/loc_story_data.gd",
          "data/evidence_catalog.gd",
          "scripts/visual_voice_box.gd",
      ],
      work="Ten hien thi tren hop thoai la ten nguoi that (Hoang, Hau, Chu Tu, Minh, Nam, Tuan); id noi bo giu nguyen. Thay tu lech thoi dai theo bible (gymer, shipper, NDA, shaker, Main Menu...) o ca VI va EN. Test quet danh sach tu cam.",
      criteria=[
          C("Names & Banned Terms Scan PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p18_names_terms.gd"], name="test_p18_02_names", expect="PASS:")),
          C("Regression P3 Deduction PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p3_deduction.gd"], name="test_p18_02_p3", expect="PASS:")),
      ]),

    T("T-P18-03", "Rewrite NPC Dialogue VI (Per-Character Voice, Natural Colloquial)", "P18", 3, "L",
      deps=["T-P18-02"],
      new=[
          "tests/test_p18_npc_dialogue.gd",
      ],
      owns=[
          "data/npc_catalog.gd",
          "data/loc_story_data.gd",
          "data/loc_data.gd",
          "tests/test_p3_deduction.gd",
      ],
      work="Viet lai thoai cua tung NPC theo bible: Di Nam me tin nghe don, Chu Tu binh dan, Chi Lan co cam xuc ca nhan, Hoang vo tu, Hau nhanh nhen, Minh nhut nhat, Nam to mo. Rut menh de ky thuat khoi mieng NPC (de o so tay/ghi chu Tuan). Cau POST_OPEN/DOOR_THANK dong deu van phong. Moi bien the giu nguyen thong tin gameplay (so phong, bang chung).",
      criteria=[
          C("NPC Dialogue Voice & Gameplay Info Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p18_npc_dialogue.gd"], name="test_p18_03_dlg", expect="PASS:")),
          C("Regression P3 Deduction PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p3_deduction.gd"], name="test_p18_03_p3", expect="PASS:")),
      ]),

    T("T-P18-04", "Rewrite Protagonist Monologue & Jumpscare Reactions (Emotional Arc, Mild Swearing 1-2 Peaks)", "P18", 4, "M",
      deps=["T-P18-03"],
      new=[
          "tests/test_p18_protagonist_voice.gd",
      ],
      owns=[
          "data/loc_data.gd",
          "data/loc_story_data.gd",
          "scripts/jumpscare_director.gd",
          "scripts/drowned_stalker.gd",
          "scripts/event_director.gd",
      ],
      work="Doc thoai nhan vat chinh ngan, phan ung ban nang, khong giai thich co che/quai vat; thay doi theo duong cong chu quan -> nghi ngo -> bat an -> kinh hoang -> kiet suc. Chui the nhe (vd: Chet me...) toi da 1-2 cho o cu hu dinh. Khong dung 'ke gia/mimic/drowned/DP1/DP2' trong loi nhan vat.",
      criteria=[
          C("Protagonist Voice Rules Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p18_protagonist_voice.gd"], name="test_p18_04_voice", expect="PASS:")),
          C("Regression P9 Jumpscare V2 PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p9_jumpscare_v2.gd"], name="test_p18_04_p9", expect="PASS:")),
      ]),

    T("T-P18-05", "Evidence in 3 Layers (Description / Text on Object / Character Thought) for All 12 Items", "P18", 5, "M",
      deps=["T-P18-04"],
      new=[
          "tests/test_p18_evidence_layers.gd",
      ],
      owns=[
          "data/evidence_catalog.gd",
          "scripts/evidence_inspector_3d.gd",
          "scripts/evidence_archive_overlay.gd",
          "tests/test_p9_evidence_collection.gd",
      ],
      work="Moi vat chung co 3 truong VI+EN: mo ta vat (nhin thay gi), chu ghi tren vat (khop texture), suy nghi nhan vat (de nguoi choi tu noi cac manh moi). Bo giong ke chuyen toan tri; khong khang dinh dieu vat chung khong chung minh duoc. Inspector hien lan luot.",
      criteria=[
          C("Evidence 3-Layer Fields Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p18_evidence_layers.gd"], name="test_p18_05_ev", expect="PASS:")),
          C("Regression P9 Evidence Collection PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p9_evidence_collection.gd"], name="test_p18_05_p9", expect="PASS:")),
      ]),

    T("T-P18-06", "Rewrite 6 Endings + Logbook/Lore (Coherent With Honest Ending Logic)", "P18", 6, "L",
      deps=["T-P18-05"],
      new=[
          "tests/test_p18_endings_writing.gd",
      ],
      owns=[
          "data/loc_story_data.gd",
          "data/loc_data.gd",
          "scripts/note_overlay.gd",
          "tests/test_p10_endings_2page.gd",
      ],
      work="Viet lai 6 ending (trang 1 ke chuyen, trang 2 ket qua) va nhat ky/lore theo bible va logic ending cua P17: khong noi nguoi choi 'quyet dinh' dieu game khong cho chon; ending 1C day du chi khi co EV_12. Khong suy dien qua nhung gi vat chung chung minh.",
      criteria=[
          C("Endings Writing Rules Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p18_endings_writing.gd"], name="test_p18_06_end", expect="PASS:")),
          C("Regression P17 Honest Endings PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p17_endings_honest.gd"], name="test_p18_06_p17", expect="PASS:")),
      ]),

    T("T-P18-07", "Native EN Edit + VI/EN Meaning Parity (Moktak, Blood Moon, Case Reopened, ...)", "P18", 7, "L",
      deps=["T-P18-06"],
      new=[
          "tests/test_p18_meaning_parity.gd",
          "docs/LOC_GLOSSARY.md",
      ],
      owns=[
          "data/loc_data.gd",
          "data/loc_story_data.gd",
          "data/npc_catalog.gd",
          "data/evidence_catalog.gd",
      ],
      work="Doc lai toan bo EN theo giong ban xu (khong dich tung chu): giu dung su that (ve que gio con, rong... , phong cach am, khoi to vs mo lai, den hinh CRT no), bo moktak/Blood Moon sai nghia, thong nhat thuat ngu vat pham (iced tea / thermos). docs/LOC_GLOSSARY.md liet ke cap thuat ngu VI-EN co dinh; test doi chieu cac cap do.",
      criteria=[
          C("VI/EN Meaning Parity & Glossary Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p18_meaning_parity.gd"], name="test_p18_07_parity", expect="PASS:")),
          C("Regression P13 Localization Sweep PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p13_localization_sweep1.gd"], name="test_p18_07_p13", expect="PASS:")),
      ]),

    T("T-P18-08", "UI Terminology, Sentence-Case VI Prompts & Credits (Bill The Dev Studio)", "P18", 8, "S",
      deps=["T-P18-07"],
      new=[
          "tests/test_p18_ui_terms_credits.gd",
      ],
      owns=[
          "data/loc_data.gd",
          "scripts/main_menu.gd",
          "scripts/diegetic_desk.gd",
          "tests/test_p11_rebrand_credits.gd",
      ],
      work="Doi Title Case tieng Viet thanh viet hoa dau cau; chuan hoa thuat ngu settings (Dong bo doc, Gioi han FPS, Am luong jumpscare...), prompt (Nhin qua mat than, Kiem tra camera, Thap nhang). Credits chinh: 'Bill The Dev Studio' + link billthedevstudio.com, bo phan ky thuat engine khoi man chinh nhung giu muc attribution rieng.",
      criteria=[
          C("UI Terms & Credits Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p18_ui_terms_credits.gd"], name="test_p18_08_ui", expect="PASS:")),
          C("Regression P11 Rebrand Credits PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p11_rebrand_credits.gd"], name="test_p18_08_p11", expect="PASS:")),
      ]),

    T("T-P18-09", "Live Vulkan Verification (sheet_P18.png VI+EN) ", "P18", 9, "S",
      deps=["T-P18-08"],
      new=[
          "tools/capture_p18_live.gd",
      ],
      owns=[
          "export_presets.cfg",
      ],
      work="Chup sheet_P18.png scale thap: thoai cua cua tung NPC (VI va EN), so truc Loi khai, vat chung 3 lop, ending 1C day du / mot phan, credits Bill The Dev Studio.",
      criteria=[
          C("Live Full Quality Gate PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tools/qa_quality_gate.gd", "-Live", "-TimeoutSec", "90"], name="qa_p18_final", expect="ALL_QUALITY_GATES_PASS")),
      ]),

    gate_task("P18", 10, "Story Bible & Writing Pass (VI Rewrite + Native EN Edit) PASS - Bill doc va duyet van phong!"),
]
