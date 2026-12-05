extends Node

## 发布用截图集（**必须窗口模式**）：
##   "$GODOT" --path Editor res://qa/qa_release_shots.tscn
## 产物：`docs/发布/img/*.png`（覆盖写）。改完功能想重出发布图，跑这一条就行。
##
## ★ 与 `qa_ui_probe` 的区别：那份是"给开发看现状"的随手截图；这份是**对外发布**用的精选集，
##   每张都对应更新说明里的一条，而且会把"修复前"的样子也摆出来（弹窗四角阴影）。

const OUT_REL := "../docs/发布/img/"
const W := 1600
const H := 1000

var main: Node
var _start_palette := "clay"
var fails := 0


func _ready() -> void:
	var out_dir := _norm(ProjectSettings.globalize_path("res://").path_join(OUT_REL))
	DirAccess.make_dir_recursive_absolute(out_dir)
	print("[SHOTS] 输出目录 = ", out_dir)

	await get_tree().process_frame
	get_window().size = Vector2i(W, H)
	get_window().position = Vector2i(40, 30)
	await get_tree().process_frame
	await get_tree().process_frame

	_start_palette = ThemeBus.palette_id
	main = load("res://scenes/Main.tscn").instantiate()
	get_tree().root.add_child(main)
	get_tree().current_scene = main
	await get_tree().process_frame
	await get_tree().create_timer(0.8).timeout

	ThemeBus.apply("clay", false)
	await _shots_ui()
	await _shots_dialog()
	await _shots_editing()
	await _shots_palette()

	ThemeBus.apply(_start_palette, false)
	print("[SHOTS] === 完成：失败 %d ===" % fails)
	get_tree().quit(1 if fails > 0 else 0)


# ============================================================
# 界面 / 图标 / 空白引导
# ============================================================
func _shots_ui() -> void:
	EditorApp.import_map(ProjectSettings.globalize_path("res://../docs/examples/01-1-first-crossing.spmap"))
	EditorApp.set_edition(Edition.Level.BASIC)
	await _settle(0.8)
	EditorApp.set_mode(EditorMode.Kind.ROAD)
	EditorApp.select_object("road", -1, false)
	await _settle(0.3)
	EditorApp.fit_all(0.10)
	await _settle(0.6)
	await _shot("01-界面总览.png")
	await _shot("02-工具条矢量图标-放大.png", Rect2i(0, 60, 150, 420), 2)

	# 空白关卡的第一句话
	EditorApp._do_new()
	await _settle(0.6)
	EditorApp.fit_all(0.10)
	await _settle(0.4)
	await _shot("03-空白关卡引导.png")

	EditorApp.import_map(ProjectSettings.globalize_path("res://../docs/examples/01-1-first-crossing.spmap"))
	await _settle(0.8)
	EditorApp.fit_all(0.10)
	await _settle(0.5)


# ============================================================
# 导出对话框：修复前 / 修复后
# ============================================================
func _shots_dialog() -> void:
	EditorApp.open_export_dialog()
	await _settle(1.2)
	var dlg: Node = EditorApp.get("_export_dialog")
	if dlg == null or not is_instance_valid(dlg):
		fails += 1
		print("[SHOTS] [FAIL] 导出对话框没打开")
		return
	await _shot("04-导出对话框-修复后.png")

	# ★ 拍一张"修复前"当对照：把**旧样式**（16px 硬边投影）临时盖回卡片的 panel 上。
	#   硬边投影画不出窗口外 → 圆角外面那一圈被填成深色，四角最明显 —— 正是老板报的那个 bug。
	var card := _dialog_card(dlg)
	if card != null:
		var old := StyleBoxFlat.new()
		old.bg_color = UITokens.SURFACE_1
		old.set_corner_radius_all(UITokens.R_XL)
		old.set_border_width_all(UITokens.BORDER_W)
		old.border_color = UITokens.SURFACE_3
		old.set_content_margin_all(UITokens.S5)
		old.shadow_color = UITokens.SHADOW_REST
		old.shadow_size = 16
		old.shadow_offset = Vector2i(0, 6)
		card.add_theme_stylebox_override("panel", old)
		await _settle(0.5)
		await _shot("05-导出对话框-修复前.png")
		card.remove_theme_stylebox_override("panel")
	else:
		print("[SHOTS] 没找到对话框卡片，跳过「修复前」对照图")
	(dlg as Window).hide()
	await _settle(0.3)


# ============================================================
# 编辑体验：角度吸附 / 模板 / 整体变换 / 道路属性
# ============================================================
func _shots_editing() -> void:
	# --- 角度吸附 + 长度读数（伪造一次"正在拖"的状态）---
	var canvas: GridCanvas = main.get_node("GridCanvas")
	canvas.angle_snap = true
	EditorApp.road_mode.dragging = true
	EditorApp.road_mode.start_m = Vector2(-90.0, -90.0)
	EditorApp.road_mode.start_node = -1
	EditorApp.road_mode.end_m = GridCanvas.snap_angle_step(
		Vector2(-90.0, -90.0), Vector2(60.0, 20.0), GridCanvas.ANGLE_SNAP_STEP_DEG)
	EditorApp.road_mode.end_node = -1
	await _settle(0.6)
	await _shot("06-角度吸附与长度读数.png")
	EditorApp.road_mode.dragging = false
	canvas.angle_snap = false
	await _settle(0.3)

	# --- 「路网」菜单 ---
	var mb := _find_menu_button("路网")
	if mb != null:
		(mb as MenuButton).show_popup()
		await _settle(0.6)
		await _shot("07-路网菜单.png")
		(mb as MenuButton).get_popup().hide()
		await _settle(0.2)

	# --- 模板生成结果：十字路口、方格路网各一张（分开拍，叠在一起看不清）---
	EditorApp._do_new()
	await _settle(0.4)
	EditorApp.insert_template("cross", {"arm_m": 90.0})
	await _settle(0.8)
	EditorApp.fit_all(0.15)
	await _settle(0.5)
	await _shot("08-模板-十字路口.png")

	EditorApp._do_new()
	await _settle(0.4)
	EditorApp.insert_template("grid", {"cols": 3, "rows": 3, "spacing_m": 80.0,
		"signalized": true})
	await _settle(1.0)
	EditorApp.fit_all(0.15)
	await _settle(0.5)
	await _shot("08b-模板-方格路网.png")

	# --- 整体变换：全选后旋转 90° ---
	var ids: Array = []
	for r in EditorApp.doc.roads:
		ids.append(int(r.road_id))
	EditorApp.set_selection_roads(ids)
	await _settle(0.4)
	EditorApp.rotate_selection(-90.0)
	await _settle(0.7)
	await _shot("09-整体变换-旋转90度.png")

	# --- 道路属性：名称 + 优先级 + 画布路名 ---
	EditorApp._do_new()
	await _settle(0.3)
	EditorApp.insert_template("cross", {"arm_m": 90.0, "turns": false})
	await _settle(0.5)
	var names := ["中山路", "解放路", "人民路", "建设路"]
	var i := 0
	for r in EditorApp.doc.roads:
		SumoNetModel.set_road_field(EditorApp.profile, int(r.road_id), "name", names[i % names.size()])
		SumoNetModel.set_road_field(EditorApp.profile, int(r.road_id), "priority", 5 + i)
		i += 1
	EditorApp.profile.touch()
	EditorApp.fit_all(0.12)
	await _settle(0.5)
	if not EditorApp.doc.roads.is_empty():
		EditorApp.select_road(int(EditorApp.doc.roads[0].road_id))
	await _settle(0.9)
	await _shot("10-道路属性与路名标注.png")


# ============================================================
# 配色：菜单 + 两套夜间
# ============================================================
func _shots_palette() -> void:
	EditorApp.import_map(ProjectSettings.globalize_path("res://../docs/examples/01-1-first-crossing.spmap"))
	await _settle(0.8)
	EditorApp.fit_all(0.10)
	await _settle(0.5)

	var mb := _find_menu_button("视图")
	if mb != null:
		(mb as MenuButton).show_popup()
		await _settle(0.6)
		await _shot("11-配色菜单.png")
		(mb as MenuButton).get_popup().hide()
		await _settle(0.2)

	ThemeBus.apply("graphite", false)
	await _settle(0.7)
	await _shot("12-夜间模式-石墨夜.png")
	ThemeBus.apply("midnight", false)
	await _settle(0.7)
	await _shot("13-夜间模式-午夜蓝.png")
	ThemeBus.apply("celadon", false)
	await _settle(0.7)
	await _shot("14-浅色-青瓷.png")
	ThemeBus.apply("clay", false)


# ============================================================
# 工具
# ============================================================
## 导出对话框里那张 clay_panel 卡片（Window → 透明边 MarginContainer → PanelContainer）
func _dialog_card(dlg: Node) -> PanelContainer:
	for c in dlg.get_children():
		if c is MarginContainer:
			for k in (c as MarginContainer).get_children():
				if k is PanelContainer:
					return k as PanelContainer
	return null


func _find_menu_button(text: String) -> MenuButton:
	for c in main.find_children("*", "MenuButton", true, false):
		if String((c as MenuButton).text) == text:
			return c as MenuButton
	return null


func _settle(t := 0.45) -> void:
	await get_tree().process_frame
	await get_tree().create_timer(t).timeout
	await get_tree().process_frame
	var host := main.get_node_or_null("CanvasLayer/Toast")
	if host != null:
		for c in host.get_children():
			if c is Control:
				(c as Control).visible = false


func _shot(name: String, crop := Rect2i(), zoom := 1) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img.is_empty():
		fails += 1
		print("[SHOTS] [FAIL] 空图 ", name)
		return
	if crop.size.x > 0 and crop.size.y > 0:
		img = img.get_region(crop)
		if zoom > 1:
			img.resize(crop.size.x * zoom, crop.size.y * zoom, Image.INTERPOLATE_LANCZOS)
	var out := _norm(ProjectSettings.globalize_path("res://").path_join(OUT_REL + name))
	var err := img.save_png(out)
	if err != OK:
		fails += 1
		print("[SHOTS] [FAIL] 保存失败 ", name)
		return
	print("[SHOTS] ✓ %s  %dx%d" % [name, img.get_width(), img.get_height()])


func _norm(p: String) -> String:
	var parts := p.replace("\\", "/").split("/")
	var stack: Array = []
	for s in parts:
		if s == "" or s == ".":
			continue
		if s == "..":
			if not stack.is_empty():
				stack.pop_back()
			continue
		stack.append(s)
	var head := "/" if p.begins_with("/") else ""
	return head + "/".join(PackedStringArray(stack))
