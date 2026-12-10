# Bill The Dev Engine Dogfood Log

Ghi lại mọi lỗi, bất tiện hoặc điểm mạnh khi vận hành **Tọa Độ Âm v2.0** trên **Bill The Dev Engine (Godot 4.8 fork)**.

## Danh sách ghi nhận chi tiết

### Phase P1–P4
1. **`--headless --quit-after 3` khi chưa có `run/main_scene`:** Engine in `Error: Can't run project: no main scene defined in the project.` nhưng không thoát ngay trên Windows mà treo tới timeout. Workaround: dùng `--headless --editor --quit` cho bước parse/import.
2. **Autoloads khi chạy `--script`:** Khi chạy test qua `--script res://tests/test_xxx.gd`, script được compile trước khi `SceneTree` đăng ký global autoloads. Cần dùng `get_node_or_null("/root/...")` và `await process_frame` đầu `_initialize()`.
3. **`material_override` + `surface_override_material` trên `MeshInstance3D`:** Khi gán đồng thời `material_override` (`StandardMaterial3D`) và `surface_override_material(0)` (`ShaderMaterial`), `RendererRD::MaterialStorage::material_casts_shadows` (Forward+) và `RendererDummy::MaterialStorage::material_get_instance_shader_parameters` (Headless) báo `ERROR: Parameter "material" is null.`.
4. **`global_script_class_cache.cfg` khi chạy `--script`:** Khi thêm script mới có `class_name`, cần chạy `--editor --quit` 1 lần để Godot cập nhật cache trước khi `--headless --script` resolve được tên class mới.
5. **Render Layer `cull_mask` & 4-Layer PSX Shaders:** `Camera3D.cull_mask = 3` (Layer 1 + Layer 2 `MirrorOnly`) trên `ConvexMirror/MirrorViewport` + 66 `.glb` + 7 `.gdshader` + 15 clip `AudioStreamWAV` chạy ổn định trên Forward+ Vulkan RTX 3060 với 0 memory leak.

### Phase P5 (Redesign & Quality Gate)
6. **Shader array trailing comma (`psx_post.gdshader`):** Godot 4.8 GLSL parser từ chối dấu phẩy cuối trong `const float BAYER[16] = { ..., };` khi scene chứa shader load live (cần live-scene gate để phát hiện ngay).
7. **`Basis.slerp` với Transform3D làm tròn từ `.tscn`:** Khi một `Node3D` cha có rotation lưu trong `.tscn` bị làm tròn (`0.98, 0.17`), `global_basis.slerp(...)` báo lỗi chưa normalize -> luôn gọi `.orthonormalized()` trước khi `slerp`.
8. **`SubViewport` `640×360` (`stretch_shrink = 2`, `Nearest`) + `480×360` CCTV:** Chạy ổn định 60fps trên Vulkan Forward+ và giúp thống nhất mật độ texel toàn scene.

---

## Top 5 Đề Xuất Cho Milestone 1 Của Bill The Dev Engine

1. **Thoát ngay với exit code khác 0 khi thiếu `run/main_scene` ở `--headless --quit-after N`:** Hiện tại engine bị treo tới timeout thay vì return ngay sau khi in lỗi `no main scene defined`.
2. **Tự động cập nhật `global_script_class_cache.cfg` & đăng ký Autoloads trước khi compile `--script`:** Giúp CLI test runner (`--headless --script`) không cần chạy thêm 1 vòng `--editor --quit` và có thể gọi trực tiếp `EventBus`/`GameState`.
3. **Guard an toàn khi `MeshInstance3D` có cả `material_override` và `surface_override_material`:** Tránh `ERROR: Parameter "material" is null.` trong `MaterialStorage::material_casts_shadows` và `RendererDummy`.
4. **Cảnh báo sớm ở shader compiler khi `clip_pos.w <= 0` trong vertex snapping:** Hoặc cung cấp built-in PSX vertex snap helper/template chuẩn tránh lỗi `abs(clip_pos.w)` kéo dãn tam giác qua near plane.
5. **Giữ vững tốc độ Forward+ Vulkan & `SubViewport` multi-camera (`cull_mask`):** Hai `SubViewport` (CRT 320x240 + Convex Mirror 256x256 `MirrorOnly`) + `psx_post` chạy mượt mà, là thế mạnh rất lớn cho các game PSX/Analog Horror trên Bill The Dev Engine.
