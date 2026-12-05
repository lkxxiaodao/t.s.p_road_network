class_name UIIcons
extends RefCounted

## 控件必需的基础图标 —— **只解决"浅色底上默认白色图标看不见"这一件事**。
##
## 业务图标（道路/连接/车辆/装饰…约 40 个线性图标）在 P0-2 的 `ui/icons.gd` 里做，
## 那个是 SVG 资源管线；本文件是**运行时用 Image 现画**的 4 个功能性图形
## （三角/圆点），因为它们必须在主题生成时就有，不能等素材。
##
## 为什么必须自己画：Godot 内置的 `grabber` / `arrow` / `up` / `down` 全是**白色**图形，
## 配深色主题没问题，压到奶油底（#F4EFE8）上直接消失。这是 P0-1 验收时肉眼抓到的第一个坑。

const SS := 4   ## 超采样倍率（先画 4 倍大再缩，边缘才不糊）


## 三角（用于 SpinBox 上下、Tree 折叠箭头、OptionButton 下拉）
static func triangle(size: int, color: Color, point_up: bool = true) -> ImageTexture:
	var n: int = size * SS
	var img: Image = Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(n):
		var t: float = float(y) / float(maxi(n - 1, 1))
		if not point_up:
			t = 1.0 - t
		var half: float = (float(n) * 0.5) * t
		var x0: int = int(ceil(float(n) * 0.5 - half))
		var x1: int = int(floor(float(n) * 0.5 + half))
		for x in range(maxi(x0, 0), mini(x1 + 1, n)):
			img.set_pixel(x, y, color)
	return _done(img, size)


## 朝右的三角（Tree 收起状态用）
static func triangle_right(size: int, color: Color) -> ImageTexture:
	return _rotated_right(size, color)


## 圆点（滑杆滑块）
static func circle(size: int, fill: Color, border: Color, border_w: float = 1.5) -> ImageTexture:
	var n: int = size * SS
	var img: Image = Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c: float = float(n) * 0.5
	var r: float = c - float(SS)
	var bw: float = border_w * float(SS)
	for y in range(n):
		for x in range(n):
			var d: float = Vector2(float(x) + 0.5 - c, float(y) + 0.5 - c).length()
			if d <= r - bw:
				img.set_pixel(x, y, fill)
			elif d <= r:
				img.set_pixel(x, y, border)
	return _done(img, size)


## 勾（复选框选中）—— 两段线，超采样手绘
static func check(size: int, color: Color, thick: float = 2.0) -> ImageTexture:
	var n: int = size * SS
	var img: Image = Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var w: int = maxi(1, int(thick * float(SS)))
	var p0 := Vector2(float(n) * 0.18, float(n) * 0.52)
	var p1 := Vector2(float(n) * 0.42, float(n) * 0.76)
	var p2 := Vector2(float(n) * 0.84, float(n) * 0.24)
	_segment(img, p0, p1, w, color)
	_segment(img, p1, p2, w, color)
	return _done(img, size)


## 叉（关闭 / 删除）：两条对角线
static func cross(size: int, color: Color, thick: float = 2.0) -> ImageTexture:
	var n: int = size * SS
	var img: Image = Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var w: int = maxi(1, int(thick * float(SS)))
	var lo: float = float(n) * 0.26
	var hi: float = float(n) * 0.74
	_segment(img, Vector2(lo, lo), Vector2(hi, hi), w, color)
	_segment(img, Vector2(hi, lo), Vector2(lo, hi), w, color)
	return _done(img, size)


static func _segment(img: Image, a: Vector2, b: Vector2, w: int, c: Color) -> void:
	var steps: int = int(a.distance_to(b) * 2.0) + 1
	for i in range(steps + 1):
		var p: Vector2 = a.lerp(b, float(i) / float(maxi(steps, 1)))
		for dy in range(-w, w + 1):
			for dx in range(-w, w + 1):
				var x: int = int(p.x) + dx
				var y: int = int(p.y) + dy
				if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
					if Vector2(float(dx), float(dy)).length() <= float(w):
						img.set_pixel(x, y, c)


## 圆角方框（复选框）：可带白勾 = 选中态
static func box(size: int, fill: Color, border: Color, with_check: bool = false) -> ImageTexture:
	var n: int = size * SS
	var img: Image = Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var bw: float = float(SS)
	var r: float = 3.0 * float(SS)
	var lo: float = bw * 0.5
	var hi: float = float(n) - bw * 0.5
	for y in range(n):
		for x in range(n):
			var px: float = float(x) + 0.5
			var py: float = float(y) + 0.5
			if not _in_round_rect(px, py, lo, lo, hi, hi, r):
				continue
			if not _in_round_rect(px, py, lo + bw, lo + bw, hi - bw, hi - bw, maxf(r - bw, 0.5)):
				img.set_pixel(x, y, border)
			else:
				img.set_pixel(x, y, fill)
	if with_check:
		var w: int = maxi(1, int(2.0 * float(SS)))
		_segment(img, Vector2(float(n) * 0.26, float(n) * 0.52),
			Vector2(float(n) * 0.44, float(n) * 0.70), w, Color.WHITE)
		_segment(img, Vector2(float(n) * 0.44, float(n) * 0.70),
			Vector2(float(n) * 0.76, float(n) * 0.32), w, Color.WHITE)
	return _done(img, size)


static func _in_round_rect(px: float, py: float, x0: float, y0: float, x1: float, y1: float, r: float) -> bool:
	if px < x0 or px > x1 or py < y0 or py > y1:
		return false
	var cx: float = clampf(px, x0 + r, x1 - r)
	var cy: float = clampf(py, y0 + r, y1 - r)
	return Vector2(px - cx, py - cy).length() <= r


static func _rotated_right(size: int, color: Color) -> ImageTexture:
	var n: int = size * SS
	var img: Image = Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# 尖朝右：列 x 的可见 y 范围随 x 变宽
	for x in range(n):
		var t: float = float(x) / float(maxi(n - 1, 1))
		var half: float = (float(n) * 0.5) * t
		var y0: int = int(ceil(float(n) * 0.5 - half))
		var y1: int = int(floor(float(n) * 0.5 + half))
		for y in range(maxi(y0, 0), mini(y1 + 1, n)):
			img.set_pixel(x, y, color)
	return _done(img, size)


static func _done(img: Image, size: int) -> ImageTexture:
	img.resize(size, size, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(img)


# ============================================================
# 业务图标（工具条 / 顶栏）—— 线条风，24×24 逻辑像素
# ============================================================
#
# ## 为什么画成**白色**
# 主题里 `Button` / `IconButton` 的 `icon_normal_color` / `icon_pressed_color` 是**乘算**：
# 白 × 墨色 = 墨色。所以图标只管形状，颜色（普通 / 悬停 / 按下 / 禁用）交给主题，
# 换配色、换夜间模式自动跟随，不用为 6 套配色各画一套。
#
# ## 坐标口径
# 全部用 0~24 的**逻辑像素**写（和设计稿一致），内部 ×V_SS 超采样后再 LANCZOS 缩回，
# 边缘才不毛。线宽 1.8 逻辑像素 ≈ 26 px 显示时的 2 px。
#
# ★ 结果按 (名字, 尺寸) 缓存：主题每次重建都会调，重复画 8 张图纯属浪费。

const V_SS := 4
const V_W := 1.8            ## 统一线宽（逻辑像素）

static var _v_cache: Dictionary = {}

## 当前画布的"逻辑像素 → 超采样像素"系数。★ 图标坐标一律按 24×24 的设计稿写，
## 想要更大的图标只要传更大的 `size`（`_k` 会按比例放大），不用改任何坐标。
static var _k: float = 4.0


## 道路：透视的路面（两条边线 + 中间虚线）
static func road(size: int = 24) -> ImageTexture:
	return _vcached("road", size, func(img: Image) -> void:
		_vstroke(img, [Vector2(4.5, 21), Vector2(9.2, 3)], V_W)
		_vstroke(img, [Vector2(19.5, 21), Vector2(14.8, 3)], V_W)
		_vstroke(img, [Vector2(12, 20.5), Vector2(12, 16.5)], V_W)
		_vstroke(img, [Vector2(12, 13.5), Vector2(12, 10.5)], V_W)
		_vstroke(img, [Vector2(12, 7.5), Vector2(12, 5.5)], V_W))


## 连接：两个节点 + 一条带箭头的 S 形连接线
## ★ 名字不能叫 `connect`：那是 Object 的原生方法，重名会直接编译不过。
static func link(size: int = 24) -> ImageTexture:
	return _vcached("link", size, func(img: Image) -> void:
		_vring(img, Vector2(5.5, 18.5), 2.4, V_W)
		_vring(img, Vector2(18.5, 5.5), 2.4, V_W)
		# 三次贝塞尔：从左下节点出发，先横后竖，落在右上节点
		var p0 := Vector2(7.8, 17.6)
		var p1 := Vector2(13.5, 17.0)
		var p2 := Vector2(10.5, 7.0)
		var p3 := Vector2(16.2, 6.4)
		var pts: Array = []
		for i in 13:
			var t := float(i) / 12.0
			var u := 1.0 - t
			pts.append(u * u * u * p0 + 3.0 * u * u * t * p1 + 3.0 * u * t * t * p2 + t * t * t * p3)
		_vstroke(img, pts, V_W)
		# 箭头（指向右上节点）
		_vstroke(img, [Vector2(16.4, 10.6), Vector2(16.6, 6.2), Vector2(12.2, 6.6)], V_W))


## 车辆：侧视小车（车身 + 驾驶舱 + 两个轮子）
static func car(size: int = 24) -> ImageTexture:
	return _vcached("car", size, func(img: Image) -> void:
		_vstroke(img, [Vector2(7.4, 10.2), Vector2(9.4, 6.2), Vector2(15.2, 6.2), Vector2(17.4, 10.2)], V_W)
		_vrrect(img, 3.2, 10.2, 20.8, 16.4, 2.2, V_W)
		_vring(img, Vector2(8.0, 17.0), 2.2, V_W)
		_vring(img, Vector2(16.0, 17.0), 2.2, V_W))


## 装饰：一棵针叶树（两层三角冠 + 树干）。★ 原来画的是"圆冠"，缩到 26 px 看着像"小人"，
## 换成三角形树冠后一眼是树。
static func tree(size: int = 24) -> ImageTexture:
	return _vcached("tree", size, func(img: Image) -> void:
		_vstroke(img, [Vector2(12, 2.8), Vector2(5.4, 11.6), Vector2(18.6, 11.6), Vector2(12, 2.8)], V_W)
		_vstroke(img, [Vector2(12, 8.6), Vector2(3.8, 16.6), Vector2(20.2, 16.6), Vector2(12, 8.6)], V_W)
		_vstroke(img, [Vector2(12, 16.6), Vector2(12, 21.2)], V_W))


## 测量：一把斜放 45° 的直尺（长边带刻度）。
## ★ 水平放的尺子缩到 26 px 就是一个方块，认不出来；斜放 + 刻度才是"尺子"。
static func ruler(size: int = 24) -> ImageTexture:
	return _vcached("ruler", size, func(img: Image) -> void:
		var c := Vector2(12, 12)
		var dir := Vector2(0.7071, -0.7071)      # 沿尺身方向（右下 → 右上）
		var nrm := Vector2(0.7071, 0.7071)       # 尺宽方向
		var half_len := 10.2
		var half_w := 3.6
		var a := c - dir * half_len - nrm * half_w
		var b := c + dir * half_len - nrm * half_w
		var d := c + dir * half_len + nrm * half_w
		var e := c - dir * half_len + nrm * half_w
		_vstroke(img, [a, b, d, e, a], V_W)
		# 刻度：从"上"长边往里画，长短交替
		for i in 6:
			var t := -half_len + 2.6 + float(i) * 3.05
			var base := c + dir * t - nrm * half_w
			var len_tick := 3.0 if i % 2 == 0 else 1.9
			_vstroke(img, [base, base + nrm * len_tick], V_W * 0.85))


## 吸附：马蹄形磁铁（U 形 + 两端极靴）
static func magnet(size: int = 24) -> ImageTexture:
	return _vcached("magnet", size, func(img: Image) -> void:
		# ★ 圆弧取 0°→180°：Godot 画布 y 向下，sin(90°)=+1 才是**下方**。
		#   （原来写 PI→TAU 画成了上半圆，磁铁变成"拱门 + 两条朝上的腿"。）
		_vstroke(img, _varc(Vector2(12, 13.6), 6.4, 0.0, PI, 18), V_W)
		_vstroke(img, [Vector2(5.6, 13.6), Vector2(5.6, 4.6)], V_W)
		_vstroke(img, [Vector2(18.4, 13.6), Vector2(18.4, 4.6)], V_W)
		# 腿端的极靴横杠（比腿宽一圈，才像磁铁而不是"笑脸"）
		_vstroke(img, [Vector2(2.6, 4.6), Vector2(8.6, 4.6)], V_W)
		_vstroke(img, [Vector2(15.4, 4.6), Vector2(21.4, 4.6)], V_W))


## 撤销：逆时针回转箭头
static func undo(size: int = 24) -> ImageTexture:
	return _vcached("undo", size, func(img: Image) -> void:
		_vstroke(img, _varc(Vector2(12, 13.4), 6.6, PI * 0.92, PI * 2.02, 18), V_W)
		_vstroke(img, [Vector2(5.4, 8.4), Vector2(5.6, 13.6), Vector2(10.6, 13.2)], V_W))


## 重做：顺时针回转箭头（撤销的镜像）
static func redo(size: int = 24) -> ImageTexture:
	return _vcached("redo", size, func(img: Image) -> void:
		_vstroke(img, _varc(Vector2(12, 13.4), 6.6, PI * 0.98, PI * 2.08, 18), V_W)
		_vstroke(img, [Vector2(18.6, 8.4), Vector2(18.4, 13.6), Vector2(13.4, 13.2)], V_W))


# ============================================================
# 矢量绘制小工具（逻辑坐标 → 超采样像素）
# ============================================================

static func _vcached(key: String, size: int, draw: Callable) -> ImageTexture:
	var ck := "%s@%d" % [key, size]
	if _v_cache.has(ck):
		return _v_cache[ck]
	_k = float(size) / 24.0 * float(V_SS)
	var n: int = size * V_SS
	var img: Image = Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	draw.call(img)
	var tex := _done(img, size)
	_v_cache[ck] = tex
	return tex


## 折线描边（圆头、圆角连接）
static func _vstroke(img: Image, pts: Array, w: float, col: Color = Color.WHITE) -> void:
	var k := _k
	for i in pts.size() - 1:
		var a: Vector2 = (pts[i] as Vector2) * k
		var b: Vector2 = (pts[i + 1] as Vector2) * k
		_vseg(img, a, b, w * k, col)


## 圆角矩形描边
static func _vrrect(img: Image, x0: float, y0: float, x1: float, y1: float,
		r: float, w: float, col: Color = Color.WHITE) -> void:
	var pts: Array = []
	var steps := 6
	var corners := [
		[Vector2(x1 - r, y0 + r), -PI * 0.5], [Vector2(x1 - r, y1 - r), 0.0],
		[Vector2(x0 + r, y1 - r), PI * 0.5], [Vector2(x0 + r, y0 + r), PI],
	]
	for c in corners:
		var ctr: Vector2 = c[0]
		var a0: float = c[1]
		for i in steps + 1:
			var a := a0 + PI * 0.5 * float(i) / float(steps)
			pts.append(ctr + Vector2(cos(a), sin(a)) * r)
	pts.append(pts[0])
	_vstroke(img, pts, w, col)


## 圆环描边
static func _vring(img: Image, c: Vector2, r: float, w: float, col: Color = Color.WHITE) -> void:
	_vstroke(img, _varc(c, r, 0.0, TAU, 28), w, col)


## 圆弧采样点（逻辑坐标）
static func _varc(c: Vector2, r: float, a0: float, a1: float, steps: int) -> Array:
	var pts: Array = []
	for i in steps + 1:
		var a := lerpf(a0, a1, float(i) / float(steps))
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


## 圆头线段：沿线段步进盖圆章
static func _vseg(img: Image, a: Vector2, b: Vector2, w: float, col: Color) -> void:
	var steps: int = int(a.distance_to(b) * 1.5) + 1
	var r: float = w * 0.5
	for i in steps + 1:
		_vdisc(img, a.lerp(b, float(i) / float(steps)), r, col)


## 实心圆（只写覆盖到的像素）
static func _vdisc(img: Image, c: Vector2, r: float, col: Color) -> void:
	var x0: int = maxi(int(c.x - r - 1.0), 0)
	var x1: int = mini(int(c.x + r + 1.0), img.get_width() - 1)
	var y0: int = maxi(int(c.y - r - 1.0), 0)
	var y1: int = mini(int(c.y + r + 1.0), img.get_height() - 1)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if Vector2(float(x) + 0.5 - c.x, float(y) + 0.5 - c.y).length() <= r:
				img.set_pixel(x, y, col)
