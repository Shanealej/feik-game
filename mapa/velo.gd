extends StaticBody2D

const CADENA := preload("res://mapa/efectos/cadena.png")

var tam := Vector2(16, 16)
var _t := 0.0

func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	var forma := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = tam
	forma.shape = r
	forma.position = tam / 2.0
	add_child(forma)
	z_index = 2

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var f := get_tree().get_first_node_in_group("jugador")
	var cerca: bool = f != null and f.intangible and f.global_position.distance_to(global_position + tam / 2.0) < 60.0
	var tinte := Color(0.75, 1.1, 1.5, 0.35 if cerca else 1.0)
	draw_rect(Rect2(Vector2.ZERO, tam), Color(0.3, 0.7, 1.0, 0.08 + sin(_t * 3.0) * 0.04))
	for i in 3:
		var x := 1.0 + i * 5.0 + sin(_t * 2.0 + i) * 0.5
		draw_texture_rect_region(CADENA, Rect2(x, 0, 5, 5), Rect2(0, 0, 5, 5), tinte)
		var y := 5.0
		while y < tam.y:
			var alto := minf(15.0, tam.y - y)
			draw_texture_rect_region(CADENA, Rect2(x, y, 5, alto), Rect2(0, 5, 5, alto), tinte)
			y += 15.0
