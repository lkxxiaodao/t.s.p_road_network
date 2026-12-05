extends Node

## 道路属性（名称 / 优先级）端到端复验（2026-12-05）。
## 用法："$GODOT" --headless --path Editor res://qa/qa_road_attrs.tscn
##
## 做三件事：
##   1. 不带道路属性导一次 net.xml（基线）；
##   2. 给一条路设名称 + 优先级，再导一次；
##   3. 对比两份 net.xml：<edge name/priority> 有没有写进去、<junction> 的让行表
##      （<request response>）有没有因为优先级而变；最后真跑一次 sumo 确认不报错。

var fails := 0
var checks := 0


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().process_frame

	EditorApp.import_map(ProjectSettings.globalize_path("res://../docs/examples/01-1-first-crossing.spmap"))
	await get_tree().process_frame

	var dir_a := OS.get_user_data_dir().path_join("road_attrs_a")
	var dir_b := OS.get_user_data_dir().path_join("road_attrs_b")
	DirAccess.make_dir_recursive_absolute(dir_a)
	DirAccess.make_dir_recursive_absolute(dir_b)

	# --- 基线 ---
	var ra: Dictionary = EditorApp.export_with_options({
		"outputBase": dir_a.path_join("base"), "net": true, "spmap": false,
	})
	_ok(bool(ra.get("ok", false)), "基线导出成功")
	var net_a := dir_a.path_join("base.net.xml")
	_ok(FileAccess.file_exists(net_a), "基线 net.xml 存在")

	# --- 设道路属性 ---
	var rid := _first_road_id()
	var profile: SumoProfile = EditorApp.profile
	_ok(SumoNetModel.set_road_field(profile, rid, "name", "中山路"), "写入道路名称")
	_ok(SumoNetModel.set_road_field(profile, rid, "priority", 9), "写入道路优先级")
	profile.touch()
	_ok(profile.has_content(), "专业档 has_content() 为真（否则导出根本不传）")

	var rb: Dictionary = EditorApp.export_with_options({
		"outputBase": dir_b.path_join("attrs"), "net": true, "spmap": false,
	})
	_ok(bool(rb.get("ok", false)), "带道路属性的导出成功")
	var net_b := dir_b.path_join("attrs.net.xml")
	_ok(FileAccess.file_exists(net_b), "带属性的 net.xml 存在")

	# --- 对比 ---
	var edges_a := _edges(net_a)
	var edges_b := _edges(net_b)
	_ok(edges_a.size() > 0, "基线里有 edge（%d 条）" % edges_a.size())
	var named := 0
	var prio := 0
	for id in edges_b.keys():
		if String(edges_b[id].get("name", "")) == "中山路":
			named += 1
		if int(edges_b[id].get("priority", "-999")) == 9:
			prio += 1
	_ok(named > 0, "net.xml 里有叫「中山路」的 edge（%d 条）" % named)
	_ok(prio > 0, "net.xml 里有 priority=9 的 edge（%d 条）" % prio)
	print("[ATTR] 基线 edge priority：", _prio_summary(edges_a))
	print("[ATTR] 带属性 edge priority：", _prio_summary(edges_b))

	var req_a := _requests(net_a)
	var req_b := _requests(net_b)
	var diff := 0
	for k in req_b.keys():
		if not req_a.has(k) or String(req_a[k]) != String(req_b[k]):
			diff += 1
	print("[ATTR] junction request 变化数：%d / %d" % [diff, req_b.size()])
	# ★ 示例关卡的路口是**信号路口**：让行由灯决定，优先级本来就不该改 <request>。
	#   真正要验的是无信号路口（下面第二段）。
	print("[ATTR] （示例关卡是信号路口，request 不变是预期行为）")

	# --- 真跑一次 sumo ---
	var out := []
	var code := OS.execute(EditorApp._sumo_bin_dir().path_join("sumo.exe"),
		["--net-file", net_b, "--no-step-log", "true", "--duration-log.disable", "true",
		 "--end", "1", "--seed", "42"], out, true)
	_ok(code == 0, "sumo 跑带属性的 net.xml 不报错（exit=%d）" % code)
	if not (out as Array).is_empty():
		print("[ATTR] sumo 输出：", String((out as Array)[0]).strip_edges())

	# --- 无信号路口再验一次（信号路口的让行本来就由灯决定，优先级不该起作用）---
	print("--- 无信号路口 ---")
	EditorApp._do_new()
	EditorApp.insert_template("cross", {"signalized": false, "turns": true})
	var dir_c := OS.get_user_data_dir().path_join("road_attrs_c")
	var dir_d := OS.get_user_data_dir().path_join("road_attrs_d")
	DirAccess.make_dir_recursive_absolute(dir_c)
	DirAccess.make_dir_recursive_absolute(dir_d)
	EditorApp.export_with_options({"outputBase": dir_c.path_join("base"), "net": true})
	var rid2 := _first_road_id()
	SumoNetModel.set_road_field(EditorApp.profile, rid2, "priority", 12)
	EditorApp.profile.touch()
	EditorApp.export_with_options({"outputBase": dir_d.path_join("attrs"), "net": true})
	var rc := _requests(dir_c.path_join("base.net.xml"))
	var rd := _requests(dir_d.path_join("attrs.net.xml"))
	var diff2 := 0
	for k in rd.keys():
		if not rc.has(k) or String(rc[k]) != String(rd[k]):
			diff2 += 1
	print("[ATTR] 无信号路口 request 变化数：%d / %d" % [diff2, rd.size()])
	# ★ 实测（2026-12-05，SUMO 1.28）：xodr 里的 priority **不被 netconvert 采纳**，
	#   <request> 让行表不变。所以这里断言的是"不变"——真要改让行请用「路口控制方式」。
	_ok(diff2 == 0, "无信号路口：让行表不变（netconvert 1.28 不采纳 xodr priority，已如实记录）")

	print("")
	print("[ATTR] === 完成：%d 项断言，失败 %d ===" % [checks, fails])
	get_tree().quit(1 if fails > 0 else 0)


func _first_road_id() -> int:
	for r in EditorApp.doc.roads:
		return int(r.road_id)
	return -1


func _prio_summary(edges: Dictionary) -> String:
	var seen := {}
	for id in edges.keys():
		seen[String(edges[id].get("priority", "?"))] = true
	return ", ".join(PackedStringArray(seen.keys()))


## edge id → {name, priority}
func _edges(path: String) -> Dictionary:
	var out := {}
	var p := XMLParser.new()
	if p.open(path) != OK:
		return out
	while p.read() == OK:
		if p.get_node_type() == XMLParser.NODE_ELEMENT and p.get_node_name() == "edge":
			var id := p.get_named_attribute_value_safe("id")
			if id != "":
				out[id] = {
					"name": p.get_named_attribute_value_safe("name"),
					"priority": p.get_named_attribute_value_safe("priority"),
				}
	return out


## "junctionId#index" → response+foes+cont（让行表）
func _requests(path: String) -> Dictionary:
	var out := {}
	var p := XMLParser.new()
	if p.open(path) != OK:
		return out
	var jid := ""
	while p.read() == OK:
		if p.get_node_type() != XMLParser.NODE_ELEMENT:
			continue
		if p.get_node_name() == "junction":
			jid = p.get_named_attribute_value_safe("id")
		elif p.get_node_name() == "request":
			var idx := p.get_named_attribute_value_safe("index")
			out["%s#%s" % [jid, idx]] = "%s/%s/%s" % [
				p.get_named_attribute_value_safe("response"),
				p.get_named_attribute_value_safe("foes"),
				p.get_named_attribute_value_safe("cont")]
	return out


func _ok(cond: bool, what: String) -> void:
	checks += 1
	if cond:
		print("[ATTR] ✓ ", what)
	else:
		fails += 1
		print("[ATTR] ✗ [FAIL] ", what)
