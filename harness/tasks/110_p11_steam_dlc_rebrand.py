"""Phase P11: Rebrand to 'Dung Mo Cua Cho Chung / Don't Unbolt', Bill Studio Credits, App Icon, SteamBridge (12 Achievements + Cloud + DLC Check) & DlcManager (.pck loader)."""
from dsl import T, C, cmd, gate_task

PHASE = {
    "key": "P11",
    "order": 11,
    "name": "Steam & DLC Release Prep: Rebrand Don't Unbolt, Bill Studio Credits, SteamBridge & DlcManager",
    "goal": "Doi ten game sang 'Dung Mo Cua Cho Chung / Don't Unbolt', them Credits Bill Studio (link billthedevstudio) & icon .ico, tich hop SteamBridge (12 Steam Achievements + DLC check) va DlcManager (nap DLC .pck dong), xuat bo Steam Store Kit & ban build DontUnbolt.exe.",
    "gate": "Full regression P11 + Rebrand Don't Unbolt + Credits Bill Studio + SteamBridge + DlcManager + Steam Store Kit 100% PASS — Bill kiem tra va duyet!",
    "armed": True,
}

TASKS = [
    T("T-P11-01", "Rebrand to 'Dung Mo Cua Cho Chung / Don't Unbolt', Bill Studio Credits & App Icon", "P11", 1, "M",
      deps=["T-P10-06"],
      new=[
          "assets/icon_dont_unbolt.png",
          "assets/icon_dont_unbolt.ico",
          "tests/test_p11_rebrand_credits.gd",
      ],
      owns=[
          "data/loc_data.gd",
          "scripts/main_menu.gd",
          "scenes/main_menu.tscn",
          "scripts/ending_screen.gd",
          "export_presets.cfg",
      ],
      work="Cap nhat ten game thanh 'DUNG MO CUA CHO CHUNG' (VI) / 'DON'T UNBOLT' (EN) tren project.godot, loc_data.gd, export_presets.cfg; tao icon app 256px (.png + .ico); them man hinh Credits retro ghi Bill Studio + link billthedevstudio tren MainMenu va dong ban quyen o EndingScreen.",
      criteria=[
          C("Rebrand Don't Unbolt & Bill Studio Credits Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p11_rebrand_credits.gd"], name="test_p11_01_cr", expect="PASS:")),
      ]),

    T("T-P11-02", "SteamBridge Autoload (12 Steam Achievements, Offline Fallback & DLC Ownership Check)", "P11", 2, "M",
      deps=["T-P11-01"],
      new=[
          "autoload/SteamBridge.gd",
          "tests/test_p11_steam_bridge.gd",
      ],
      owns=[
          "project.godot",
      ],
      work="Xay dung autoload SteamBridge.gd tuong thich GodotSteam GDExtension (an toan offline khi chua bat Steam), tu dong mo khoa 12 Steam Achievements qua EventBus (6 Ending, All 6 Endings, All 12 Evidence, Hard Clear, Endless 12h, Banish Drowned, 0% Complain), luu guong thanh tich vao toadoam_save.cfg va cung cap ham is_dlc_owned(dlc_app_id).",
      criteria=[
          C("SteamBridge 12 Achievements & Offline Safety Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p11_steam_bridge.gd"], name="test_p11_02_st", expect="PASS:")),
      ]),

    T("T-P11-03", "DlcManager Autoload (.pck Runtime Loader) & MainMenu DLC Drawer", "P11", 3, "M",
      deps=["T-P11-02"],
      new=[
          "autoload/DlcManager.gd",
          "tests/test_p11_dlc_manager.gd",
      ],
      owns=[
          "project.godot",
          "scripts/main_menu.gd",
          "scenes/main_menu.tscn",
      ],
      work="Xay dung autoload DlcManager.gd quet thu muc dlc/*.pck canh file exe, kiem tra quyen so huu qua SteamBridge.is_dlc_owned(), nap ProjectSettings.load_resource_pack() va doc manifest JSON; them nut DLC tren MainMenu mo danh sach chuong mo rong.",
      criteria=[
          C("DlcManager .pck Manifest & MainMenu DLC Drawer Test PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p11_dlc_manager.gd"], name="test_p11_03_dlc", expect="PASS:")),
      ]),

    T("T-P11-04", "Steam Store Kit (New Don't Unbolt Thumbnails, 5x 1080p Screenshots) & Final Build Verification", "P11", 4, "S",
      deps=["T-P11-03"],
      new=[
          "tools/capture_steam_kit.gd",
      ],
      owns=[
          "export_presets.cfg",
      ],
      work="Chup 5 anh 1920x1080 cho trang Steam Store, dung lai bo Thumbnail 'DUNG MO CUA CHO CHUNG / DON'T UNBOLT', dong goi thu muc DontUnbolt_v5.0_Win64 (exe + pck + dlc/ + steam_appid.txt) va kiem chung audit P11 xanh 100%.",
      criteria=[
          C("Regression P10 Endings & P8 Overhaul E2E PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p10_endings_2page.gd"], name="test_p11_04_p10", expect="PASS:")),
      ]),

    gate_task("P11", 5, "Rebrand Don't Unbolt + Bill Studio Credits + SteamBridge 12 Achievements + DlcManager + Steam Store Kit 100% PASS — Bill kiem tra va duyet!"),
]
