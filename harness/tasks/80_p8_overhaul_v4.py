"""Phase P8: Artist WYSIWYG, Real WAV Horror Audio, Incense-Sealed Puddle Drowned, 12 Random Jumpscares, 6-Hour Basement B1 Story, 3 Difficulty Curves, VI/EN Localization & Unified 1998 Retro Hand-Sketched UI/Intro/Endings."""
from dsl import T, C, cmd, gate_task

PHASE = {
    "key": "P8",
    "order": 8,
    "name": "Complete v4.0 Overhaul: Artist WYSIWYG, Real Horror Audio, Incense-Sealed Puddle, 12 Random Jumpscares, 6-Hr Story, Difficulty, VI/EN & Retro Sketch UI/Intro",
    "goal": "Hoan thien phien ban v4.0 toan dien: (1) Artist WYSIWYG Editor Night Environment & @tool PSX Tint Preview + Song ngu Live VI/EN + 3 Do Kho (Easy/Normal/Hard) voi Sawtooth Tension Curve; (2) Pipeline am thanh WAV that tu SpellTech Cache/Drive + CC0 & bo tron 3 lop lech pha + random pitch; (3) Tai thiet ke The Drowned thanh Vung Nuoc Den Phong An Nhang DP2 (DP2 ON = an toan 100%, DP2 OFF = troi toc/tay Layer 1 & nuoc bo khe cua); (4) 12 Bien The Jumpscare Shuffle-Deck khong lap lai + Do tre tam ly False Relief; (5) Kich ban 6 Hoi Dem Ngap Ham Lo C 1998 + True Ending 1C + Retro VHS/Typewriter/Red-Stamp Endings; (6) Dong bo 100% Retro Hand-Sketched UI 6-FPS (MainMenu, Settings, Pause, HUD, VoiceBox, Giay Ghi Chu Rach); (7) 3-Shot Slow-Burn 3D Cold Open Cutscene hoa thang vao ghe 12:00 AM.",
    "gate": "Full regression P1..P8 + Multimodal Sheet/Clip/Audio Waveforms P8 100% PASS — Bill choi thu va duyet!",
    "armed": True,
}

TASKS = [
    T("T-P8-01", "Artist WYSIWYG Editor Preview, Live VI/EN Localization Core & 3-Tier Difficulty Curve", "P8", 1, "M",
      deps=["T-P7-05"],
      new=[
          "environments/night_psx_env.tres",
          "tools/gltf_clean_lights_import.gd",
          "scripts/editor_night_preview.gd",
          "autoload/Loc.gd",
          "data/loc_data.gd",
          "data/loc_story_data.gd",
          "tests/test_p8_loc_diff.gd",
      ],
      owns=[
          "autoload/EventBus.gd",
          "autoload/GameState.gd",
          "data/shift_config.gd",
          "scripts/psx_material_applier.gd",
          "scripts/defense_manager.gd",
          "scripts/radar_controller.gd",
          "scripts/event_director.gd",
          "scripts/social_deduction.gd",
          "scenes/apartment_shift.tscn",
          "scenes/prefabs/npc_actor.tscn",
          "scripts/npc_actor.gd",
      ],
      work="Thiet lap night_psx_env.tres lam default_environment toan project + EditorScenePostImport & @tool EditorNightPreview de Artist mo 3D Editor thay dung anh sang dem va mau trang phuc NPC 1:1 (ghi spec SubViewport Preview vao DOGFOOD_LOG.md cho Godot Remaster); xay dung autoload/Loc.gd + kho song ngu VI/EN live hot-swap; trien khai 3 muc Do Kho (Easy/Ca Thu Viec, Normal/Ca Tieu Chuan, Hard/Ca Dem Ram) va duong cong nhip tho Sawtooth Hourly Tension Curve.",
      criteria=[
          C("Test Artist WYSIWYG, VI/EN Localization & 3 Difficulty Curves PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p8_loc_diff.gd"], name="test_p8_01_loc_diff", expect="PASS:")),
          C("Regression P2 GameState & Defense PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p2_gamestate.gd"], name="test_p8_01_gs", expect="PASS:")),
      ]),

    T("T-P8-02", "Real WAV Horror Audio Pipeline (SpellTech Cache + Drive + CC0) & 3D Pitch/Layer Randomizer", "P8", 2, "M",
      deps=["T-P8-01"],
      new=[
          "tools/build_real_horror_audio.py",
          "assets/audio/**",
          "tests/test_p8_real_audio.gd",
      ],
      owns=[
          "autoload/AudioSynth.gd",
          "tools/verify_audio.py",
      ],
      work="Keo va trich xuat WAV that tu 3 goi SpellTech Cache (Tension Ambient, RPG3 Dark/Electric/Water/Monster, FPS Engine Foley) + goi Drive (Gore Simulator / Battle Sound) ket hop stinger/door creak CC0, chuan hoa 22050Hz 16-bit clean peak <= 0.96 vao assets/audio/; nang cap AudioSynth ho tro play_sfx_varied (random pitch + filter) va play_layered_jumpscare (3 lop Sub-Bass + Crunch + Shriek lech pha ngau nhien) + user_scare_vol rieng.",
      criteria=[
          C("Real Horror Audio & Pitch/Layer Variator Unit Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p8_real_audio.gd"], name="test_p8_02_audio", expect="PASS:")),
          C("Mathematical Audio Verification & Waveform Audit PASS",
            cmd(["python", "tools/verify_audio.py", "assets/audio"], name="verify_p8_wavs", expect="AUDIO_ALL_PASS")),
      ]),

    T("T-P8-03", "Incense-Sealed Rising Black Puddle Redesign for The Drowned (DP2 Seal + 2-Stage Escalation)", "P8", 3, "M",
      deps=["T-P8-02"],
      new=[
          "tests/test_p8_incense_puddle.gd",
      ],
      owns=[
          "scripts/drowned_stalker.gd",
          "scripts/defense_manager.gd",
          "scripts/player_controller.gd",
          "scripts/diegetic_desk.gd",
          "scenes/apartment_shift.tscn",
      ],
      work="Tai thiet ke tuong tac The Drowned gan chat voi Bat Huong DP2: bao vang som truoc khi tat nhang; khi DP2 ON phong an giu chat 100% khong quay ray; khi DP2 OFF troi Vung Nuoc Den Sui Bot + Mai Toc & Doi Tay Co Thuy huu hinh Layer 1 tren hanh lang (roi Den Pin [F] truc tiep hoac qua Guong Cau Loi ep lan xuong gach 8..16s mo duong di cham nhang); bo mac > 20s nuoc den ri bo vao khe cua sat phong truc; cham lai DP2 xoa sach bay nuoc.",
      criteria=[
          C("Incense-Sealed Rising Puddle & Door Seep Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p8_incense_puddle.gd"], name="test_p8_03_puddle", expect="PASS:")),
          C("Backwards Regression P3 Drowned & P7 Mirror Bounce PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p7_playtest_polish.gd"], name="test_p8_03_p7reg", expect="PASS:")),
      ]),

    T("T-P8-04", "12-Variant Shuffle-Deck Jumpscares, False-Relief Delay, Under-Chin Uplight & FOV Crunch", "P8", 4, "M",
      deps=["T-P8-03"],
      new=[
          "tests/test_p8_random_jumpscares.gd",
      ],
      owns=[
          "scripts/jumpscare_director.gd",
          "scripts/door_controller.gd",
          "autoload/GameState.gd",
          "scenes/apartment_shift.tscn",
      ],
      work="Xay dung bo bai rut khong lap lai (Shuffle-Deck) 12 bien the Jumpscare khac nhau (Mimic: Uncanny Walk-In, False-Relief Empty Hallway Turnaround, Peephole Smash, Under-Desk Ambush; Glitch: Ceiling Drop, CRT Screen Reach, Fake Blackout; ShrineKeeper: 3-Strobe Teleport, Iron Door Pry, Blindside Snap; Sleeper/Drowned variants); ap dung Under-Chin Horror Uplight, FOV Crunch 72->45 deg va Vacuum Silence Drop + 3-Layer Pitch-Varied Scream.",
      criteria=[
          C("12-Variant Non-Repeating Deck & False-Relief Delay Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p8_random_jumpscares.gd"], name="test_p8_04_scares", expect="PASS:")),
          C("Regression P6 Scares & Audio PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p6_scares_audio.gd"], name="test_p8_04_p6reg", expect="PASS:")),
      ]),

    T("T-P8-05", "6-Hour Basement B1 Narrative Overhaul, True Ending 1C & 1998 Retro VHS/Typewriter Endings", "P8", 5, "M",
      deps=["T-P8-04"],
      new=[
          "tests/test_p8_narrative_endings.gd",
      ],
      owns=[
          "scripts/ftue_phone.gd",
          "data/npc_catalog.gd",
          "data/npc_profile.gd",
          "data/loc_story_data.gd",
          "data/loc_data.gd",
          "scripts/event_director.gd",
          "scripts/social_deduction.gd",
          "scripts/door_controller.gd",
          "scripts/ending_screen.gd",
          "scenes/ui/ending_screen.tscn",
          "scenes/apartment_shift.tscn",
      ],
      work="Trien khai kich ban 6 Hoi 'Dem Ngap Ham Lo C 13/11/1998' song ngu VI/EN: thoai hau kiem mo khoa bi mat cua 7 cu dan that, cuoc goi bay giong Anh Tuan nghet nuoc luc 2:15 AM, phat song kenh am CH-0 HAM B1 [-13.4 MHz] luc 3:33 AM, Bien Ban Dinh Bun sau 4:00 AM va True Ending 1C (Khui Nap Be Tong Ham B1); dap lam lai toan bo EndingScreen sang phong cach Bang VHS + May Danh Chu Go Cham + Giay Bien Ban Cu Dong Moc Do nghieng -11 do + chu chon khoanh but do 6-FPS.",
      criteria=[
          C("6-Hour Narrative, Lore Drops, True Ending 1C & Retro Ending UI Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p8_narrative_endings.gd"], name="test_p8_05_story", expect="PASS:")),
          C("Regression P3 Social Deduction PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p3_deduction.gd"], name="test_p8_05_p3reg", expect="PASS:")),
      ]),

    T("T-P8-06", "Unified 1998 Retro Hand-Sketched UI Suite (Main Menu, Settings, Pause, HUD, VoiceBox & Torn Paper)", "P8", 6, "L",
      deps=["T-P8-05"],
      new=[
          "assets/fonts/consolab.ttf",
          "assets/fonts/retro_typewriter.tres",
          "scripts/sketch_ui.gd",
          "tests/test_p8_retro_ui.gd",
      ],
      owns=[
          "scenes/main_menu.tscn",
          "scripts/main_menu.gd",
          "scenes/ui/pause_menu.tscn",
          "scripts/pause_menu.gd",
          "scenes/ui/hud.tscn",
          "scripts/hud_controller.gd",
          "scripts/visual_voice_box.gd",
          "scenes/ui/note_overlay.tscn",
          "scripts/note_overlay.gd",
          "scripts/wristwatch_overlay.gd",
          "data/loc_data.gd",
      ],
      work="Chuyen font UI sang Crisp 1-Bit Retro Typewriter full dau Tieng Viet (tat antialiasing muot Windows 11); viet SketchUi ve net phan/but bi rung 6-FPS va thanh keo gach so tay (/////|---); thiet ke lai MainMenu & PauseMenu thuan chu retro + Settings day du (Master Vol, Jumpscare Vol, Mouse Sens, Gamma, Shake, Language VI/EN) + Chon Do Kho; xoa hop PanelContainer hien dai tren VisualVoiceBox (phu de PS1/VHS vien den + vet muc mo); ve giay ke ngang 1998 o tra mep rach + tab Nhat Ky Ham B1 tren NoteOverlay (xoa nut Button Godot); ve tam ngam/vong giu bang phan tay tren HUD.",
      criteria=[
          C("Unified Retro Hand-Sketched Menu, Settings, VoiceBox & Torn Paper Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p8_retro_ui.gd"], name="test_p8_06_ui", expect="PASS:")),
          C("Regression P6 UI & VisualVoiceBox PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p6_ui_voice.gd"], name="test_p8_06_p6ui", expect="PASS:")),
      ]),

    T("T-P8-07", "3-Shot Slow-Burn 3D Cold Open Cutscene Seamless Into 12:00 AM Shift", "P8", 7, "M",
      deps=["T-P8-06"],
      new=[
          "scripts/cold_open_director.gd",
          "tests/test_p8_cold_open.gd",
      ],
      owns=[
          "scenes/apartment_shift.tscn",
          "scripts/player_controller.gd",
          "scripts/hud_controller.gd",
          "data/loc_data.gd",
      ],
      work="Dung canh mo dau 3D chieu cham ~21s khi bam Play tu Menu (Shot 1: Cong Sat Mua Dem CH-1; Shot 2: Nap Be Tong Ham B1 & Ba Nen Nhang Do Duoi Gam Cau Thang DP2; Shot 3: Camera luot qua nguong cua sat phong truc hoa muot 0 vet cat vao doi mat ngoi ghe bao ve dung 12:00 AM khi chuong dien thoai reo), kem phu de may danh chu cham song ngu VI/EN va ho tro giu [SPACE] de bo qua.",
      criteria=[
          C("3-Shot Slow-Burn Cold Open & Skip Transition Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p8_cold_open.gd"], name="test_p8_07_intro", expect="PASS:")),
      ]),

    T("T-P8-08", "Phase 8 Comprehensive E2E Verification, Multimodal Contact Sheet, Clip & Full P1..P8 Audit", "P8", 8, "M",
      deps=["T-P8-07"],
      new=[
          "tests/test_p8_overhaul_e2e.gd",
          "tools/capture_p8_overhaul.gd",
      ],
      owns=[
          "tools/qa_quality_gate.gd",
          "tools/record_clip.gd",
          "scripts/main_menu.gd",
          "scripts/ending_screen.gd",
          "scenes/apartment_shift.tscn",
      ],
      work="Viet bo test E2E tong hop test_p8_overhaul_e2e.gd; chup Contact Sheet 9 o qa_artifacts/sheet_P8_OVERHAUL.png (Retro Sketch Menu, Sketch Settings, EN Locale Live, Slow-Burn Intro, Torn Lined Note & Diary, Incense-Sealed Rising Puddle, Under-Chin Random Jumpscare, CH-0 Basement Broadcast, Retro Red-Stamp VHS Ending) + quay clip qa_artifacts/clip_P8.mp4 & filmstrip_P8.png + soi truc quan bang read_file + chay full audit P1..P8 xanh 100%.",
      criteria=[
          C("Phase 8 Complete Overhaul E2E Suite PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p8_overhaul_e2e.gd"], name="test_p8_08_e2e", expect="PASS:")),
          C("Live E2E Autoplay & Endings Regression PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p4_e2e_autoplay.gd", "-Live", "-TimeoutSec", "90"], name="test_p8_08_p4e2e", expect="E2E_ALL_PASS")),
          C("Full V4 Map/CCTV/NPC Quality Gate PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tools/qa_quality_gate.gd", "-Live", "-TimeoutSec", "90"], name="qa_p8_final", expect="ALL_QUALITY_GATES_PASS")),
      ]),

    T("T-P8-09", "Distinct Slab-Serif Horror Title Font on MainMenu & Self-Explanatory Discipline Logbook on NoteOverlay", "P8", 9, "S",
      deps=["T-P8-08"],
      new=[
          "assets/fonts/horror_title_typewriter.ttf",
      ],
      owns=[
          "scripts/sketch_ui.gd",
          "scripts/main_menu.gd",
          "scenes/main_menu.tscn",
          "scripts/note_overlay.gd",
          "tests/test_p8_retro_ui.gd",
          "tools/capture_p8_overhaul.gd",
      ],
      work="Tach rieng font tieu de TỌA ĐỘ ÂM / NEGATIVE COORDINATE tren MainMenu sang font slab-serif may danh chu ho so dieu tra co dien (AmericanTypewriter-Semibold full dau Tieng Viet) kem bong do VHS & gach doi but do rieng biet; viet lai phan Ky Luat Ca Truc tren NoteOverlay ro nghia 100% (bo chu [ SẠCH ] kho hieu, ghi ro Muc Ky Luat Ca Truc 0/3 lan bi cu dan phan anh — du 3 loi bi sa thai, kem o danh dau ro rang va thanh ngan Nhat Ky Ham B1).",
      criteria=[
          C("Distinct MainMenu Title Font & Clarified NoteOverlay Discipline Logbook Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p8_retro_ui.gd"], name="test_p8_09_ui", expect="PASS:")),
          C("Regression P6 UI & NoteOverlay PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p6_ui_voice.gd"], name="test_p8_09_p6ui", expect="PASS:")),
      ]),

    gate_task("P8", 10, "Full regression P1..P8 + Retro Sketch UI/Intro/Endings + Real Horror Audio + Incense Puddle + 6-Hr Story 100% PASS — Bill choi thu va duyet!"),
]
