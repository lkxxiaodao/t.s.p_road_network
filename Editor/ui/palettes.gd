class_name UIPalettes
extends RefCounted

## 配色方案 —— **颜色真值**。`ui/tokens.gd` 里的颜色全部从这里取，切换配色只改一行。
##
## ## 怎么加一套新配色
## 1. 在 `DEFS` 里加一项，键是**全部** `KEYS`（少一个会在 `UITokens.apply()` 里报错并回退）；
## 2. 跑 `ui/check_contrast.gd`（它会遍历所有配色），把 LOW 项修掉；
## 3. 不用改任何面板 —— 面板只读 `UITokens.*`。
##
## ## 语义约定（浅色 / 深色**方向相反**，别照抄）
## | 键 | 浅色 | 深色 |
## | --- | --- | --- |
## | `surface_0` | 画布底（最暗的那层"桌面"） | 画布底（最暗） |
## | `surface_1` | 卡片正面（最亮） | 卡片正面（比 0 亮一档） |
## | `brand_50/100` | 选中底（极浅） | 选中底（极暗的染色） |
## | `brand_800` | 选中态文字（最深） | 选中态文字（最亮） |
## | `road_edge` | 比路面**深**一档 | 比路面**亮**一档 |
## | `clay_*_hover` | 比 rest **深** | 比 rest **亮** |
##
## ⚠ 本文件**不引用任何东西**（不含 EditorApp / 场景），避免 GDScript 编译依赖环。

const DEFAULT_ID := "clay"

## 全部配色键。`UITokens.apply()` 按它逐个取值，缺键 = 这套配色写坏了。
const KEYS: Array[String] = [
	# --- 界面中性 ---
	"surface_0", "surface_1", "surface_2", "surface_3",
	"ink_1", "ink_2", "ink_3",
	# --- 品牌主色（选中 / 主操作 / 焦点）---
	"brand_50", "brand_100", "brand_300", "brand_500", "brand_600", "brand_700", "brand_800",
	"on_brand",
	# --- 语义色 ---
	"red_500", "red_50", "amber_500", "amber_50", "green_500", "green_50", "blue_500",
	# --- 提示条（深色底白字 / 浅色底深字）---
	"tooltip_bg", "tooltip_fg",
	# --- 网格四档 ---
	"grid_fine", "grid_major", "grid_bold", "grid_axis",
	# --- 路面 ---
	"road_driving", "road_bus", "road_biking", "road_sidewalk", "road_left_turn",
	"road_edge", "road_junction", "road_island", "road_island_edge",
	# --- 连接曲线（按转向）---
	"turn_straight", "turn_left", "turn_right", "turn_uturn", "turn_crosswalk",
	# --- 交互反馈 ---
	"sel_ring", "sel_glow", "node_dot", "node_edge", "snap_ok", "snap_free", "conflict",
	# --- 标线 / 箭头 ---
	"arrow", "mark_white", "mark_yellow",
	# --- 信号灯态（配时矩阵与画布染色共用）---
	"tls_g", "tls_g_soft", "tls_y", "tls_r", "tls_off",
	# --- 设施图标 ---
	"facility_det", "facility_stop", "facility_park",
	# --- 粘土 9-patch 专用（内高光/内底影/投影的色源）---
	"shadow", "ink_shadow",
	"clay_fill", "clay_border", "clay_hover_border", "clay_pressed_fill",
	"clay_sunken_fill", "clay_disabled_fill",
	"clay_primary", "clay_primary_hover", "clay_primary_pressed", "clay_primary_border",
	"clay_danger_border", "clay_focus_border",
]

## 显示顺序（也是设置面板里的顺序）：先浅色后夜间。
const ORDER: Array[String] = ["clay", "celadon", "mist", "lilac", "graphite", "midnight"]

## id → { name, dark, hint, colors }
const DEFS := {
	# ============================================================
	# 粘土橙（默认，2026-10 定稿的原始取值，一个字节都没动）
	# ============================================================
	"clay": {
		"name": "粘土橙", "dark": false, "hint": "默认配色",
		"colors": {
			"surface_0": Color("#F4EFE8"), "surface_1": Color("#FFFDF9"),
			"surface_2": Color("#F7F2EA"), "surface_3": Color("#ECE4D9"),
			"ink_1": Color("#3D3630"), "ink_2": Color("#7A6E63"), "ink_3": Color("#9E9285"),
			"brand_50": Color("#FFF1E6"), "brand_100": Color("#FFD9BE"), "brand_300": Color("#FFB273"),
			"brand_500": Color("#F58F3C"), "brand_600": Color("#E0762A"), "brand_700": Color("#C25F1C"),
			"brand_800": Color("#8A4212"), "on_brand": Color.WHITE,
			"red_500": Color("#E2564A"), "red_50": Color("#FDECE9"),
			"amber_500": Color("#E8A93C"), "amber_50": Color("#FDF4E3"),
			"green_500": Color("#4FA96B"), "green_50": Color("#EAF6ED"),
			"blue_500": Color("#4A86C8"),
			"tooltip_bg": Color("#3D3630"), "tooltip_fg": Color(1, 1, 1, 0.95),
			"grid_fine": Color("#C1B8AD"), "grid_major": Color("#9C9186"),
			"grid_bold": Color("#6E655C"), "grid_axis": Color("#3D3630"),
			"road_driving": Color("#B9B3AA"), "road_bus": Color("#9E96C4"),
			"road_biking": Color("#8FBF8E"), "road_sidewalk": Color("#CFC8BB"),
			"road_left_turn": Color("#B08A63"), "road_edge": Color("#A79F94"),
			"road_junction": Color("#AFA89D"), "road_island": Color("#E8E2D6"),
			"road_island_edge": Color.WHITE,
			"turn_straight": Color("#4A86C8"), "turn_left": Color("#C25F1C"),
			"turn_right": Color("#3F8A55"), "turn_uturn": Color("#8E6BB5"),
			"turn_crosswalk": Color("#8C97A8"),
			"sel_ring": Color("#F58F3C"), "sel_glow": Color("#FFF1E6"),
			"node_dot": Color("#FFFDF9"), "node_edge": Color("#7A6E63"),
			"snap_ok": Color("#4FA96B"), "snap_free": Color("#E0762A"), "conflict": Color("#E2564A"),
			"arrow": Color("#F7F3EC"), "mark_white": Color.WHITE, "mark_yellow": Color("#F2C230"),
			"tls_g": Color("#2E7D32"), "tls_g_soft": Color("#7CC08A"), "tls_y": Color("#E0A320"),
			"tls_r": Color("#C0392B"), "tls_off": Color("#9AA0A6"),
			"facility_det": Color("#2A9D8F"), "facility_stop": Color("#E9A23B"),
			"facility_park": Color("#5B7BD5"),
			"shadow": Color(120.0 / 255.0, 90.0 / 255.0, 60.0 / 255.0, 0.14),
			"ink_shadow": Color(140.0 / 255.0, 105.0 / 255.0, 70.0 / 255.0, 1.0),
			"clay_fill": Color("#FFFDF9"), "clay_border": Color("#ECE4D9"),
			"clay_hover_border": Color("#FFB273"), "clay_pressed_fill": Color("#F7F2EA"),
			"clay_sunken_fill": Color("#F7F2EA"), "clay_disabled_fill": Color("#ECE4D9"),
			"clay_primary": Color("#E0762A"), "clay_primary_hover": Color("#C25F1C"),
			"clay_primary_pressed": Color("#A94D12"), "clay_primary_border": Color("#C25F1C"),
			"clay_danger_border": Color("#E2564A"), "clay_focus_border": Color("#F58F3C"),
		},
	},

	# ============================================================
	# 青瓷（浅色 · 青绿主色）
	# ============================================================
	"celadon": {
		"name": "青瓷", "dark": false, "hint": "浅色 · 青绿",
		"colors": {
			"surface_0": Color("#EDF1EE"), "surface_1": Color("#FAFCFA"),
			"surface_2": Color("#F0F4F1"), "surface_3": Color("#DDE5DF"),
			"ink_1": Color("#26332E"), "ink_2": Color("#566761"), "ink_3": Color("#849389"),
			"brand_50": Color("#E4F4EE"), "brand_100": Color("#C2E6D8"), "brand_300": Color("#7CC8AC"),
			"brand_500": Color("#2C9C7C"), "brand_600": Color("#22826A"), "brand_700": Color("#1A6854"),
			"brand_800": Color("#114739"), "on_brand": Color.WHITE,
			"red_500": Color("#D6483F"), "red_50": Color("#FBEAE8"),
			"amber_500": Color("#D6972A"), "amber_50": Color("#FBF1DD"),
			"green_500": Color("#3B9960"), "green_50": Color("#E6F4EB"),
			"blue_500": Color("#3B7CBF"),
			"tooltip_bg": Color("#26332E"), "tooltip_fg": Color(1, 1, 1, 0.95),
			"grid_fine": Color("#B4C1B8"), "grid_major": Color("#8D9D94"),
			"grid_bold": Color("#68786F"), "grid_axis": Color("#26332E"),
			"road_driving": Color("#B1BAB4"), "road_bus": Color("#9A96C4"),
			"road_biking": Color("#8ABD93"), "road_sidewalk": Color("#C8D1CA"),
			"road_left_turn": Color("#A68B6B"), "road_edge": Color("#98A29B"),
			"road_junction": Color("#A5AFA8"), "road_island": Color("#E5EBE6"),
			"road_island_edge": Color.WHITE,
			"turn_straight": Color("#3B7CBF"), "turn_left": Color("#B5671F"),
			"turn_right": Color("#2E8756"), "turn_uturn": Color("#8768B3"),
			"turn_crosswalk": Color("#8592A4"),
			"sel_ring": Color("#2C9C7C"), "sel_glow": Color("#E4F4EE"),
			"node_dot": Color("#FAFCFA"), "node_edge": Color("#566761"),
			"snap_ok": Color("#3B9960"), "snap_free": Color("#22826A"), "conflict": Color("#D6483F"),
			"arrow": Color("#F3F7F4"), "mark_white": Color.WHITE, "mark_yellow": Color("#F0C230"),
			"tls_g": Color("#2E7D32"), "tls_g_soft": Color("#7CC08A"), "tls_y": Color("#E0A320"),
			"tls_r": Color("#C0392B"), "tls_off": Color("#98A19D"),
			"facility_det": Color("#2A9D8F"), "facility_stop": Color("#E9A23B"),
			"facility_park": Color("#5B7BD5"),
			"shadow": Color(60.0 / 255.0, 92.0 / 255.0, 80.0 / 255.0, 0.16),
			"ink_shadow": Color(70.0 / 255.0, 104.0 / 255.0, 92.0 / 255.0, 1.0),
			"clay_fill": Color("#FAFCFA"), "clay_border": Color("#DDE5DF"),
			"clay_hover_border": Color("#7CC8AC"), "clay_pressed_fill": Color("#F0F4F1"),
			"clay_sunken_fill": Color("#F0F4F1"), "clay_disabled_fill": Color("#DDE5DF"),
			"clay_primary": Color("#22826A"), "clay_primary_hover": Color("#1A6854"),
			"clay_primary_pressed": Color("#114739"), "clay_primary_border": Color("#1A6854"),
			"clay_danger_border": Color("#D6483F"), "clay_focus_border": Color("#2C9C7C"),
		},
	},

	# ============================================================
	# 雾蓝（浅色 · 蓝主色）
	# ============================================================
	"mist": {
		"name": "雾蓝", "dark": false, "hint": "浅色 · 蓝",
		"colors": {
			"surface_0": Color("#ECF0F5"), "surface_1": Color("#FAFBFD"),
			"surface_2": Color("#EFF3F8"), "surface_3": Color("#DCE3EB"),
			"ink_1": Color("#242E3C"), "ink_2": Color("#566475"), "ink_3": Color("#8794A4"),
			"brand_50": Color("#E6EFFB"), "brand_100": Color("#C5DBF6"), "brand_300": Color("#80B2EA"),
			"brand_500": Color("#3D82D5"), "brand_600": Color("#2E6CBD"), "brand_700": Color("#245698"),
			"brand_800": Color("#193C6C"), "on_brand": Color.WHITE,
			"red_500": Color("#D4433D"), "red_50": Color("#FAEAE8"),
			"amber_500": Color("#D7962A"), "amber_50": Color("#FBF1DD"),
			"green_500": Color("#3D9862"), "green_50": Color("#E6F4EB"),
			"blue_500": Color("#5B76D0"),
			"tooltip_bg": Color("#242E3C"), "tooltip_fg": Color(1, 1, 1, 0.95),
			"grid_fine": Color("#B3BECC"), "grid_major": Color("#8D9BAD"),
			"grid_bold": Color("#667485"), "grid_axis": Color("#242E3C"),
			"road_driving": Color("#B2B9C2"), "road_bus": Color("#9B96C5"),
			"road_biking": Color("#8ABD96"), "road_sidewalk": Color("#CAD0D8"),
			"road_left_turn": Color("#A68B72"), "road_edge": Color("#99A1AB"),
			"road_junction": Color("#A6AEB8"), "road_island": Color("#E6EAF0"),
			"road_island_edge": Color.WHITE,
			"turn_straight": Color("#3D82D5"), "turn_left": Color("#B5671F"),
			"turn_right": Color("#2E8756"), "turn_uturn": Color("#8768B3"),
			"turn_crosswalk": Color("#848FA1"),
			"sel_ring": Color("#3D82D5"), "sel_glow": Color("#E6EFFB"),
			"node_dot": Color("#FAFBFD"), "node_edge": Color("#566475"),
			"snap_ok": Color("#3D9862"), "snap_free": Color("#2E6CBD"), "conflict": Color("#D4433D"),
			"arrow": Color("#F2F5FA"), "mark_white": Color.WHITE, "mark_yellow": Color("#F0C230"),
			"tls_g": Color("#2E7D32"), "tls_g_soft": Color("#7CC08A"), "tls_y": Color("#E0A320"),
			"tls_r": Color("#C0392B"), "tls_off": Color("#98A0AB"),
			"facility_det": Color("#2A9D8F"), "facility_stop": Color("#E9A23B"),
			"facility_park": Color("#5B7BD5"),
			"shadow": Color(52.0 / 255.0, 72.0 / 255.0, 104.0 / 255.0, 0.16),
			"ink_shadow": Color(66.0 / 255.0, 86.0 / 255.0, 118.0 / 255.0, 1.0),
			"clay_fill": Color("#FAFBFD"), "clay_border": Color("#DCE3EB"),
			"clay_hover_border": Color("#80B2EA"), "clay_pressed_fill": Color("#EFF3F8"),
			"clay_sunken_fill": Color("#EFF3F8"), "clay_disabled_fill": Color("#DCE3EB"),
			"clay_primary": Color("#2E6CBD"), "clay_primary_hover": Color("#245698"),
			"clay_primary_pressed": Color("#193C6C"), "clay_primary_border": Color("#245698"),
			"clay_danger_border": Color("#D4433D"), "clay_focus_border": Color("#3D82D5"),
		},
	},

	# ============================================================
	# 藤紫（浅色 · 紫主色；掉头改用品红，与品牌紫拉开）
	# ============================================================
	"lilac": {
		"name": "藤紫", "dark": false, "hint": "浅色 · 紫",
		"colors": {
			"surface_0": Color("#F0EDF5"), "surface_1": Color("#FCFBFE"),
			"surface_2": Color("#F2EFF8"), "surface_3": Color("#E1DBEA"),
			"ink_1": Color("#30283B"), "ink_2": Color("#645975"), "ink_3": Color("#9389A1"),
			"brand_50": Color("#F0E9FB"), "brand_100": Color("#DAC9F5"), "brand_300": Color("#AE8DE6"),
			"brand_500": Color("#8055D0"), "brand_600": Color("#6A42BB"), "brand_700": Color("#563499"),
			"brand_800": Color("#3C246F"), "on_brand": Color.WHITE,
			"red_500": Color("#D4433D"), "red_50": Color("#FAEAE8"),
			"amber_500": Color("#D7962A"), "amber_50": Color("#FBF1DD"),
			"green_500": Color("#3D9862"), "green_50": Color("#E6F4EB"),
			"blue_500": Color("#3D82D5"),
			"tooltip_bg": Color("#30283B"), "tooltip_fg": Color(1, 1, 1, 0.95),
			"grid_fine": Color("#BAB3C7"), "grid_major": Color("#978DAA"),
			"grid_bold": Color("#706683"), "grid_axis": Color("#30283B"),
			"road_driving": Color("#B7B3BF"), "road_bus": Color("#9F95C8"),
			"road_biking": Color("#8DBD95"), "road_sidewalk": Color("#CECAD5"),
			"road_left_turn": Color("#A78B74"), "road_edge": Color("#9F9BA9"),
			"road_junction": Color("#ACA8B5"), "road_island": Color("#E9E6EE"),
			"road_island_edge": Color.WHITE,
			"turn_straight": Color("#3D82D5"), "turn_left": Color("#B5671F"),
			"turn_right": Color("#2E8756"), "turn_uturn": Color("#2E8B9C"),
			"turn_crosswalk": Color("#8A8FA3"),
			"sel_ring": Color("#8055D0"), "sel_glow": Color("#F0E9FB"),
			"node_dot": Color("#FCFBFE"), "node_edge": Color("#645975"),
			"snap_ok": Color("#3D9862"), "snap_free": Color("#6A42BB"), "conflict": Color("#D4433D"),
			"arrow": Color("#F5F3F9"), "mark_white": Color.WHITE, "mark_yellow": Color("#F0C230"),
			"tls_g": Color("#2E7D32"), "tls_g_soft": Color("#7CC08A"), "tls_y": Color("#E0A320"),
			"tls_r": Color("#C0392B"), "tls_off": Color("#9E9AA8"),
			"facility_det": Color("#2A9D8F"), "facility_stop": Color("#E9A23B"),
			"facility_park": Color("#5B7BD5"),
			"shadow": Color(78.0 / 255.0, 58.0 / 255.0, 110.0 / 255.0, 0.16),
			"ink_shadow": Color(92.0 / 255.0, 72.0 / 255.0, 124.0 / 255.0, 1.0),
			"clay_fill": Color("#FCFBFE"), "clay_border": Color("#E1DBEA"),
			"clay_hover_border": Color("#AE8DE6"), "clay_pressed_fill": Color("#F2EFF8"),
			"clay_sunken_fill": Color("#F2EFF8"), "clay_disabled_fill": Color("#E1DBEA"),
			"clay_primary": Color("#6A42BB"), "clay_primary_hover": Color("#563499"),
			"clay_primary_pressed": Color("#3C246F"), "clay_primary_border": Color("#563499"),
			"clay_danger_border": Color("#D4433D"), "clay_focus_border": Color("#8055D0"),
		},
	},

	# ============================================================
	# 石墨夜（夜间 · 橙主色）
	# ============================================================
	"graphite": {
		"name": "石墨夜", "dark": true, "hint": "夜间 · 橙",
		"colors": {
			"surface_0": Color("#1C1E22"), "surface_1": Color("#282B31"),
			"surface_2": Color("#31353C"), "surface_3": Color("#3E434B"),
			"ink_1": Color("#E9E7E4"), "ink_2": Color("#ABA9A5"), "ink_3": Color("#7E7C79"),
			"brand_50": Color("#3A2B1F"), "brand_100": Color("#4C3626"), "brand_300": Color("#B97640"),
			"brand_500": Color("#F0913F"), "brand_600": Color("#E0762A"), "brand_700": Color("#F5A65F"),
			"brand_800": Color("#F8CFA6"), "on_brand": Color.WHITE,
			"red_500": Color("#E8675B"), "red_50": Color("#3A2422"),
			"amber_500": Color("#E8A93C"), "amber_50": Color("#3A3020"),
			"green_500": Color("#5FBF7F"), "green_50": Color("#223528"),
			"blue_500": Color("#6BA8F0"),
			"tooltip_bg": Color("#E9E7E4"), "tooltip_fg": Color(0.11, 0.12, 0.13, 1.0),
			"grid_fine": Color("#42464E"), "grid_major": Color("#4F545E"),
			"grid_bold": Color("#5F6570"), "grid_axis": Color("#8A909C"),
			"road_driving": Color("#50555F"), "road_bus": Color("#5D5789"),
			"road_biking": Color("#4E7C58"), "road_sidewalk": Color("#3E434D"),
			"road_left_turn": Color("#705B49"), "road_edge": Color("#666C78"),
			"road_junction": Color("#5A606B"), "road_island": Color("#33373F"),
			"road_island_edge": Color("#E9E7E4"),
			"turn_straight": Color("#6BA8F0"), "turn_left": Color("#F0913F"),
			"turn_right": Color("#5FBF7F"), "turn_uturn": Color("#A98BE0"),
			"turn_crosswalk": Color("#8A93A6"),
			"sel_ring": Color("#F0913F"), "sel_glow": Color("#3A2B1F"),
			"node_dot": Color("#E9E7E4"), "node_edge": Color("#14161A"),
			"snap_ok": Color("#5FBF7F"), "snap_free": Color("#E0762A"), "conflict": Color("#E8675B"),
			"arrow": Color("#D9DCE4"), "mark_white": Color("#E6E8EE"), "mark_yellow": Color("#E8C04A"),
			"tls_g": Color("#4CAF50"), "tls_g_soft": Color("#7CC08A"), "tls_y": Color("#E0A320"),
			"tls_r": Color("#E8675B"), "tls_off": Color("#7B8296"),
			"facility_det": Color("#3FB8A8"), "facility_stop": Color("#E9A23B"),
			"facility_park": Color("#7C96E8"),
			"shadow": Color(0.0, 0.0, 0.0, 0.42),
			"ink_shadow": Color(0.0, 0.0, 0.0, 1.0),
			"clay_fill": Color("#282B31"), "clay_border": Color("#3E434B"),
			"clay_hover_border": Color("#B97640"), "clay_pressed_fill": Color("#1F2227"),
			"clay_sunken_fill": Color("#202328"), "clay_disabled_fill": Color("#31353C"),
			"clay_primary": Color("#E0762A"), "clay_primary_hover": Color("#F0913F"),
			"clay_primary_pressed": Color("#B85E1C"), "clay_primary_border": Color("#C25F1C"),
			"clay_danger_border": Color("#E8675B"), "clay_focus_border": Color("#F0913F"),
		},
	},

	# ============================================================
	# 午夜蓝（夜间 · 蓝主色）
	# ============================================================
	"midnight": {
		"name": "午夜蓝", "dark": true, "hint": "夜间 · 蓝",
		"colors": {
			"surface_0": Color("#161923"), "surface_1": Color("#1F2330"),
			"surface_2": Color("#272C3B"), "surface_3": Color("#343B4D"),
			"ink_1": Color("#E7EAF3"), "ink_2": Color("#A6ADC1"), "ink_3": Color("#78809A"),
			"brand_50": Color("#1E2A45"), "brand_100": Color("#253458"), "brand_300": Color("#587FC6"),
			"brand_500": Color("#5C9CF1"), "brand_600": Color("#3F7FD6"), "brand_700": Color("#8DBDF7"),
			"brand_800": Color("#C4DEFC"), "on_brand": Color.WHITE,
			"red_500": Color("#E8675B"), "red_50": Color("#3A2430"),
			"amber_500": Color("#E8A93C"), "amber_50": Color("#383022"),
			"green_500": Color("#5FBF7F"), "green_50": Color("#20342C"),
			"blue_500": Color("#8C9BF0"),
			"tooltip_bg": Color("#E7EAF3"), "tooltip_fg": Color(0.09, 0.10, 0.14, 1.0),
			"grid_fine": Color("#3D414E"), "grid_major": Color("#4A5060"),
			"grid_bold": Color("#5A6174"), "grid_axis": Color("#8089A0"),
			"road_driving": Color("#4C5264"), "road_bus": Color("#5A5488"),
			"road_biking": Color("#4C7A57"), "road_sidewalk": Color("#3B4152"),
			"road_left_turn": Color("#6E5A49"), "road_edge": Color("#636A7E"),
			"road_junction": Color("#565D71"), "road_island": Color("#30364A"),
			"road_island_edge": Color("#E7EAF3"),
			"turn_straight": Color("#6BA8F0"), "turn_left": Color("#F0913F"),
			"turn_right": Color("#5FBF7F"), "turn_uturn": Color("#A98BE0"),
			"turn_crosswalk": Color("#8791A8"),
			"sel_ring": Color("#5C9CF1"), "sel_glow": Color("#1E2A45"),
			"node_dot": Color("#E7EAF3"), "node_edge": Color("#10121A"),
			"snap_ok": Color("#5FBF7F"), "snap_free": Color("#3F7FD6"), "conflict": Color("#E8675B"),
			"arrow": Color("#D7DBE6"), "mark_white": Color("#E4E7F0"), "mark_yellow": Color("#E8C04A"),
			"tls_g": Color("#4CAF50"), "tls_g_soft": Color("#7CC08A"), "tls_y": Color("#E0A320"),
			"tls_r": Color("#E8675B"), "tls_off": Color("#7A8299"),
			"facility_det": Color("#3FB8A8"), "facility_stop": Color("#E9A23B"),
			"facility_park": Color("#7C96E8"),
			"shadow": Color(0.0, 0.0, 0.0, 0.45),
			"ink_shadow": Color(0.0, 0.0, 0.0, 1.0),
			"clay_fill": Color("#1F2330"), "clay_border": Color("#343B4D"),
			"clay_hover_border": Color("#587FC6"), "clay_pressed_fill": Color("#181B26"),
			"clay_sunken_fill": Color("#191C27"), "clay_disabled_fill": Color("#272C3B"),
			"clay_primary": Color("#3F7FD6"), "clay_primary_hover": Color("#5C9CF1"),
			"clay_primary_pressed": Color("#2C5FA8"), "clay_primary_border": Color("#356FBE"),
			"clay_danger_border": Color("#E8675B"), "clay_focus_border": Color("#5C9CF1"),
		},
	},
}


## 浅色 ↔ 夜间 的"同色系另一半"（一键切夜间用）。
## ★ 没有严格同色系的（青瓷 / 藤紫）就归到最接近的那套夜间。
const DARK_TWIN := {
	"clay": "graphite", "celadon": "graphite",
	"mist": "midnight", "lilac": "midnight",
	"graphite": "clay", "midnight": "mist",
}


static func has(id: String) -> bool:
	return DEFS.has(id)


## 另一档（浅色给夜间、夜间给浅色）；没有配对就回默认。
static func dark_twin(id: String) -> String:
	return String(DARK_TWIN.get(id, DEFAULT_ID))


static func ids() -> Array[String]:
	return ORDER.duplicate()


static func label(id: String) -> String:
	if not DEFS.has(id):
		return id
	return String((DEFS[id] as Dictionary).get("name", id))


static func hint(id: String) -> String:
	if not DEFS.has(id):
		return ""
	return String((DEFS[id] as Dictionary).get("hint", ""))


static func is_dark(id: String) -> bool:
	if not DEFS.has(id):
		return false
	return bool((DEFS[id] as Dictionary).get("dark", false))


## 取一套配色的全部颜色（深拷贝，调用方随便改）。
## ★ 缺键直接 push_error 并返回默认配色 —— 少写一个键不该让整个编辑器起不来。
static func colors(id: String) -> Dictionary:
	if not DEFS.has(id):
		push_error("[UIPalettes] 不认识的配色 %s" % id)
		return (DEFS[DEFAULT_ID]["colors"] as Dictionary).duplicate(true)
	var src: Dictionary = (DEFS[id] as Dictionary)["colors"]
	var missing: Array[String] = []
	for k in KEYS:
		if not src.has(k):
			missing.append(k)
	if not missing.is_empty():
		push_error("[UIPalettes] 配色 %s 缺键：%s" % [id, ", ".join(missing)])
		return (DEFS[DEFAULT_ID]["colors"] as Dictionary).duplicate(true)
	return src.duplicate(true)


## 下一套配色（给"一键切换"用）：按 ORDER 循环。
static func next_id(id: String) -> String:
	var i := ORDER.find(id)
	if i < 0:
		return DEFAULT_ID
	return ORDER[(i + 1) % ORDER.size()]
