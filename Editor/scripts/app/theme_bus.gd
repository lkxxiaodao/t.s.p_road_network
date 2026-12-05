extends Node

## 主题总线（autoload `ThemeBus`）—— **换配色的唯一入口**。
##
## ## 为什么单独一个 autoload
## - 面板 / 画布层 / 浮窗都要"配色变了"的通知，但 `UITokens` 是纯静态类（不能发信号），
##   `EditorApp` 又不该被 UI 组件反向依赖（编译依赖环）；
## - 启动顺序上它必须比 `Main.tscn` 早（autoload 天然满足），这样面板 `_ready()` 时
##   读到的已经是"上次选的配色"，不会先白一下再黑。
##
## ## 换一次配色到底做了什么（顺序别乱）
## 1. `UITokens.apply(id)` —— 颜色令牌换成新值，`revision + 1`；
## 2. `ClayTex.ensure(id)` + `UIThemeBuilder.build()` —— 按新配色重建整套 Theme（含粘土贴图）；
## 3. 挂到 root，并同步所有"显式挂过主题"的子窗口；
## 4. 发 `changed` —— 画布各层靠 `UITokens.revision` 重绘，缓存了颜色的控件靠这个信号刷新；
## 5. 写 `user://ui_theme.json`。
##
## ⚠ 本文件不引用 EditorApp（EditorApp 反过来会引用它）。

signal changed(palette_id: String)

const PATH := "user://ui_theme.json"

var palette_id: String = UIPalettes.DEFAULT_ID

## 显式挂过主题的子窗口（内置对话框、导出框…）。它们不继承 root 的主题，得单独同步。
var _windows: Array = []


func _ready() -> void:
	palette_id = _load_saved()
	apply(palette_id, false)      # ★ 启动时静默应用：这时还没有任何监听者
	# ★ 之后新挂到 CanvasLayer 下的控件（浮窗、Toast、临时面板…）也要跟上主题
	get_tree().node_added.connect(_on_node_added)


## 应用一套配色。`notify=false` 只改状态不发信号（启动 / 自测用）。
func apply(id: String, notify: bool = true) -> void:
	var use := id if UIPalettes.has(id) else UIPalettes.DEFAULT_ID
	UITokens.apply(use)
	palette_id = use
	var theme: Theme = UIThemeBuilder.build()
	var root := get_tree().root
	if root != null:
		root.theme = theme
	_apply_theme_roots(theme)
	_sync_windows(theme)
	if notify:
		_save()
		changed.emit(use)
		_soft_fade()
		print("配色切换为：%s（%s）" % [UIPalettes.label(use), UIPalettes.hint(use)])


## 换配色的过渡：新底色铺一层 45% 不透明度，0.28 s 淡出。
## ★ 只在**换的那一下**起一个补间（不挂 _process），走 `Motion` 的统一曲线；
##   画布本身已经是新配色了，这层只是让"整屏突变"变成"轻轻落定"。
func _soft_fade() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var rect := ColorRect.new()
	rect.color = UITokens.SURFACE_0
	rect.modulate.a = 0.45
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(rect)
	var tw: Tween = Motion.fade_out(rect, 0.28)
	tw.finished.connect(func() -> void: layer.queue_free())


## ★★ 为什么不能只设 `root.theme`（2026-12-05 踩的坑）：
##   Godot 的主题传播是"沿 **CanvasItem / Window** 链往下走"的，而 `CanvasLayer` 是个普通 Node ——
##   传播到它就断了。于是 `CanvasLayer` 下面那一整片外壳（顶栏 / 工具条 / 坞 / 状态栏…）全都
##   继续用启动时的工程主题，表现就是"画布黑了、面板还是白的"。
##   办法：把**每个"父节点既不是 Control 也不是 Window"的控件**都显式挂上主题（它们就是主题链的根）。
func _apply_theme_roots(theme: Theme) -> void:
	var root := get_tree().root
	if root == null:
		return
	_walk_theme_roots(root, theme)


func _walk_theme_roots(n: Node, theme: Theme) -> void:
	for c in n.get_children():
		if (c is Control or c is Window) and not _has_theme_parent(c):
			(c as Control).theme = theme
		_walk_theme_roots(c, theme)


func _has_theme_parent(n: Node) -> bool:
	var p := n.get_parent()
	return p is Control or p is Window


func _on_node_added(n: Node) -> void:
	if not (n is Control):
		return
	if _has_theme_parent(n):
		return                      # 有主题父节点 → 自己会继承，不用管
	if not is_inside_tree():
		return
	(n as Control).theme = UIThemeBuilder.current()


## 当前是不是夜间配色
func is_dark() -> bool:
	return UIPalettes.is_dark(palette_id)


## 循环切到下一套（顶栏那颗按钮 / 快捷键用）
func cycle() -> void:
	apply(UIPalettes.next_id(palette_id))


## 浅色 ↔ 夜间 一键互切（保留"色系"：粘土橙↔石墨夜、雾蓝↔午夜蓝…）
func toggle_dark() -> void:
	apply(UIPalettes.dark_twin(palette_id))


## 给子窗口显式挂主题，并在配色变化时自动跟上。
## ★ 挂了之后窗口就**不继承** root 的主题了，所以必须由这里持续同步。
func attach_window(w: Window) -> void:
	if w == null:
		return
	w.theme = UIThemeBuilder.current()
	if not _windows.has(w):
		_windows.append(w)
		w.tree_exited.connect(func() -> void: _windows.erase(w))


func _sync_windows(theme: Theme) -> void:
	var alive: Array = []
	for w in _windows:
		if is_instance_valid(w):
			(w as Window).theme = theme
			alive.append(w)
	_windows = alive


# ============================================================
# 持久化
# ============================================================

func _load_saved() -> String:
	if not FileAccess.file_exists(PATH):
		return UIPalettes.DEFAULT_ID
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return UIPalettes.DEFAULT_ID
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return UIPalettes.DEFAULT_ID
	var id := String((parsed as Dictionary).get("palette", UIPalettes.DEFAULT_ID))
	return id if UIPalettes.has(id) else UIPalettes.DEFAULT_ID


func _save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		push_warning("[ThemeBus] 写不了 %s" % PATH)
		return
	f.store_string(JSON.stringify({"palette": palette_id}, "\t"))
	f.close()
