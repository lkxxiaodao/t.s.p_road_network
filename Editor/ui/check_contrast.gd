extends SceneTree

## 对比度验算工具 —— 按 WCAG 相对亮度核对 `docs/ui/UI-R0 §5.1` 那几条硬指标。
##
## 用法（工程根目录）：
##   "<Godot console>" --headless --path Editor --script res://ui/check_contrast.gd
##
## ★ 2026-12-05 起**遍历全部配色**（原来只验默认那一套）：加了夜间模式以后，
##   "浅色底上没问题"不代表"深色底上没问题"，必须每套都过一遍。
##   有任何一项 LOW 就以退出码 1 结束，方便挂进 CI / build.sh。
##
## 判据（R0 §5.1）：路面 vs 画布底 ≥ 1.35；正文 vs 面板 ≥ 4.5（次级 3.0、提示 2.95）；
## 选中态 vs 画布 ≥ 2.0；冲突红 ≥ 3.0；网格四档 vs 画布底 ≥ 1.6（细线是最淡档，故意最低）。
##
## ⚠ 这里算的是**屏幕示意值**，不是打印色；别拿印刷标准套。

var _low := 0
var _total := 0


func _initialize() -> void:
	var ids: Array[String] = UIPalettes.ids()
	for id in ids:
		UITokens.apply(id)
		print("")
		print("════════ 配色：%s（%s）%s ════════" % [
			UIPalettes.label(id), UIPalettes.hint(id),
			"  [夜间]" if UIPalettes.is_dark(id) else ""])
		_check_one()
	print("")
	print("=== 合计 %d 项，LOW %d 项 ===" % [_total, _low])
	quit(1 if _low > 0 else 0)


func _check_one() -> void:
	print("--- 网格四档 vs 画布底 %s ---" % UITokens.hex(UITokens.SURFACE_0))
	_row("GRID_FINE  5 m 细线", UITokens.GRID_FINE, UITokens.SURFACE_0, 1.60)
	_row("GRID_MAJOR 25 m 主线", UITokens.GRID_MAJOR, UITokens.SURFACE_0, 1.60)
	_row("GRID_BOLD 125 m 粗线", UITokens.GRID_BOLD, UITokens.SURFACE_0, 1.60)
	_row("GRID_AXIS  轴/原点", UITokens.GRID_AXIS, UITokens.SURFACE_0, 1.60)

	print("--- 路面 vs 画布底（≥1.35 才算「看得见」）---")
	_row("机动车道", UITokens.ROAD_DRIVING, UITokens.SURFACE_0, 1.35)
	_row("公交道", UITokens.ROAD_BUS, UITokens.SURFACE_0, 1.35)
	_row("非机动车道", UITokens.ROAD_BIKING, UITokens.SURFACE_0, 1.35)
	_row("人行道", UITokens.ROAD_SIDEWALK, UITokens.SURFACE_0, 1.35)
	_row("左转专用道", UITokens.ROAD_LEFT_TURN, UITokens.SURFACE_0, 1.35)
	_row("路口补面", UITokens.ROAD_JUNCTION, UITokens.SURFACE_0, 1.35)

	print("--- 路面元素 vs 机动车道 ---")
	_row("车道描边", UITokens.ROAD_EDGE, UITokens.ROAD_DRIVING, 1.10)
	_row("路口补面 vs 路面", UITokens.ROAD_JUNCTION, UITokens.ROAD_DRIVING, 1.05)
	_row("导向箭头", UITokens.ARROW, UITokens.ROAD_DRIVING, 1.50)
	_row("连接·直行", UITokens.TURN_STRAIGHT, UITokens.ROAD_DRIVING, 1.50)
	_row("连接·左转", UITokens.TURN_LEFT, UITokens.ROAD_DRIVING, 1.50)
	_row("连接·右转", UITokens.TURN_RIGHT, UITokens.ROAD_DRIVING, 1.50)
	_row("连接·掉头", UITokens.TURN_UTURN, UITokens.ROAD_DRIVING, 1.50)
	_row("连接·过街", UITokens.TURN_CROSSWALK, UITokens.ROAD_DRIVING, 1.20)

	print("--- 文字 vs 面板底（WCAG AA 要 ≥4.5）---")
	_row("INK_1 主文字", UITokens.INK_1, UITokens.SURFACE_1, 4.50)
	_row("INK_2 次级", UITokens.INK_2, UITokens.SURFACE_1, 4.50)
	_row("INK_3 提示（非正文）", UITokens.INK_3, UITokens.SURFACE_1, 2.95)
	_row("主按钮字 vs 主按钮底", UITokens.ON_BRAND, UITokens.c("clay_primary"), 3.00)
	_row("提示条字 vs 提示条底", UITokens.TOOLTIP_FG, UITokens.TOOLTIP_BG, 4.50)

	print("--- 语义色 vs 画布底 ---")
	_row("选中环", UITokens.SEL_RING, UITokens.SURFACE_0, 2.00)
	_row("冲突红", UITokens.RED_500, UITokens.SURFACE_0, 3.00)
	_row("品牌 800 vs 品牌 50（选中态文字）", UITokens.ORANGE_800, UITokens.ORANGE_50, 3.00)


func _row(name: String, fg: Color, bg: Color, need: float) -> void:
	var r: float = _ratio(fg, bg)
	_total += 1
	var tag: String = "OK " if r >= need else "LOW"
	if r < need:
		_low += 1
	print("  [%s] %-28s %5.2f : 1   (要求 ≥ %.2f)" % [tag, name, r, need])


func _ratio(a: Color, b: Color) -> float:
	var la: float = _lum(a)
	var lb: float = _lum(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func _lum(c: Color) -> float:
	var ch: Array[float] = [c.r, c.g, c.b]
	var acc: float = 0.0
	var w: Array[float] = [0.2126, 0.7152, 0.0722]
	for i in range(3):
		var v: float = ch[i]
		var lin: float = v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
		acc += lin * w[i]
	return acc
