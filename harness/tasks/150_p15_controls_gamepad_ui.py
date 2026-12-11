"""Phase P15: 5-Group Controls, Full Gamepad Support, Accessibility Settings, Clean UI & Full VI/EN Localization Sweep #3."""
from dsl import T, C, cmd, gate_task

PHASE = {
    "key": "P15",
    "order": 15,
    "name": "5-Group Controls, Full Gamepad Support, Accessibility Settings, Clean UI & Full VI/EN Localization Sweep #3",
    "goal": "Chuan hoa dieu khien va giao dien cho ca Ban phim & Tay cam: (1) Thu gon 5 nhom phim + ESC/RMB thoat TV/Mat meo/Ghi chu truoc khi mo Pause; (2) Ho tro Tay cam day du (deadzone, aim curve, rumble); (3) Keycap dong tu doi Ban phim <-> Xbox/PS + dieu huong menu tay cam; (4) Doi phim, Invert Y, Hold/Toggle; (5) Cai dat FOV, PSX intensity, Photosensitivity, Display/FPS/VSync; (6) Bo >> va //, tach dong lua chon cua, cong tac tat chu goi y, co chu phu de & SFX Closed Captions; (7) Quet 100% Localize VI/EN Sweep #3; (8) QA Vulkan Live.",
    "gate": "Full regression P15 + Gamepad & Accessibility Settings + Clean UI + 100% VI/EN Localization Sweep #3 + Live Vulkan PASS — Bill duyet!",
    "armed": True,
}

TASKS = [
    T("T-P15-01", "Streamline Controls to 5 Groups & Fix ESC/RMB Back-Out Priority", "P15", 1, "M",
      deps=["T-P14-08"],
      new=[
          "tests/test_p15_controls_esc.gd",
      ],
      owns=[
          "scripts/player_controller.gd",
          "scripts/pause_menu.gd",
          "scripts/radar_controller.gd",
          "scripts/door_controller.gd",
          "scripts/note_overlay.gd",
          "scripts/evidence_inspector_3d.gd",
      ],
      work="Rut gon thao tac ve 5 nhom phim truc quan; uu tien ESC hoac Chuot phai thoat man hinh TV / Mat meo / Giay ghi chu / Soi vat chung truoc, chi mo PauseMenu khi dang ranh tay.",
      criteria=[
          C("5-Group Controls & ESC Priority Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p15_controls_esc.gd"], name="test_p15_01_esc", expect="PASS:")),
      ]),

    T("T-P15-02", "Full Gamepad Support (InputMap Bindings, Radial Deadzone, Exponential Aim Curve & Rumble)", "P15", 2, "M",
      deps=["T-P15-01"],
      new=[
          "autoload/InputDeviceManager.gd",
          "tests/test_p15_gamepad.gd",
      ],
      owns=[
          "project.godot",
          "scripts/player_controller.gd",
          "autoload/GameState.gd",
      ],
      work="Them day du Joypad binding vao project.godot, xay dung InputDeviceManager tu phat hien Ban phim/Tay cam, ap dung radial deadzone + exponential aim curve + do nhay rieng + rung tay cam (rumble) theo Hoang so/jumpscare.",
      criteria=[
          C("Full Gamepad InputMap, Aim Curve & Rumble Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p15_gamepad.gd"], name="test_p15_02_gp", expect="PASS:")),
      ]),

    T("T-P15-03", "Dynamic Keycap / Gamepad Icon Badges & Full Gamepad Menu/Inspector Navigation", "P15", 3, "M",
      deps=["T-P15-02"],
      new=[
          "scripts/keycap_prompt_ui.gd",
          "tests/test_p15_keycap_ui.gd",
      ],
      owns=[
          "scripts/hud_controller.gd",
          "scripts/main_menu.gd",
          "scripts/pause_menu.gd",
          "data/loc_data.gd",
          "scripts/ending_screen.gd",
          "scripts/evidence_inspector_3d.gd",
          "data/loc_data.gd",
      ],
      work="Giu khung phim [E]/[R] dang keycap gon sach va tu dong doi sang icon Xbox/PS khi cam tay cam; ho tro focus & dieu huong full tay cam cho MainMenu, Pause, Ending va Soi vat chung 360.",
      criteria=[
          C("Dynamic Keycap Swap & Gamepad UI Navigation Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p15_keycap_ui.gd"], name="test_p15_03_kc", expect="PASS:")),
      ]),

    T("T-P15-04", "Input Remapping, Invert Y & Hold-vs-Toggle Options (Sprint, Watch)", "P15", 4, "M",
      deps=["T-P15-03"],
      new=[
          "tests/test_p15_remap_options.gd",
      ],
      owns=[
          "autoload/GameState.gd",
          "autoload/InputDeviceManager.gd",
          "scripts/player_controller.gd",
          "scripts/main_menu.gd",
          "scripts/pause_menu.gd",
          "data/loc_data.gd",
      ],
      work="Cho phep gan lai phim (remap) luu vao user://settings.cfg, them tuy chon Invert Y, va chon Giu (Hold) hoac Bat/tat (Toggle) cho Chay nhanh va Xem dong ho.",
      criteria=[
          C("Input Remap, Invert Y & Hold/Toggle Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p15_remap_options.gd"], name="test_p15_04_rm", expect="PASS:")),
      ]),

    T("T-P15-05", "Graphics & Accessibility Settings (FOV, PSX Intensity, Photosensitivity Mode, Display/FPS/VSync)", "P15", 5, "M",
      deps=["T-P15-04"],
      new=[
          "tests/test_p15_graphics_accessibility.gd",
      ],
      owns=[
          "autoload/GameState.gd",
          "scripts/player_controller.gd",
          "shaders/psx_post.gdshader",
          "scripts/main_menu.gd",
          "scripts/pause_menu.gd",
          "data/loc_data.gd",
      ],
      work="Them thanh truot FOV, cuong do hieu ung PSX, che do Giam nhap nhay (Photosensitivity), va tuy chon Toan man hinh / Cua so / Gioi han FPS / VSync ngay trong Settings.",
      criteria=[
          C("Graphics & Accessibility Settings Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p15_graphics_accessibility.gd"], name="test_p15_05_ga", expect="PASS:")),
      ]),

    T("T-P15-06", "Clean UI Polish (Remove >> and //, Separate Door Lines, Prompt Toggle, Subtitle Size & SFX Closed Captions)", "P15", 6, "M",
      deps=["T-P15-05"],
      new=[
          "scripts/sfx_captions_ui.gd",
          "tests/test_p15_clean_ui_captions.gd",
      ],
      owns=[
          "scripts/hud_controller.gd",
          "scripts/door_controller.gd",
          "scripts/main_menu.gd",
          "scripts/pause_menu.gd",
          "data/loc_data.gd",
          "autoload/AudioSynth.gd",
          "autoload/GameState.gd",
          "data/loc_data.gd",
      ],
      work="Bo hoan toan ky hieu thua >> va //, tach cac lua chon o cua thanh tung dong ro rang, them cong tac bat/tat chu goi y tren vat the, tuy chinh co chu phu de + nen mo va bo sung Phu de am thanh (SFX Closed Captions).",
      criteria=[
          C("Clean UI & SFX Closed Captions Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p15_clean_ui_captions.gd"], name="test_p15_06_ui", expect="PASS:")),
      ]),

    T("T-P15-07", "Full VI/EN Localization Sweep #3 (All Settings, Gamepad/Keybind Labels, Accessibility & SFX Captions)", "P15", 7, "M",
      deps=["T-P15-06"],
      new=[
          "tests/test_p15_localization_sweep3.gd",
      ],
      owns=[
          "data/loc_data.gd",
          "scripts/keycap_prompt_ui.gd",
          "scripts/sfx_captions_ui.gd",
          "scripts/main_menu.gd",
          "scripts/pause_menu.gd",
          "data/loc_data.gd",
      ],
      work="Dich chuan 100% VI/EN toan bo nhan Settings moi, ten phim/nut tay cam, mo ta tuy chon Accessibility va toan bo SFX Closed Captions + chay test tu dong kiem tra 0 hardcoded string & 100% parity VI/EN.",
      criteria=[
          C("Full VI/EN Localization Sweep #3 Audit PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p15_localization_sweep3.gd"], name="test_p15_07_loc", expect="PASS:")),
      ]),

    T("T-P15-08", "Live Vulkan Verification (sheet_P15.png: VI vs EN & Keyboard vs Gamepad) & Playtest ZIP", "P15", 8, "M",
      deps=["T-P15-07"],
      new=[
          "tools/capture_p15_live.gd",
      ],
      owns=[
          "export_presets.cfg",
      ],
      work="Chup Live Vulkan sheet_P15.png so sanh UI sach VI/EN, Keycap Ban phim/Tay cam, Settings moi & SFX Captions, chay QA Quality Gate va cap nhat Playtest ZIP.",
      criteria=[
          C("Live Full Quality Gate PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tools/qa_quality_gate.gd", "-Live", "-TimeoutSec", "90"], name="qa_p15_final", expect="ALL_QUALITY_GATES_PASS")),
      ]),

    gate_task("P15", 9, "5-Group Controls, Full Gamepad Support, Accessibility Settings, Clean UI & Full VI/EN Localization Sweep #3 PASS — Bill duyet!"),
]
