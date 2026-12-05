class_name UITokens
extends RefCounted

## 设计令牌 —— **全工程唯一视觉真值**。
##
## ## 两类令牌
## - **尺寸 / 圆角 / 字号 / 字体**：还是 `const`（不随配色变）。
## - **颜色**：改成 `static var`，值来自 `ui/palettes.gd`。
##   切换配色 = `UITokens.apply("graphite")` 一行，之后所有 `UITokens.XXX` 立刻是新值。
##
## ## 为什么颜色是「脚本里的变量」而不是「主题文件里手填的值」
##   1. 画布（`grid_canvas.gd` / `road_layer.gd`）不走 Theme —— 它自己 draw，必须能读到同一份色值；
##   2. 20+ 控件变体靠代码生成比手搓 .tres 可靠，且能 diff、能重跑、能回归；
##   3. 主题要在**运行期**切换（换配色 / 夜间模式），常量做不到。
##
## ## 换配色后必须做的三件事（`ThemeBus.apply()` 已经替你做了）
##   1. 重建 Theme 并挂到 root（`UIThemeBuilder.build()`）；
##   2. 画布三层把 `UITokens.revision` 加进各自的画面签名（否则"数据没变、画面不动"）；
##   3. 缓存了颜色的控件（ColorRect 发丝线、面板里的 `add_theme_color_override`）要刷新。
##
## ⚠ 本文件**不引用任何东西**（不含 EditorApp / 不含场景），避免 GDScript 编译依赖环。

# ============================================================
# 尺寸 / 圆角 / 间距 / 字号（不随配色变，保持 const）
# ============================================================

const R_XS := 6      ## 标签、色块、勾选框
const R_SM := 10     ## 输入框、小按钮、列表项
const R_MD := 14     ## 常规按钮、下拉、Tab
const R_LG := 20     ## 面板、卡片、弹出层
const R_XL := 28     ## 主面板外框、模态框
const R_PILL := 999  ## 胶囊（状态、图层开关、图标按钮）

const S1 := 4
const S2 := 8
const S3 := 12
const S4 := 16
const S5 := 20

## ★ 2026-10-27 整体放大 2~3 px：原来 11~20 在 1080p 上偏小、高 DPI/大屏更难读。
##   放大后框架高度（§2.2）与各栏内边距必须同步长，否则会"字顶出栏"。
const T_DISPLAY := 23   ## 面板大标题
const T_TITLE := 18     ## 区块标题
const T_BODY := 16      ## 正文、按钮文字
const T_LABEL := 15     ## 字段名、Tab、状态栏
const T_CAP := 13       ## 单位、快捷键提示

const FONT_REGULAR := "res://assets/fonts/SourceHanSansCN-Regular.otf"
const FONT_MEDIUM := "res://assets/fonts/SourceHanSansCN-Medium.otf"

const BORDER_W := 1     ## 常规描边
const FOCUS_W := 2      ## 焦点环
const FOCUS_EXPAND := 2

## ★ 高度是从字号推出来的：正文 16 / 标签 15 / 提示 13。
const TOP_BAR_H := 76          ## 顶栏
const TOOL_RAIL_W := 68        ## 左栏
const ICON_BTN := 52           ## 工具条图标按钮边长
const CONTEXT_BAR_H := 52      ## 上下文条
const DOCK_W_DEFAULT := 420    ## 坞宽默认
const DOCK_W_MIN := 380
const DOCK_W_MAX := 560
const DOCK_HEAD_H := 44        ## 坞段头
const LAYER_RAIL_W := 58       ## 图层胶囊列宽
const STATUS_BAR_H := 42       ## 状态栏
const HINT_BAR_H := 32         ## 键位提示条
const BAR_GAP := 4             ## 相邻两条栏之间的缝

const FIELD_W := 112           ## 属性面板字段名列宽
const SECTION_HEAD_H := 36     ## 面板内小节头

# ============================================================
# 颜色（随配色变）
# ============================================================

## 当前配色 id 与版本号。**版本号每换一次配色 +1** —— 画布各层把它算进画面签名。
static var palette_id: String = UIPalettes.DEFAULT_ID
static var revision: int = 0
static var _colors: Dictionary = {}

# --- 中性（粘土基底）---
static var SURFACE_0: Color      ## 窗口/画布底色
static var SURFACE_1: Color      ## 面板/卡片正面
static var SURFACE_2: Color      ## 面板内次级块
static var SURFACE_3: Color      ## 分隔线、按下的凹槽、禁用底
static var INK_1: Color          ## 主文字
static var INK_2: Color          ## 次级文字、字段名
static var INK_3: Color          ## 提示文字、占位符、单位

# --- 网格四档（画在路面之下）---
static var GRID_FINE: Color
static var GRID_MAJOR: Color
static var GRID_BOLD: Color
static var GRID_AXIS: Color

# --- 品牌主色（历史名字叫 ORANGE_*，改配色后不一定是橙）---
static var ORANGE_50: Color
static var ORANGE_100: Color
static var ORANGE_300: Color
static var ORANGE_500: Color
static var ORANGE_600: Color
static var ORANGE_700: Color
static var ORANGE_800: Color
static var ON_BRAND: Color       ## 主按钮上的字

# --- 语义色 ---
static var RED_500: Color
static var RED_50: Color
static var AMBER_500: Color
static var AMBER_50: Color
static var GREEN_500: Color
static var GREEN_50: Color
static var BLUE_500: Color

# --- 提示条 ---
static var TOOLTIP_BG: Color
static var TOOLTIP_FG: Color

# --- 画布：路面 ---
static var ROAD_DRIVING: Color
static var ROAD_BUS: Color
static var ROAD_BIKING: Color
static var ROAD_SIDEWALK: Color
static var ROAD_LEFT_TURN: Color
static var ROAD_EDGE: Color
static var ROAD_JUNCTION: Color
static var ROAD_ISLAND: Color
static var ROAD_ISLAND_EDGE: Color

# --- 画布：连接曲线（按转向）---
## ⚠ 掉头**不能用红**：红是"冲突"专用（CONFLICT），两者同时出现时必须能分开。
static var TURN_STRAIGHT: Color
static var TURN_LEFT: Color
static var TURN_RIGHT: Color
static var TURN_UTURN: Color
static var TURN_CROSSWALK: Color

# --- 画布：交互反馈 ---
static var SEL_RING: Color       ## 选中描边
static var SEL_GLOW: Color       ## 选中光晕（画在描边下面）
static var NODE_DOT: Color
static var NODE_EDGE: Color
static var SNAP_OK: Color
static var SNAP_FREE: Color
static var CONFLICT: Color

# --- 标线 / 箭头 ---
static var ARROW: Color
static var MARK_WHITE: Color
static var MARK_YELLOW: Color

# --- 信号灯态 ---
static var TLS_G: Color
static var TLS_G_SOFT: Color
static var TLS_Y: Color
static var TLS_R: Color
static var TLS_OFF: Color

# --- 设施图标 ---
static var FACILITY_DET: Color
static var FACILITY_STOP: Color
static var FACILITY_PARK: Color

# --- 粘土外投影（只有外投影是令牌；内高光/内底影烘进 9-patch）---
static var SHADOW_REST: Color


## 令牌名 → 颜色。给"按名字取色"的场景用（`ThemedLine`、调试、对比度自检）。
## ★ 名字写错不会崩：返回洋红，一眼能看出来。
static func c(name: String) -> Color:
	if _colors.has(name):
		return _colors[name]
	push_error("[UITokens] 没有这个颜色令牌：%s" % name)
	return Color(1, 0, 1, 1)


static func is_dark() -> bool:
	return UIPalettes.is_dark(palette_id)


## 应用一套配色。**只改内存里的值**，不碰 Theme / 不发信号 ——
## 重建主题、通知画布重绘都由 `ThemeBus.apply()` 统一做（那里才知道"怎么通知"）。
static func apply(id: String) -> void:
	var use_id := id if UIPalettes.has(id) else UIPalettes.DEFAULT_ID
	var d := UIPalettes.colors(use_id)
	_colors = d
	palette_id = use_id
	revision += 1

	SURFACE_0 = d["surface_0"]
	SURFACE_1 = d["surface_1"]
	SURFACE_2 = d["surface_2"]
	SURFACE_3 = d["surface_3"]
	INK_1 = d["ink_1"]
	INK_2 = d["ink_2"]
	INK_3 = d["ink_3"]

	GRID_FINE = d["grid_fine"]
	GRID_MAJOR = d["grid_major"]
	GRID_BOLD = d["grid_bold"]
	GRID_AXIS = d["grid_axis"]

	ORANGE_50 = d["brand_50"]
	ORANGE_100 = d["brand_100"]
	ORANGE_300 = d["brand_300"]
	ORANGE_500 = d["brand_500"]
	ORANGE_600 = d["brand_600"]
	ORANGE_700 = d["brand_700"]
	ORANGE_800 = d["brand_800"]
	ON_BRAND = d["on_brand"]

	RED_500 = d["red_500"]
	RED_50 = d["red_50"]
	AMBER_500 = d["amber_500"]
	AMBER_50 = d["amber_50"]
	GREEN_500 = d["green_500"]
	GREEN_50 = d["green_50"]
	BLUE_500 = d["blue_500"]

	TOOLTIP_BG = d["tooltip_bg"]
	TOOLTIP_FG = d["tooltip_fg"]

	ROAD_DRIVING = d["road_driving"]
	ROAD_BUS = d["road_bus"]
	ROAD_BIKING = d["road_biking"]
	ROAD_SIDEWALK = d["road_sidewalk"]
	ROAD_LEFT_TURN = d["road_left_turn"]
	ROAD_EDGE = d["road_edge"]
	ROAD_JUNCTION = d["road_junction"]
	ROAD_ISLAND = d["road_island"]
	ROAD_ISLAND_EDGE = d["road_island_edge"]

	TURN_STRAIGHT = d["turn_straight"]
	TURN_LEFT = d["turn_left"]
	TURN_RIGHT = d["turn_right"]
	TURN_UTURN = d["turn_uturn"]
	TURN_CROSSWALK = d["turn_crosswalk"]

	SEL_RING = d["sel_ring"]
	SEL_GLOW = d["sel_glow"]
	NODE_DOT = d["node_dot"]
	NODE_EDGE = d["node_edge"]
	SNAP_OK = d["snap_ok"]
	SNAP_FREE = d["snap_free"]
	CONFLICT = d["conflict"]

	ARROW = d["arrow"]
	MARK_WHITE = d["mark_white"]
	MARK_YELLOW = d["mark_yellow"]

	TLS_G = d["tls_g"]
	TLS_G_SOFT = d["tls_g_soft"]
	TLS_Y = d["tls_y"]
	TLS_R = d["tls_r"]
	TLS_OFF = d["tls_off"]

	FACILITY_DET = d["facility_det"]
	FACILITY_STOP = d["facility_stop"]
	FACILITY_PARK = d["facility_park"]

	SHADOW_REST = d["shadow"]


## 数字/坐标专用字体：等宽数字变体（`tnum`），否则状态栏坐标跳动时会左右抖。
static func tnum_font() -> FontVariation:
	var fv := FontVariation.new()
	fv.base_font = load(FONT_REGULAR)
	var feats: Dictionary = {}
	feats["tnum"] = 1
	fv.opentype_features = feats
	return fv


## 十六进制字符串（不带 #），给日志/调试用。
static func hex(c: Color) -> String:
	return "#" + c.to_html(false)


# ★ 静态变量没有"声明即赋值"的默认色：脚本一加载就按默认配色铺一遍，
#   这样即使有人绕过 ThemeBus 直接读令牌也不会拿到洋红。
static func _static_init() -> void:
	apply(UIPalettes.DEFAULT_ID)
	revision = 0
