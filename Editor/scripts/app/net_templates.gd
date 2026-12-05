class_name NetTemplates
extends RefCounted

## 路网模板 —— 一键生成"十字路口 / 丁字路口 / 方格路网"，落到 `Doc` 里。
##
## ## 为什么要有这个
## 空白关卡起步最费时间的不是画路，是"摆一个像样的路口"：四条腿要等长、要正交、
## 中心要标信号、还要生成转向。这里把这套重复劳动做成三个模板，生成完再微调。
##
## ## 口径
## - 只建 **节点 + 道路**（`Doc.create_road`），不建转向 —— 转向由 `EditorApp` 统一调
##   `derive_turns_at()` 生成（走 C# 桥，和"按 G"是同一条路，规则只有一份）。
## - 坐标单位是**米**，Y+ 为北；所有点都落在 5 m 格点上，方便后续吸附。
## - 返回值里的 `junctions` 是"度数 ≥ 3 的节点"（真正需要生成转向的路口）。
##
## ⚠ 本文件不引用 EditorApp / 场景，任何地方都可安全调用。

const GRID_M := 5.0            ## 对齐到 5 m 格点
const DEFAULT_ARM_M := 120.0   ## 十字 / 丁字：每条腿的默认长度
const DEFAULT_SPACING_M := 120.0  ## 方格路网：相邻路口的默认间距


## 十字路口：中心 + 东南西北四条腿。
## 返回 {"center": int, "nodes": [...], "roads": [...], "junctions": [...]}
static func cross(doc: Doc, center: Vector2, arm_m: float, tmpl: Dictionary,
		signalized: bool = true) -> Dictionary:
	return _star(doc, center, arm_m, tmpl, signalized,
		[Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)])


## 丁字路口：中心 + 北/东/西三条腿（缺南）。
static func tee(doc: Doc, center: Vector2, arm_m: float, tmpl: Dictionary,
		signalized: bool = true) -> Dictionary:
	return _star(doc, center, arm_m, tmpl, signalized,
		[Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0)])


## 弯道（直角）：中心 + 北/东两条腿，用于拼 L 形路网。
static func corner(doc: Doc, center: Vector2, arm_m: float, tmpl: Dictionary) -> Dictionary:
	return _star(doc, center, arm_m, tmpl, false, [Vector2(0, 1), Vector2(1, 0)])


## 方格路网：cols × rows 个路口，间距 spacing_m，相邻路口之间连路。
## ★ 中心点 = 整个方格的几何中心（生成后正好落在视口中间）。
static func grid(doc: Doc, center: Vector2, cols: int, rows: int, spacing_m: float,
		tmpl: Dictionary, signalized: bool = false) -> Dictionary:
	var c := maxi(cols, 1)
	var r := maxi(rows, 1)
	var sp := maxf(spacing_m, 20.0)
	var out := {"center": -1, "nodes": [], "roads": [], "junctions": []}
	var ids := {}                      # "i,j" → node id
	var x0 := center.x - sp * float(c - 1) * 0.5
	var y0 := center.y - sp * float(r - 1) * 0.5
	for j in r:
		for i in c:
			var p := _snap(Vector2(x0 + sp * float(i), y0 + sp * float(j)))
			var nid := doc.add_node("Unsignalized", p)
			ids["%d,%d" % [i, j]] = nid
			(out["nodes"] as Array).append(nid)
	# 相邻连路（先横后竖，顺序稳定）
	for j in r:
		for i in c:
			var a: int = ids["%d,%d" % [i, j]]
			if i + 1 < c:
				var rid := doc.create_road(a, ids["%d,%d" % [i + 1, j]], tmpl)
				if rid >= 0:
					(out["roads"] as Array).append(rid)
			if j + 1 < r:
				var rid2 := doc.create_road(a, ids["%d,%d" % [i, j + 1]], tmpl)
				if rid2 >= 0:
					(out["roads"] as Array).append(rid2)
	# 度数 ≥ 3 的算路口
	for key in ids.keys():
		var nid2: int = ids[key]
		if doc.road_count_at(nid2) >= 3:
			(out["junctions"] as Array).append(nid2)
			if signalized:
				var n := doc.find_node(nid2)
				if not n.is_empty():
					n["type"] = "Signalized"
	doc.dirty = true
	return out


# ============================================================
# 内部
# ============================================================

static func _star(doc: Doc, center: Vector2, arm_m: float, tmpl: Dictionary,
		signalized: bool, dirs: Array) -> Dictionary:
	var c := _snap(center)
	var arm := maxf(arm_m, 20.0)
	var out := {"center": -1, "nodes": [], "roads": [], "junctions": []}
	var mid := doc.add_node("Unsignalized", c)
	out["center"] = mid
	(out["nodes"] as Array).append(mid)
	for d in dirs:
		var dir: Vector2 = d
		var p := _snap(c + dir * arm)
		var nid := doc.add_node("Unsignalized", p)
		(out["nodes"] as Array).append(nid)
		var rid := doc.create_road(mid, nid, tmpl)
		if rid >= 0:
			(out["roads"] as Array).append(rid)
	if doc.road_count_at(mid) >= 3:
		(out["junctions"] as Array).append(mid)
		if signalized:
			var n := doc.find_node(mid)
			if not n.is_empty():
				n["type"] = "Signalized"
	doc.dirty = true
	return out


static func _snap(p: Vector2) -> Vector2:
	return Vector2(roundf(p.x / GRID_M) * GRID_M, roundf(p.y / GRID_M) * GRID_M)
