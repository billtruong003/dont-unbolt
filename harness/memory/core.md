# Pin Memory (<= 30 dong — luat bat bien va lenh test nhanh)

- Engine: Bill The Dev Engine (Godot 4.8 fork) qua `D:\Project\godot-remaster\remaster\tools\gr-run.ps1 -Slot toadoam-check`.
- Cam chay 2 cua so Godot GUI dong thoi (tranh `VK_ERROR_DEVICE_LOST`).
- Khong sua C++ trong `D:\Project\godot-remaster\`; moi bug/bat tien ghi vao `DOGFOOD_LOG.md`.
- Moi GDScript <= 280 dong, static-typed 100%, giao tiep cheo qua `EventBus.gd` va `Resource`.
- Chay `harness/run.ps1 post <ID> --dry` truoc khi `finish`; chi sua file trong pham vi `owns`/`new`.
- Cuoi moi Phase: chup Contact Sheet (`qa_artifacts/sheet_P<N>.png`) + Clip (`clip_P<N>.mp4`) + soi bang `read_file`.
