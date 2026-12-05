class_name ClayTex
extends RefCounted

## 粘土 9-patch 贴图 —— **按配色运行时生成**（原来是 `ui/make_clay.gd` 一次性烘成 PNG）。
##
## ## 为什么改成运行时生成
## 配色从 1 套变成 6 套（还要支持夜间模式），PNG 不可能预先烘 6 份再跟着改主题；
## 而且 `.tres` 主题里存的只是 StyleBoxTexture 引用，运行时换图最省事。
## 实测 12 张图在 GDScript 里生成约 0.2~0.4 s（SS=3），只在**切配色那一下**付这个成本，
## 之后走内存缓存；同一次运行里再切回来是 0 成本。
##
## ## 图的构造（沿用 2026-10 的定稿，别乱改）
##   - 本体圆角矩形：外接 52×52 居中（80 画布四边各留 14 px 给投影），圆角 = radius 参数
##   - 外投影：本体向下偏 3 px、向外渐隐（二次衰减，近似高斯）
##   - 上内高光：本体上边缘内 3 px 混白（α 由内向外衰减）
##   - 下内底影：本体下边缘内 4 px 混深色
##   切图：`texture_margin = 36`、`expand_margin = 14`（投影画在 rect 外面，不影响布局）
##
## ## 深色配色怎么办
## 内高光是"混白"、内底影是"混深褐" —— 在深色面上这两条会反过来（白边太亮、褐影看不见）。
## 所以深色配色把高光强度压到 45%、底影换成纯黑并加强，粘土的"厚度"才还在。

const CANVAS := 80
const SS := 3                     ## 超采样倍率（4 → 3：肉眼无差，省 44% 的像素循环）
const BODY_HALF := 26.0           ## 本体半宽
const SHADOW_OFF := Vector2(0, 3)
const SHADOW_BLUR := 8.0

## 全部贴图名（`UIThemeBuilder` 只按这些名字取）
const NAMES: Array[String] = [
	"clay_surface_rest", "clay_surface_hover", "clay_surface_pressed",
	"clay_orange_rest", "clay_orange_hover", "clay_orange_pressed",
	"clay_panel", "clay_sunken", "clay_danger", "clay_disabled",
	"clay_focus", "clay_surface_focus",
]

## palette_id → { name → ImageTexture }
static var _cache: Dictionary = {}
static var _current: String = ""


## 保证某套配色的贴图都在内存里（已生成过就直接返回）。
static func ensure(palette_id: String) -> void:
	if _cache.has(palette_id):
		_current = palette_id
		return
	var d := UIPalettes.colors(palette_id)
	var dark := UIPalettes.is_dark(palette_id)
	var set: Dictionary = {}
	for name in NAMES:
		set[name] = ImageTexture.create_from_image(_build(name, d, dark))
	_cache[palette_id] = set
	_current = palette_id


## 取当前配色的某张贴图。★ 忘了先 `ensure()` 也不会崩：按默认配色兜底。
static func tex(name: String) -> Texture2D:
	if not _cache.has(_current):
		ensure(UIPalettes.DEFAULT_ID)
	var set: Dictionary = _cache[_current]
	if not set.has(name):
		push_error("[ClayTex] 没有这张贴图：%s" % name)
		return set["clay_surface_rest"]
	return set[name]


## 内存里已经生成了几套（自测/调试用）
static func cached_count() -> int:
	return _cache.size()


static func clear_cache() -> void:
	_cache.clear()
	_current = ""


# ============================================================
# 一张图的参数表
# ====================================================================================

## 每张图 = [圆角, 填充键, 描边键, 投影强度, 投影尺寸, 高光强度, 内底影强度, 是否内凹, 描边宽]
## 键名对应 `UIPalettes.KEYS` 里的 `clay_*`；空串 = 透明。
static func _spec(name: String) -> Array:
	match name:
		"clay_surface_rest":
			return [14.0, "clay_fill", "clay_border", 1.0, 6.0, 0.85, 0.10, false, 1.2]
		"clay_surface_hover":
			return [14.0, "clay_fill", "clay_hover_border", 1.1, 4.0, 0.85, 0.08, false, 1.2]
		"clay_surface_pressed":
			return [14.0, "clay_pressed_fill", "clay_hover_border", 0.0, 0.0, 0.0, 0.18, true, 1.2]
		"clay_orange_rest":
			return [14.0, "clay_primary", "clay_primary_border", 1.0, 6.0, 0.30, 0.10, false, 1.2]
		"clay_orange_hover":
			return [14.0, "clay_primary_hover", "clay_primary_border", 1.1, 4.0, 0.30, 0.08, false, 1.2]
		"clay_orange_pressed":
			return [14.0, "clay_primary_pressed", "clay_primary_border", 0.0, 0.0, 0.0, 0.22, true, 1.2]
		"clay_panel":
			return [20.0, "clay_fill", "clay_border", 1.0, 6.0, 0.85, 0.10, false, 1.2]
		"clay_sunken":
			return [10.0, "clay_sunken_fill", "clay_border", 0.0, 0.0, 0.0, 0.16, true, 1.2]
		"clay_danger":
			return [14.0, "clay_fill", "clay_danger_border", 0.8, 5.0, 0.85, 0.10, false, 1.2]
		"clay_disabled":
			return [14.0, "clay_disabled_fill", "", 0.0, 0.0, 0.0, 0.0, false, 1.2]
		"clay_focus":
			return [14.0, "", "clay_focus_border", 0.0, 0.0, 0.0, 0.0, false, 2.0]
		"clay_surface_focus":
			return [14.0, "clay_fill", "clay_focus_border", 0.0, 0.0, 0.85, 0.06, false, 2.0]
	push_error("[ClayTex] 未知贴图 %s" % name)
	return [14.0, "clay_fill", "clay_border", 0.0, 0.0, 0.0, 0.0, false, 1.2]


static func _build(name: String, pal: Dictionary, dark: bool) -> Image:
	var spec := _spec(name)
	var radius: float = float(spec[0])
	var fill: Color = pal[spec[1]] if String(spec[1]) != "" else Color(0, 0, 0, 0)
	var border: Color = pal[spec[2]] if String(spec[2]) != "" else Color(0, 0, 0, 0)
	var shadow_a: float = clampf((pal["shadow"] as Color).a * 1.3, 0.0, 0.45) * float(spec[3])
	var shadow_size: float = float(spec[4])
	var hi_a: float = float(spec[5]) * (0.45 if dark else 1.0)
	var inner_a: float = float(spec[6]) * (1.35 if dark else 1.0)
	var inset: bool = bool(spec[7])
	var border_w: float = float(spec[8])
	var ink_shadow: Color = pal["ink_shadow"]
	var shadow_col: Color = pal["shadow"]

	var n: int = CANVAS * SS
	var img: Image = Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var half: float = BODY_HALF * float(SS)
	var r: float = minf(radius, BODY_HALF) * float(SS)
	var blur: float = SHADOW_BLUR * float(SS)
	var off: Vector2 = SHADOW_OFF * float(SS)
	var c: float = float(n) * 0.5
	var bw: float = border_w * float(SS)
	var hi_w: float = 3.0 * float(SS)
	var lo_w: float = 4.0 * float(SS)
	var top_y: float = -(half - hi_w)
	var bot_y: float = half - lo_w
	var reach: float = blur * (0.55 + 0.45 * (shadow_size / SHADOW_BLUR))
	var has_shadow: bool = shadow_a > 0.0 and shadow_size > 0.0

	for y in range(n):
		var py: float = float(y) + 0.5 - c
		for x in range(n):
			var px: float = float(x) + 0.5 - c
			# 圆角矩形 SDF：<0 在内部
			var qx: float = absf(px) - (half - r)
			var qy: float = absf(py) - (half - r)
			var ox: float = maxf(qx, 0.0)
			var oy: float = maxf(qy, 0.0)
			var d: float = sqrt(ox * ox + oy * oy) + minf(maxf(qx, qy), 0.0) - r
			if d <= 0.0:
				var col: Color = fill
				if border.a > 0.0 and d > -bw:
					col = border
				else:
					# 上内高光：**只在上边那一条带里**（早先写成 "p.y<0 且贴边"，
					# 结果左右两侧的上半段也被点亮，橙块两边出现白竖条）
					if hi_a > 0.0 and py < top_y:
						var t: float = clampf(1.0 + d / hi_w, 0.0, 1.0)
						t = t * t
						if t > 0.0:
							col = col.lerp(Color(1, 1, 1, 1), hi_a * t)
					# 内底影：常态在下缘；凹槽（inset）反过来，影在上缘
					if inner_a > 0.0:
						if inset and py < -(half - lo_w):
							var ti: float = clampf(1.0 + d / lo_w, 0.0, 1.0)
							if ti > 0.0:
								col = col.lerp(ink_shadow, minf(inner_a * ti * ti, 1.0))
						elif not inset and py > bot_y:
							var ti2: float = clampf(1.0 + d / lo_w, 0.0, 1.0)
							if ti2 > 0.0:
								col = col.lerp(ink_shadow, minf(inner_a * ti2 * ti2, 1.0))
				img.set_pixel(x, y, col)
			elif has_shadow:
				# 外投影：二次衰减到 reach 处正好为 0（不要硬切），且上方比下方淡
				var sx: float = px - off.x
				var sy: float = py - off.y
				var sqx: float = absf(sx) - (half - r)
				var sqy: float = absf(sy) - (half - r)
				var sox: float = maxf(sqx, 0.0)
				var soy: float = maxf(sqy, 0.0)
				var ds: float = sqrt(sox * sox + soy * soy) + minf(maxf(sqx, sqy), 0.0) - r
				if ds > 0.0 and ds < reach:
					var k: float = 1.0 - ds / reach
					var a: float = shadow_a * k * k
					if py < 0.0:
						a *= 0.45
					img.set_pixel(x, y, Color(shadow_col.r, shadow_col.g, shadow_col.b, a))
	img.resize(CANVAS, CANVAS, Image.INTERPOLATE_LANCZOS)
	return img
