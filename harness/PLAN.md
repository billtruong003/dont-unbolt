# Tọa Độ Âm v2.0 (Ca Trực Đêm) — Kế hoạch Bill Harness v2

## 1. Bối cảnh
- **Sản phẩm:** Game kinh dị PSX Việt Nam *Tọa Độ Âm v2.0 (Ca Trực Đêm)* — First-Person Analog Horror / Social Deduction.
- **Công nghệ:** Bill The Dev Engine (Godot 4.8 fork) tại `D:\Project\godot-remaster\bin\godot.windows.editor.dev.x86_64.console.exe` qua wrapper `gr-run.ps1`.
- **Người duyệt:** Bill.
- **Repo:** `D:\Project\ToaDoAm`, branch `main`.

## 2. Thứ tự phase
| Phase | Mục tiêu | File dữ liệu |
|---|---|---|
| P1 | Foundation, Assets, 4-Layer PSX Shaders & Seamless Map | `tasks/10_p1_foundation.py` |
| P2 | GameState, Radar + Tọa Độ Âm, 2 DP & Trà/Thuốc | `tasks/20_p2_systems.py` |
| P3 | Social Deduction (4 NPC + 8 Rules) & Gương Cầu Lồi (`The Drowned`) | `tasks/30_p3_horror.py` |
| P4 | FTUE 12AM–1AM, AudioSynth, 3 Endings, E2E Autoplay & Dogfood Report | `tasks/40_p4_polish.py` |
| P5 | Redesign & Polish: Quality Gate, Unified PSX Shaders, Map Logic, Tactile CRT & NPCs | `tasks/50_p5_redesign.py` |
| P6 | V4 3D Package & Chilla's Art v3.0 Complete Overhaul (7 Rigged NPCs, 5-Zone UI, 11 Scares, 4 Endings) | `tasks/60_p6_v4_overhaul.py` |
| P7 | Live Playtest Bugfixes, Anti-Void Bounds, Cursor Guarantee & Tactical Mirror Upgrade | `tasks/70_p7_playtest_polish.py` |
| P8 | Complete v4.0 Overhaul: Artist WYSIWYG, Real Horror Audio, Incense-Sealed Puddle, 12 Random Jumpscares, 6-Hr Story, Difficulty, VI/EN & Retro Sketch UI/Intro | `tasks/80_p8_overhaul_v4.py` |
| P9 | Master Horror Polish: 3D Audio Fix, Slow-Burn Pacing, 3-Layer Onboarding, 12 Randomized Evidence Collection & Agency-Driven Gaze-Triggered Jumpscares | `tasks/90_p9_master_horror.py` |
| P10 | v5.0 Master Experience: MinionsArt Smooth Ink Outline, 3D Digital Watch + Fear/Madness VFX, 3D Evidence Shelf & 360 Inspector, 2-Page 6 Endings | `tasks/100_p10_polish_v5.py` |
| P11 | Rebrand "DON'T UNBOLT / ĐỪNG MỞ CỬA CHO CHÚNG", Bill Studio Credits, Steamworks & DLC Architecture, Steam Store Kit | `tasks/110_p11_steam_dlc_rebrand.py` |
| P12 | Final Launch Polish: Peephole Fix, Flashlight Boost, Outline & Halation Shader, 4-Bus Audio Settings, Clean VI/EN & Split Store Kits | `tasks/120_p12_final_polish.py` |
| P13 | Core Trade-off Loop, 24-Min Shift, Diegetic UX & Full VI/EN Localization Sweep #1 | `tasks/130_p13_tradeoff_ux.py` |
| P14 | Verification Depth, Hourly Rule Escalation, Intensity Director & Full VI/EN Localization Sweep #2 | `tasks/140_p14_verification_director.py` |
| P15 | 5-Group Controls, Full Gamepad Support, Accessibility Settings, Clean UI & Full VI/EN Localization Sweep #3 | `tasks/150_p15_controls_gamepad_ui.py` |
| P16 | PSX Art Direction Polish & Pure VI/EN Itch.io Launch Kit | `tasks/160_p16_psx_art_itch.py` |

## 3. Quy tắc bắt buộc
- Mỗi lần chỉ một task mở (`start -> post --dry -> post -> finish`).
- Không agent nào sửa `harness/approvals/`, `harness/thresholds.json`, `harness/lib/`, `harness/tasks/`.
- Cuối mỗi Phase chạy `audit` + chụp Contact Sheet + quay Clip + kiểm tra trực quan bằng `read_file`.
