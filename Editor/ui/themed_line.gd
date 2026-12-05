class_name ThemedLine
extends ColorRect

## 跟配色走的色块 / 发丝线。
##
## 为什么不用裸 `ColorRect`：它的 `color` 在创建时写死一次，换配色后不会跟着变 ——
## 表现就是"面板换肤了，分隔线还是旧色"。这里在 `_ready` 取一次令牌，并订阅 `ThemeBus.changed`。
##
## 用法：`add_child(ThemedLine.make("surface_3", Vector2(1, 22)))`

## 令牌名（`UIPalettes.KEYS` 里的键，如 "surface_3" / "brand_500"）
@export var token: String = "surface_3"
## 透明度（1 = 不透明）
@export var alpha: float = 1.0


static func make(token_name: String, min_size: Vector2 = Vector2(0, 1),
		alpha_value: float = 1.0) -> ThemedLine:
	var l := ThemedLine.new()
	l.token = token_name
	l.alpha = alpha_value
	l.custom_minimum_size = min_size
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply()
	ThemeBus.changed.connect(_apply)


func _apply(_palette_id: String = "") -> void:
	var c: Color = UITokens.c(token)
	c.a *= alpha
	color = c
