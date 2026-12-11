"""Phase P9: 3D Spatial Audio Fix, Slow-Burn Pacing & 3-Layer Onboarding, 12 Randomized Evidence Collection & Agency-Driven 3-Beat Gaze-Triggered Jumpscares."""
from dsl import T, C, cmd, gate_task

PHASE = {
    "key": "P9",
    "order": 9,
    "name": "Master Horror Polish: 3D Audio Fix, Slow-Burn Pacing, 3-Layer Onboarding, 12 Evidence Collection & Gaze-Triggered Jumpscares",
    "goal": "Nang tam trai nghiem choi that len chuan game kinh di indie dinh cao: (1) Bat 3D Audio Listener tren SubViewport + go Triple-Attenuation + nen am Menu; (2) Gian nhip Slow-Burn + giam toc thoi gian khi doc giay (0.20x/0.0x) + ghim loi khai o Lo Cua + Bo Huong Dan 3 Lop (Cam Nang 4 O dan tuong [E]/[H]/Menu + 4 Buoc Dau Ca khoa an toan + Doc thoai lan dau); (3) He thong 12 Vat Chung ngau nhien moi ca truc co phan quang den pin PS1 & Tu Ho So Suu Tap vinh vien [X/12]; (4) Dai tu Jumpscare theo ngu phap 3 nhip Gaze-Triggered (nguoi choi tu quay mat cham quai -> 0.26s khoa mat sach -> cu vo vat ly 60-FPS -> VHS Smash-Cut) + 4 pha Am Anh Can Ke (Near-Miss).",
    "gate": "Full regression P1..P9 + Multimodal Contact Sheet P9 & Clip P9 100% PASS — Bill choi thu va duyet!",
    "armed": True,
}

TASKS = [
    T("T-P9-01", "3D Spatial Audio Listener Fix, Rebalanced Horror Gain Staging & MainMenu Ambient Bed", "P9", 1, "S",
      deps=["T-P8-09"],
      new=[
          "tests/test_p9_audio_spatial.gd",
      ],
      owns=[
          "default_bus_layout.tres",
          "autoload/AudioSynth.gd",
          "scripts/visual_voice_box.gd",
          "scripts/main_menu.gd",
          "scenes/apartment_shift.tscn",
      ],
      work="Bat audio_listener_enable_3d = true cho SubViewport trong apartment_shift.tscn de khoi phuc 100% am thanh khong gian 3D (go cua, sap cau dao, nuoc sui bot, buoc chan uot); can bang lai gain tren default_bus_layout.tres va CLIP_DEFAULT_DB de xoa bo Triple-Attenuation (-49..-57 dBFS -> -16..-22 dBFS ambient & -8..-14 dBFS SFX); them start_menu_ambient() cho MainMenu.",
      criteria=[
          C("3D Spatial Audio Listener & Rebalanced Gain Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p9_audio_spatial.gd"], name="test_p9_01_audio", expect="PASS:")),
          C("Regression P8 Real WAV Audio PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p8_real_audio.gd"], name="test_p9_01_p8aud", expect="PASS:")),
      ]),

    T("T-P9-02", "Slow-Burn Pacing Overhaul, Reading Focus Time-Dilation, Pinned Peephole Claim & 3-Layer Diegetic Onboarding", "P9", 2, "M",
      deps=["T-P9-01"],
      new=[
          "tests/test_p9_pacing_onboarding.gd",
      ],
      owns=[
          "data/shift_config.gd",
          "autoload/GameState.gd",
          "scripts/defense_manager.gd",
          "scripts/event_director.gd",
          "scripts/door_controller.gd",
          "scripts/ftue_phone.gd",
          "scripts/visual_voice_box.gd",
          "scripts/note_overlay.gd",
          "scripts/hud_controller.gd",
          "scripts/main_menu.gd",
          "scenes/main_menu.tscn",
          "scripts/pause_menu.gd",
          "scenes/ui/pause_menu.tscn",
          "scenes/apartment_shift.tscn",
          "data/loc_data.gd",
      ],
      work="Gian nhip Slow-Burn (ca 750s, khoang tho 22s, khach cho 55s/72s, ben DP 110..145s, giu chu phu de +45%); them giam toc thoi gian khi doc giay (0.20x doc Note/Diary, 0.0x doc Cam Nang); ghim lai loi khai khach ngay tai Lo Nhin Trom; trien khai Bo Huong Dan 3 Lop (Trang 3 Cam Nang 4 O mo tu Bang Go [E] / phim [H] / Menu / Pause + 4 buoc ban giao dau ca khoa an toan & nhac cam Den Pin + doc thoai goi y dung lan dau gap nguy hiem).",
      criteria=[
          C("Slow-Burn Pacing, Reading Time-Dilation & 3-Layer Onboarding Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p9_pacing_onboarding.gd"], name="test_p9_02_pace", expect="PASS:")),
          C("Regression P8 Retro UI & P6 UI Voice PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p8_retro_ui.gd"], name="test_p9_02_p8ui", expect="PASS:")),
      ]),

    T("T-P9-03", "12-Item Randomized Per-Shift Evidence System & Persistent Collection Archive (Ho So Vat Chung [X/12])", "P9", 3, "M",
      deps=["T-P9-02"],
      new=[
          "data/evidence_catalog.gd",
          "scripts/evidence_manager.gd",
          "scripts/evidence_archive_overlay.gd",
          "tests/test_p9_evidence_collection.gd",
      ],
      owns=[
          "autoload/EventBus.gd",
          "autoload/GameState.gd",
          "scripts/note_overlay.gd",
          "scripts/main_menu.gd",
          "scenes/main_menu.tscn",
          "scenes/apartment_shift.tscn",
          "data/loc_data.gd",
      ],
      work="Xay dung kho 12 Vat Chung doc ban song ngu VI/EN ke tron bi kich ngap ham B1 13/11/1997; moi ca truc rut ngau nhien 4-5 vat chung (uu tien mon chua co) dat vao 10 diem giau ngoai map co anh phan quang duoi Den Pin [F]; nhat [E] mo trang soi vat chung (giam toc doc 0.20x), luu vinh vien vao user://toadoam_save.cfg va hien Tu Ho So Vat Chung [X/12] ngay tren Main Menu & trong So Truc.",
      criteria=[
          C("12-Item Randomized Evidence Spawns & Persistent Archive Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p9_evidence_collection.gd"], name="test_p9_03_ev", expect="PASS:")),
          C("Regression P8 Narrative & True Ending 1C PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p8_narrative_endings.gd"], name="test_p9_03_p8story", expect="PASS:")),
      ]),

    T("T-P9-04", "Agency-Driven 3-Beat Gaze-Triggered Jumpscares, 60-FPS Physical Lunge, 4 Near-Miss Stalkings & P9 Multimodal QA", "P9", 4, "L",
      deps=["T-P9-03"],
      new=[
          "tests/test_p9_jumpscare_v2.gd",
          "tools/capture_p9_master.gd",
      ],
      owns=[
          "scripts/jumpscare_director.gd",
          "scripts/event_director.gd",
          "scripts/player_controller.gd",
          "scripts/evidence_archive_overlay.gd",
          "scenes/apartment_shift.tscn",
          "tools/record_clip.gd",
      ],
      work="Dai tu JumpscareDirector sang ngu phap kinh di 3 nhip: (1) Moi giac quan 3D khi nguoi choi van tu dieu khien; (2) Gaze-Trigger tia nhin cham mat quai (hoac be vai sau 3.0s) -> 0.26s khoa mat Eye-to-Eye sach 0% mau che; (3) Cu vo vat ly 60-FPS thang truc camera -> cat den VHS Smash-Cut; bo sung 4 pha Am Anh Can Ke (Near-Miss: Con mat lo cua, Bong nga ba den pin, Bong guong Binh Nuoc, Thi tham sau vat chung); chup sheet_P9_MASTER.png + quay clip_P9.mp4 & filmstrip_P9.png + soi truc quan bang read_file.",
      criteria=[
          C("Agency-Driven 3-Beat Gaze-Triggered Jumpscare & Near-Miss Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p9_jumpscare_v2.gd"], name="test_p9_04_js2", expect="PASS:")),
          C("Regression P8 Random Jumpscares & P8 E2E PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p8_overhaul_e2e.gd"], name="test_p9_04_p8e2e", expect="PASS:")),
          C("Live Full V4 Map/CCTV/NPC Quality Gate PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tools/qa_quality_gate.gd", "-Live", "-TimeoutSec", "90"], name="qa_p9_final", expect="ALL_QUALITY_GATES_PASS")),
      ]),

    T("T-P9-05", "Interactive Haunted MainMenu: Subtle Mouse Parallax, Ceiling Crawler, Red-Flicker Eyeless Face & Doorway Peek", "P9", 5, "S",
      deps=["T-P9-04"],
      new=[
          "tests/test_p9_menu_hauntings.gd",
          "tools/capture_p9_menu_haunt.gd",
      ],
      owns=[
          "scripts/main_menu.gd",
          "scenes/main_menu.tscn",
          "assets/models_v4/props/saferoom/**",
      ],
      work="Nang cap MainMenu tro nen song dong & am anh tinh te (khong jumpscare/khong het): them Mouse Parallax nhe cho MenuCam; them 3 su kien ma luot qua khi o menu lau (bong Crawler du tran nha bo ngang qua bong toi; den tuyp nhay do 0.22s lo guong mat khong mat nhin thang ong kinh roi bien mat; bong Co Thuy lap lo mep cua xa); kiem chung unit test & chup Contact Sheet 4 khung qa_artifacts/sheet_P9_MENU_HAUNT.png.",
      criteria=[
          C("Interactive Haunted MainMenu Unit Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p9_menu_hauntings.gd"], name="test_p9_05_menu", expect="PASS:")),
          C("Regression P8 Retro UI PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p8_retro_ui.gd"], name="test_p9_05_p8ui", expect="PASS:")),
      ]),

    T("T-P9-06", "Universal 3D Inverted-Hull Hover Outline Shader on All Interactable Objects", "P9", 6, "S",
      deps=["T-P9-05"],
      new=[
          "shaders/hover_outline.gdshader",
          "tests/test_p9_hover_outline.gd",
          "tools/capture_p9_hover.gd",
      ],
      owns=[
          "scripts/interactable.gd",
          "scripts/player_controller.gd",
          "assets/models_v4/props/saferoom/**",
      ],
      work="Viet shader PSX inverted-hull shaders/hover_outline.gdshader (unshaded, cull_front, vien vang am nhip 6-FPS) gan qua material_overlay; tich hop set_hovered() & auto-resolver trong Interactable va noi voi PlayerController._process_interaction() de moi vat the tuong tac (NotePaper, Logbook, Phich Tra, Dien Thoai, Den Pin, Cau Dao, Bat Huong, Vat Chung, Cua Sat...) deu sang vien 3D ro rang khi lia chuot vao.",
      criteria=[
          C("Universal 3D Hover Outline Unit Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p9_hover_outline.gd"], name="test_p9_06_hover", expect="PASS:")),
          C("Regression P9 Pacing & Onboarding PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p9_pacing_onboarding.gd"], name="test_p9_06_pace", expect="PASS:")),
      ]),

    gate_task("P9", 7, "Full regression P1..P9 + 3D Spatial Audio + Slow-Burn Pacing + 12 Evidence Collection + Gaze-Triggered Jumpscares + Haunted Menu + 3D Hover Outlines 100% PASS — Bill choi thu va duyet!"),
]
