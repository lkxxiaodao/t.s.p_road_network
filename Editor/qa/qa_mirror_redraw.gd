extends Node

## 镜像后画面是否真的重画 —— 像素级复验（窗口模式）。
## 用法："$GODOT" --path Editor res://qa/qa_mirror_redraw.tscn
##
## 造一个**不对称**的布局（直角弯：北 + 东两条腿），镜像后画面一定该变；
## 截镜像前 / 水平镜像后 / 垂直镜像后三张图，比像素差。

const OUT := "user://ui_probe"

var main: Node
var fails := 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	await get_tree().process_frame
	get_window().size = Vector2i(1600, 1000)
	await get_tree().process_frame
	await get_tree().process_frame

	main = load("res://scenes/Main.tscn").instantiate()
	get_tree().root.add_child(main)
	get_tree().current_scene = main
	await get_tree().process_frame
	await get_tree().create_timer(0.6).timeout

	EditorApp._do_new()
	EditorApp.insert_template("corner", {"turns": false})
	await _settle(0.4)
	EditorApp.fit_all(0.15)
	await _settle(0.6)

	var ids: Array = []
	for r in EditorApp.doc.roads:
		ids.append(int(r.road_id))
	EditorApp.set_selection_roads(ids)
	await _settle(0.4)

	var a := await _grab("m0-before.png")
	EditorApp.mirror_selection(true)
	await _settle(0.6)
	var b := await _grab("m1-after-horizontal.png")
	var dh := _diff(a, b)
	print("[MIRROR] 水平镜像像素差 = %d" % dh)
	if dh == 0:
		fails += 1
		print("[MIRROR] ✗ [FAIL] 水平镜像后画面没变")

	EditorApp.undo()
	await _settle(0.5)
	# ★ 撤销会换掉 Doc 并清选中（多选高亮消失）→ 重新选中再比，否则比的是"高亮线"
	var ids2: Array = []
	for r in EditorApp.doc.roads:
		ids2.append(int(r.road_id))
	EditorApp.set_selection_roads(ids2)
	await _settle(0.5)
	var c := await _grab("m2-undo.png")
	var back := _diff(a, c)
	# ★ 允许极小的噪声（几十个像素：面包屑文字重排、选中线抗锯齿），几何没还原会是十万级
	print("[MIRROR] 撤销 + 重新选中后回到镜像前：像素差 = %d（应 ≈ 0）" % back)
	if back > 2000:
		fails += 1
		print("[MIRROR] ✗ [FAIL] 撤销没能把画面还原")

	EditorApp.mirror_selection(false)
	await _settle(0.6)
	var d := await _grab("m3-after-vertical.png")
	var dv := _diff(c, d)
	print("[MIRROR] 垂直镜像像素差 = %d" % dv)
	if dv == 0:
		fails += 1
		print("[MIRROR] ✗ [FAIL] 垂直镜像后画面没变")

	print("[MIRROR] === 完成：失败 %d ===" % fails)
	get_tree().quit(1 if fails > 0 else 0)


func _settle(t: float) -> void:
	await get_tree().process_frame
	await get_tree().create_timer(t).timeout
	await get_tree().process_frame
	var host := main.get_node_or_null("CanvasLayer/Toast")
	if host != null:
		for c in host.get_children():
			if c is Control:
				(c as Control).visible = false


func _grab(name: String) -> Image:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT + "/" + name))
	return img


## 两张图有多少像素不同（按 8 位通道逐个比）
func _diff(a: Image, b: Image) -> int:
	if a.get_size() != b.get_size():
		return -1
	var da := a.get_data()
	var db := b.get_data()
	var n := 0
	for i in range(0, da.size(), 4):
		if da[i] != db[i] or da[i + 1] != db[i + 1] or da[i + 2] != db[i + 2]:
			n += 1
	return n
