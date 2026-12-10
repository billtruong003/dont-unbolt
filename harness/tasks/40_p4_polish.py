"""Phase P4: FTUE 12AM-1AM, AudioSynth, 3 Endings, E2E Autoplay & Dogfood Report."""
from dsl import T, C, cmd, doc, gate_task

PHASE = {
    "key": "P4",
    "order": 4,
    "name": "FTUE 12AM-1AM, AudioSynth, 3 Endings, E2E Autoplay & Dogfood Report",
    "goal": "Hoan thien FTUE 12AM-1AM, EventDirector Sawtooth Tempo, AudioSynth 14 clip + waveform audit, Main Menu + Pause + 3 Endings, E2E Live Autoplay va DOGFOOD_LOG.md",
    "gate": "Full regression P1..P4 + Bill choi tron 1 ca truc Toa Do Am v2.0 tu 12AM den 6AM va duyet ban giao!",
    "armed": True,
}

TASKS = [
    T("T-P4-01", "FTUE Song 12AM-1AM (ftue_phone.gd) & EventDirector (Sawtooth Tempo)", "P4", 1, "M",
      deps=["T-P3-05"],
      new=["scripts/ftue_phone.gd", "scripts/event_director.gd", "tests/test_p4_tempo.gd"],
      work="5 buoc FTUE co dien thoai reo + phu de thoai mien Nam ngan, chuyen muot sang Sawtooth Tempo 1AM-6AM voi Event Locking (max 2 su kien dong thoi, ho tro standard/full_moon/endless).",
      criteria=[
          C("Mo phong 6 gio in-game: FTUE xong, <=2 su kien trung nhau, 4AM drift & decay x1.5 PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p4_tempo.gd"], name="test_p4_tempo", expect="PASS:")),
      ]),

    T("T-P4-02", "AudioSynth.gd (14 Clip Procedural + AudioBus + Waveform Audit)", "P4", 1, "M",
      deps=["T-P3-05"],
      new=["autoload/AudioSynth.gd", "default_bus_layout.tres", "tests/test_p4_audio.gd"],
      work="Tao 5 Bus (Master, Ambient, SFX, VoiceRadio, Jumpscare), tong hop 14 clip AudioStreamWAV, xuat ra qa_artifacts/audio/*.wav va chay verify_audio.py + ve audio_waveforms.png.",
      criteria=[
          C("Test AudioSynth tao du 14 clip WAV PASS",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p4_audio.gd"], name="test_p4_audio", expect="PASS:")),
          C("14/14 clip dat chuan RMS/peak/clipping/DC offset",
            cmd(["python", "tools/verify_audio.py", "qa_artifacts/audio"], name="verify_audio", expect="AUDIO_ALL_PASS")),
      ]),

    T("T-P4-03", "Main Menu (3 Che Do Choi), Pause Menu & 3 Ending Sequence", "P4", 2, "M",
      deps=["T-P4-01", "T-P4-02"],
      new=[
          "scenes/main_menu.tscn",
          "scripts/main_menu.gd",
          "scenes/ui/pause_menu.tscn",
          "scripts/pause_menu.gd",
          "scenes/ui/ending_screen.tscn",
          "scripts/ending_screen.gd",
      ],
      owns=["scenes/apartment_shift.tscn", "project.godot"],
      work="Dat main_menu.tscn lam run/main_scene (Ca 1 10p / Dem Ram / Vo Tan / Choi Nhanh 2p, Volume, Do nhay chuot). Pause Menu ESC. 3 Ending: Binh Minh 6AM, Ke Dien, Bi Bat.",
      criteria=[
          C("Smoke test boot main_menu.tscn LIVE Vulkan 0 ERROR",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "smoke"], name="smoke_p4", expect="SMOKE_PASS")),
      ]),

    T("T-P4-04", "Full E2E Live Autoplay, Final Contact Sheet, Showcase Clip & DOGFOOD_LOG.md", "P4", 3, "M",
      deps=["T-P4-03"],
      new=["tests/test_p4_e2e_autoplay.gd"],
      owns=["DOGFOOD_LOG.md", "tools/capture_views.gd", "tools/record_clip.gd"],
      work="Chay E2E live autoplay (TOADOAM_E2E=1): Main Menu -> FTUE -> Radar + Toa Do Am -> DP1/DP2 -> Tra + Guong Cau Loi -> 4 NPC -> 3 Endings -> 0 ERROR, 0 leak. Bake sheet_FINAL.png, showcase_ToaDoAm.mp4, filmstrip_FINAL.png; hoan thien DOGFOOD_LOG.md (Top 5).",
      criteria=[
          C("Live E2E autoplay PASS 0 ERROR",
            cmd(["powershell", "-NoProfile", "-File", "tools/btd_check.ps1", "-Mode", "test", "-TestScript", "res://tests/test_p4_e2e_autoplay.gd", "-Live"], name="test_p4_e2e", expect="E2E_ALL_PASS")),
          C("DOGFOOD_LOG.md co Top 5 de xuat cho Bill The Dev Engine",
            doc("DOGFOOD_LOG.md", "Top 5")),
      ]),

    gate_task("P4", 4, "Full regression P1..P4 + Bill choi tron 1 ca truc Toa Do Am v2.0 tu 12AM den 6AM va duyet ban giao!"),
]
