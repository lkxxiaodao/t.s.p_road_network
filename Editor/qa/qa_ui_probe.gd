extends Node

## 界面探针（窗口模式）：截几张当前界面，供人工/AI 核对视觉问题。
## 用法："$GODOT" --path Editor res://qa/qa_ui_probe.tscn
## 产物：user://ui_probe/*.png

const OUT := "user://ui_probe"
const W := 1600
const H := 1000

var main: Node
var _start_palette := "clay"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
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

	EditorApp.import_map(ProjectSettings.globalize_path("res://../docs/examples/01-1-first-crossing.spmap"))
	await _settle(0.8)
	EditorApp.set_mode(EditorMode.Kind.ROAD)
	EditorApp.select_object("road", -1, false)
	await _settle(0.4)
	EditorApp.fit_all(0.10)
	await _settle(0.6)
	await _shot("01-overview.png")
	# 工具条 / 顶栏局部放大：改图标时用（2 倍放大，肉眼能看清形状）
	await _shot("01b-rail-zoom.png", Rect2i(0, 60, 150, 420))
	await _shot("01c-topbar-zoom.png", Rect2i(1040, 0, 380, 76))

	# 选中一条路 → 右侧面板
	var d: Doc = EditorApp.doc
	if not d.roads.is_empty():
		EditorApp.select_road(int(d.roads[0].road_id))
	await _settle(0.8)
	await _shot("02-road-selected.png")

	# 导出对话框（Window）—— 看四角
	EditorApp.open_export_dialog()
	await _settle(1.2)
	await _shot("03-export-dialog.png")
	var dlg: Node = EditorApp.get("_export_dialog")
	if dlg != null and is_instance_valid(dlg):
		(dlg as Window).hide()
	await _settle(0.3)

	# 校验清单浮窗（FloatWindow）
	EditorApp.open_validation_drawer()
	await _settle(0.9)
	await _shot("04-validation-drawer.png")
	var drawer := main.get_node_or_null("CanvasLayer/ValidationDrawer") as Control
	if drawer != null:
		drawer.visible = false

	# 顶栏菜单（PopupMenu）—— 看四角
	var mb := _find_menu_button(main, "视图")
	if mb != null:
		(mb as MenuButton).show_popup()
		await _settle(0.6)
		await _shot("05-view-menu.png")
		(mb as MenuButton).get_popup().hide()

	# 新功能：道路名称 + 属性面板 + 「路网」菜单
	var d2: Doc = EditorApp.doc
	if not d2.roads.is_empty():
		var rid := int(d2.roads[0].road_id)
		SumoNetModel.set_road_field(EditorApp.profile, rid, "name", "中山路")
		SumoNetModel.set_road_field(EditorApp.profile, rid, "priority", 9)
		EditorApp.profile.touch()
		EditorApp.select_road(rid)
	await _settle(1.0)
	await _shot("07-road-attrs.png")
	var mb2 := _find_menu_button(main, "路网")
	if mb2 != null:
		(mb2 as MenuButton).show_popup()
		await _settle(0.6)
		await _shot("08-net-menu.png")
		(mb2 as MenuButton).get_popup().hide()

	# 全部配色各来一张（06-*.png）
	var ids: Array[String] = UIPalettes.ids()
	for i in ids.size():
		EditorApp.set_palette(ids[i])
		await _settle(0.7)
		await _shot("06-palette-%d-%s.png" % [i, ids[i]])

	# ★ 探针会把配色切来切去：跑完必须恢复成进来时那套，别把老板的编辑器留在夜间模式
	ThemeBus.apply(_start_palette, false)
	print("[PROBE] done")
	get_tree().quit(0)


func _find_menu_button(root: Node, text: String) -> MenuButton:
	for c in root.find_children("*", "MenuButton", true, false):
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


func _shot(name: String, crop := Rect2i()) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if crop.size.x > 0 and crop.size.y > 0:
		img = img.get_region(crop)
		img.resize(crop.size.x * 2, crop.size.y * 2, Image.INTERPOLATE_LANCZOS)
	if img.is_empty():
		print("[PROBE] 空图 ", name)
		return
	var out := ProjectSettings.globalize_path(OUT + "/" + name)
	img.save_png(out)
	print("[PROBE] ✓ ", out, "  ", img.get_width(), "x", img.get_height())
