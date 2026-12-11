"""Phase P12: Final Launch Polish — Peephole NPC Visibility & Stronger Flashlight, Refined MinionsArt Outline & Halation Shader, 4-Bus Audio Settings, Natural 100% VI/EN Localization & Split Store Kits."""
from dsl import T, C, cmd, gate_task

PHASE = {
    "key": "P12",
    "order": 12,
    "name": "Final Launch Polish: Peephole Fix, Flashlight Boost, Outline & Shader Upgrade, 4-Bus Audio Settings, Natural VI/EN Localization",
    "goal": "Khac phuc triet de cac loi cuoi: (1) Soi Lo Nhin Trom thay ro 100% mat NPC + tang do sang & tam chieu xa Den Pin; (2) Outline manh diu mat + bake smooth normal theo AABB khong loi do moi + nang cap PSX Post Shader (Warm Halation + Micro-Scanlines); (3) Du 4 thanh Setting Am Thanh (Master/Ambient/SFX/Jumpscare) o MainMenu & PauseMenu; (4) Chuan hoa 100% Tieng Viet tu nhien / 100% Tieng Anh khong lan ngon ngu; (5) Chup Live Vulkan kiem chung, tach 2 bo Thumbnail & Store Page VI/EN rieng va dong goi lai ban ZIP Playtest.",
    "gate": "Full regression P12 + Live Vulkan Peephole/Outline/Shader/Audio/Localization verification + Playtest ZIP 100% PASS — Bill choi thu va duyet!",
    "armed": True,
}

TASKS = [
    T("T-P12-01", "Fix Peephole NPC Visibility, Framing & Boost Flashlight Brightness/Range", "P12", 1, "M",
      deps=["T-P11-04"],
      new=[
          "tests/test_p12_peephole_flashlight.gd",
      ],
      owns=[
          "scenes/prefabs/iron_door.tscn",
          "scripts/door_controller.gd",
          "scripts/player_controller.gd",
      ],
      work="Day NpcSpot ra Z=-1.08, nang PeepholeFaceLight len 1.9 + den rim hanh lang de soi lo cua thay ro 100% khuon mat & vai NPC; xoa thoai cu khi khach roi di; nang den pin PlayerController (energy 4.8, range 22.0, angle 38.0, attenuation 0.85).",
      criteria=[
          C("Peephole NPC Framing & Flashlight Boost Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p12_peephole_flashlight.gd"], name="test_p12_01_pf", expect="PASS:")),
      ]),

    T("T-P12-02", "Refine MinionsArt Outline (1.6px Amber, AABB Smooth Normals, Shelf Fix) & Upgrade PSX Post Shader", "P12", 2, "M",
      deps=["T-P12-01"],
      new=[
          "tests/test_p12_outline_shader.gd",
      ],
      owns=[
          "shaders/hover_outline.gdshader",
          "scripts/smooth_outline_baker.gd",
          "scripts/interactable.gd",
          "scripts/evidence_shelf_3d.gd",
          "shaders/psx_post.gdshader",
      ],
      work="Giam do day outline xuong 1.6px mau ho phach tram am, giam rung jitter; nang cap SmoothOutlineBaker dung nguong gop dinh theo ty le AABB + bo qua mat giay mong chong z-fighting; chi vien khung tu go H16_EvidenceShelf_VN (khong vien 12 vat con); them Warm Halation + Dithered Depth + Micro-Scanlines 5% vao psx_post.gdshader.",
      criteria=[
          C("Refined Outline, AABB Smooth Normal & Halation Shader Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p12_outline_shader.gd"], name="test_p12_02_os", expect="PASS:")),
          C("Regression P10 MinionsArt Outline PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p10_minions_outline.gd"], name="test_p12_02_p10", expect="PASS:")),
      ]),

    T("T-P12-03", "Full 4-Bus Audio Settings (Master, Ambient, SFX, Jumpscare) in MainMenu & PauseMenu", "P12", 3, "M",
      deps=["T-P12-02"],
      new=[
          "tests/test_p12_audio_settings.gd",
      ],
      owns=[
          "autoload/AudioSynth.gd",
          "autoload/GameState.gd",
          "data/loc_data.gd",
          "scripts/main_menu.gd",
          "scripts/pause_menu.gd",
      ],
      work="Bo sung set_ambient_volume & set_sfx_volume trong AudioSynth.gd, luu user_ambient_vol & user_sfx_vol trong GameState.gd, gan du 4 thanh truot am thanh (Tong, Moi truong, Hieu ung, Hu doa) vao MainMenu & PauseMenu kem tieng tach phan hoi khi keo.",
      criteria=[
          C("4-Bus Audio Settings Persistence & Bus Control Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p12_audio_settings.gd"], name="test_p12_03_au", expect="PASS:")),
      ]),

    T("T-P12-04", "Natural Human Localization Polish (100% Clean Vietnamese & 100% Clean English)", "P12", 4, "M",
      deps=["T-P12-03"],
      new=[
          "tests/test_p12_localization_clean.gd",
      ],
      owns=[
          "data/loc_data.gd",
          "scripts/door_controller.gd",
          "scripts/hud_controller.gd",
          "scripts/ending_screen.gd",
          "scripts/main_menu.gd",
          "scripts/pause_menu.gd",
          "scripts/evidence_inspector_3d.gd",
      ],
      work="Bien tap lai toan bo UI, Menu, Pause, HUD, Cua, Soi 360 va 6 Ending theo van phong tieng Viet tu nhien, gon gang, chuyen nghiep; tach sach 100% Viet / 100% Anh khong lan tu ngoai lai.",
      criteria=[
          C("Clean 100% VI / 100% EN Localization Audit Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p12_localization_clean.gd"], name="test_p12_04_loc", expect="PASS:")),
          C("Regression P10 Endings 2-Page PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p10_endings_2page.gd"], name="test_p12_04_end", expect="PASS:")),
      ]),

    T("T-P12-05", "Live Vulkan Final Verification (Peephole NPC, Outline, Flashlight, Shader) & Split VI/EN Store + Release ZIP", "P12", 5, "M",
      deps=["T-P12-04"],
      new=[
          "tools/capture_p12_final.gd",
      ],
      owns=[
          "export_presets.cfg",
      ],
      work="Chup Live Vulkan sheet_P12_FINAL.png kiem chung truc quan (Peephole thay ro NPC, Outline manh dep tren Ke & Vat chung, Den pin sang xa, Shader Halation, 4 thanh Setting Am thanh) + xuat tach biet 2 bo Store/Thumbnail VI & EN + re-export DontUnbolt.exe (60.3 MB Release) & Playtest ZIP.",
      criteria=[
          C("Live Full Quality Gate PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tools/qa_quality_gate.gd", "-Live", "-TimeoutSec", "90"], name="qa_p12_final", expect="ALL_QUALITY_GATES_PASS")),
      ]),

    gate_task("P12", 6, "Final Launch Polish (Peephole NPC, Flashlight, Outline, Halation Shader, 4-Bus Audio, Clean VI/EN & Split Store Kit + Release ZIP) 100% PASS — Bill duyet!"),
]
