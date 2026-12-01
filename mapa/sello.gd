extends StaticBody2D

const PUERTA := preload("res://mapa/efectos/puerta_sello.png")
const TILES := preload("res://mapa/tiles/Dungeon Tile Set.png")
const GEMA := preload("res://mapa/efectos/gema_oro.png")

var zona := 0
var tam := Vector2(16, 48)
var abierto := false
var _t := 0.0
var _forma: CollisionShape2D
var _aviso: Label

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_forma = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = tam
	_forma.shape = r
	_forma.position = tam / 2.0
	add_child(_forma)
	z_index = 3
	_aviso = Label.new()
	if ResourceLoader.exists("res://interfaces/tema_feik.tres"):
		_aviso.theme = load("res://interfaces/tema_feik.tres")
	_aviso.theme_type_variation = &"AvisoSello"
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.size = Vector2(110, 14)
	_aviso.position = Vector2(tam.x / 2.0 - 55, -18) if tam.x > tam.y else Vector2(-110, -16)
	add_child(_aviso)
	Juego.cristales_cambiaron.connect(_cambio)
	if Juego.sello_abierto(zona):
		_abrir(false)
	else:
		_actualizar()

func _cambio(z: int) -> void:
	if z != zona or abierto:
		return
	if Juego.sello_abierto(zona):
		_abrir(true)
	else:
		_actualizar()

func _actualizar() -> void:
	var faltan := Juego.faltan(zona)
	_aviso.text = "Faltan %d %s" % [faltan, "cristal" if faltan == 1 else "cristales"]

func _abrir(con_efectos: bool) -> void:
	abierto = true
	_forma.set_deferred("disabled", true)
	_aviso.visible = false
	if not con_efectos:
		visible = false
		return
	var m := get_tree().get_first_node_in_group("mundo")
	if m:
		m.sonar("registro")
		m.temblar(2.5, 0.35)
		m.destello(global_position + tam / 2.0, Color("#FFD27A"))
		var ui := get_tree().get_first_node_in_group("interfaz")
		if ui:
			ui.mostrar_texto("La luz del alba rompe el Sello. El paso está abierto.", 2.5)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.8)
	tw.tween_callback(func(): visible = false)

func _process(delta: float) -> void:
	_t += delta
	if visible:
		queue_redraw()

func _draw() -> void:
	var req := Juego.requeridos(zona)
	var hay := mini(Juego.cristales_zona(zona), req)
	var vertical := tam.y >= tam.x
	if vertical:
		var alto := tam.y - 30.0
		draw_texture_rect_region(TILES, Rect2(0, 0, 16, alto), Rect2(32, 32, 16, alto))
		draw_texture(PUERTA, Vector2(0, alto))
	else:
		draw_texture_rect_region(TILES, Rect2(0, 0, tam.x, 16), Rect2(16, 16, 48, 16))
		draw_set_transform(Vector2(tam.x / 2.0 + 15, 0), PI / 2.0)
		draw_texture(PUERTA, Vector2.ZERO)
		draw_set_transform(Vector2.ZERO)
	for i in req:
		var p := Vector2(tam.x / 2.0, 6 + i * 10) if vertical else Vector2((i + 1) * tam.x / (req + 1), tam.y / 2.0)
		var cuadro := int(_t * 10.0) % 7 if i < hay else 0
		draw_texture_rect_region(GEMA, Rect2(p - Vector2(5, 5), Vector2(10, 10)), Rect2(cuadro * 12, 0, 12, 12),
			_oro() if i < hay else Color(0.3, 0.3, 0.4))

func _oro() -> Color:
	var t: Color = get_tree().get_first_node_in_group("mundo").tinte.color
	return Color(0.95 / maxf(t.r, 0.3), 0.85 / maxf(t.g, 0.3), 0.55 / maxf(t.b, 0.3))
