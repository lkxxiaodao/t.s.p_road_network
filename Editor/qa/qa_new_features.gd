extends Node

## 新功能复验（2026-12-05）：模板 / 整体变换 / 角度吸附 / 配色。
## 用法："$GODOT" --headless --path Editor res://qa/qa_new_features.tscn
## ★ 断言的是**数据**（Doc 里真的多了路、真的转了 90°、真的能撤销），不是"没报错"。

var fails := 0
var checks := 0


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().process_frame

	_test_templates()
	_test_transform()
	_test_angle_snap()
	_test_palette()
	_test_undo_after_all()

	print("")
	print("[NEW] === 完成：%d 项断言，失败 %d ===" % [checks, fails])
	get_tree().quit(1 if fails > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	checks += 1
	if cond:
		print("[NEW] ✓ ", what)
	else:
		fails += 1
		print("[NEW] ✗ [FAIL] ", what)


# ============================================================
# 模板
# ============================================================
func _test_templates() -> void:
	print("--- 模板 ---")
	EditorApp._do_new()
	var d: Doc = EditorApp.doc
	_ok(d.nodes.is_empty() and d.roads.is_empty(), "新建关卡是空的")

	EditorApp.insert_template("cross")
	_ok(d.nodes.size() == 5, "十字路口：5 个节点（实际 %d）" % d.nodes.size())
	_ok(d.roads.size() == 4, "十字路口：4 条路（实际 %d）" % d.roads.size())
	_ok(d.turns.size() > 0, "十字路口：自动生成了转向（%d 条）" % d.turns.size())
	var center := Vector2.ZERO
	var arms := 0
	for n in d.nodes:
		var p := Vector2(float(n.x), float(n.y))
		if p.distance_to(center) < 0.01:
			_ok(String(n.type) == "Signalized", "中心节点是信号路口（实际 %s）" % String(n.type))
		elif absf(absf(p.x) - 120.0) < 0.01 or absf(absf(p.y) - 120.0) < 0.01:
			arms += 1
	_ok(arms == 4, "四条腿长 120 m 且正交（实际 %d）" % arms)

	EditorApp.insert_template("grid", {"cols": 3, "rows": 3, "spacing_m": 100.0})
	_ok(d.nodes.size() == 5 + 9, "方格 3×3：再添 9 个节点（实际 %d）" % d.nodes.size())
	_ok(d.roads.size() == 4 + 12, "方格 3×3：再添 12 条路（实际 %d）" % d.roads.size())

	EditorApp.insert_template("tee")
	_ok(d.nodes.size() == 14 + 4, "丁字路口：再添 4 个节点（实际 %d）" % d.nodes.size())


# ============================================================
# 整体变换
# ============================================================
func _test_transform() -> void:
	print("--- 整体变换 ---")
	EditorApp._do_new()
	EditorApp.insert_template("cross", {"turns": false})
	var d: Doc = EditorApp.doc
	var ids: Array = []
	for r in d.roads:
		ids.append(int(r.road_id))
	EditorApp.set_selection_roads(ids)
	_ok(EditorApp.selection_roads().size() == 4, "选中 4 条路")

	var before: Vector2 = d.node_pos(int(d.find_road(int(ids[0])).b_node))
	var n_before := d.nodes.size()
	EditorApp.rotate_selection(90.0)
	var after: Vector2 = d.node_pos(int(d.find_road(int(ids[0])).b_node))
	# 绕中心（原点）逆时针 90°：(x, y) → (-y, x)
	var expect := Vector2(-before.y, before.x)
	_ok(after.distance_to(expect) < 0.01,
		"旋转 90° 后端点 = %s（实际 %s）" % [str(expect), str(after)])
	_ok(d.nodes.size() == n_before, "旋转不增删节点")

	EditorApp.mirror_selection(true)
	var mirrored: Vector2 = d.node_pos(int(d.find_road(int(ids[0])).b_node))
	_ok(absf(mirrored.x + after.x) < 0.01 and absf(mirrored.y - after.y) < 0.01,
		"左右镜像后 x 取反（%s → %s）" % [str(after), str(mirrored)])

	# 拖动平移
	var ok_begin := EditorApp.begin_move_selection()
	_ok(ok_begin, "Alt+拖：begin_move_selection 成功")
	var p0: Vector2 = d.node_pos(int(d.find_road(int(ids[0])).a_node))
	EditorApp.update_move_selection(Vector2(50.0, -20.0))
	var p1: Vector2 = d.node_pos(int(d.find_road(int(ids[0])).a_node))
	_ok(p1.distance_to(p0 + Vector2(50.0, -20.0)) < 0.01, "整体平移 (50, -20) 生效")
	EditorApp.end_move_selection()

	# 车道长度跟着节点走
	var road: Dictionary = d.find_road(int(ids[0]))
	var a := d.node_pos(int(road.a_node))
	var b := d.node_pos(int(road.b_node))
	var lane: Dictionary = d.find_lane(int((road.lanes as Array)[0]))
	_ok(absf(float(lane.length) - a.distance_to(b)) < 0.01,
		"车道长度跟着节点重算（%.2f vs %.2f）" % [float(lane.length), a.distance_to(b)])


# ============================================================
# 角度吸附
# ============================================================
func _test_angle_snap() -> void:
	print("--- 角度吸附 ---")
	var from := Vector2.ZERO
	# 20° 方向、长度 100 → 吸到 15°
	var to := Vector2(cos(deg_to_rad(20.0)), sin(deg_to_rad(20.0))) * 100.0
	var snapped: Vector2 = GridCanvas.snap_angle_step(from, to, 15.0)
	var ang := rad_to_deg(atan2(snapped.y, snapped.x))
	_ok(absf(ang - 15.0) < 0.01, "20° 吸到 15°（实际 %.2f°）" % ang)
	_ok(absf(snapped.length() - 100.0) < 0.01, "长度不变（实际 %.2f）" % snapped.length())
	var s45: Vector2 = GridCanvas.snap_angle_45(from, to)
	var ang45 := rad_to_deg(atan2(s45.y, s45.x))
	_ok(absf(ang45 - 0.0) < 0.01 or absf(ang45 - 45.0) < 0.01,
		"Shift 档吸到 45° 倍数（实际 %.2f°）" % ang45)


# ============================================================
# 配色
# ============================================================
func _test_palette() -> void:
	print("--- 配色 ---")
	var ids: Array[String] = UIPalettes.ids()
	_ok(ids.size() == 6, "共 6 套配色（实际 %d）" % ids.size())
	var rev0: int = UITokens.revision
	ThemeBus.apply("graphite")
	_ok(UITokens.is_dark(), "石墨夜是夜间配色")
	# ★ Godot 的 Color.get_luminance() 直接用 sRGB 分量算（不线性化），所以阈值放宽到 0.2
	_ok(UITokens.SURFACE_0.get_luminance() < 0.2, "夜间画布底确实变暗（%.3f）" % UITokens.SURFACE_0.get_luminance())
	_ok(UITokens.revision == rev0 + 1, "换配色后 revision +1（画布据此重绘）")
	ThemeBus.apply("clay")
	_ok(not UITokens.is_dark(), "切回粘土橙是浅色")
	_ok(ThemeBus.palette_id == "clay", "当前配色 id = clay")
	# 6 套配色每套都要能生成贴图 + 主题
	for id in ids:
		ThemeBus.apply(id)
		_ok(UIThemeBuilder.current() != null and ClayTex.cached_count() > 0,
			"配色 %s 的主题与粘土贴图已生成" % id)
	ThemeBus.apply("clay")


# ============================================================
# 撤销
# ============================================================
func _test_undo_after_all() -> void:
	print("--- 撤销 ---")
	EditorApp._do_new()
	EditorApp.insert_template("cross", {"turns": false})
	var n1: int = EditorApp.doc.roads.size()
	EditorApp.undo()
	# ★ 撤销会用快照**换掉** EditorApp.doc（set_doc），别拿旧引用判
	_ok(EditorApp.doc.roads.is_empty(), "撤销后路都没了（模板 = 一步）")
	EditorApp.redo()
	_ok(EditorApp.doc.roads.size() == n1, "重做后恢复 %d 条路" % n1)
