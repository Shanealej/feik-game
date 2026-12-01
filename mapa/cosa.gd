extends Area2D

enum Tipo { BRASA, CARTEL, REGISTRO, FUEGO, META, NPC, CRISTAL, TORRETA }

const TILES := preload("res://mapa/tiles/Dungeon Tile Set.png")
const DIALOGOS := preload("res://personajes/npc/dialogos.gd")
const BOLA := preload("res://mapa/efectos/bola_fuego_fria.png")
const GARGOLA := preload("res://mapa/efectos/gargola_torreta.png")
const FRIO := Color(1, 1, 1)
const FUEGO_FRIO := preload("res://mapa/efectos/fuego_frio.png")
const GEMA_ORO := preload("res://mapa/efectos/gema_oro.png")
const GEMA_BRASA := preload("res://mapa/efectos/gema_brasa.png")
const SALA := Vector2(480, 272)

@export var tipo: Tipo = Tipo.BRASA
@export_multiline var texto := ""
@export var velocidad := Vector2.ZERO
@export var da_nodo := false
@export var color_fuego := Color("#7FDBFF")
@export var radio_fuego := 5.0
@export var npc_id := ""
@export var nombre := ""
@export var cristal_id := ""
@export var zona := 0
@export var dir_disparo := -1
@export var intervalo := 1.2
@export var desfase := 0.0

var es_proyectil := false
var _activo := true
var _t := 0.0
var _origen := Vector2.ZERO
var _sala_origen := Vector2i.ZERO
var _cerca := false
var _hablando := false
var _toca_feik := false
var _recogido := false
var _conv: PackedStringArray = []
var _linea := 0
var _anims := {}
var _aviso: Label
var _cara: AtlasTexture
var _reloj := 0.0

@onready var dibujo: Sprite2D = $Dibujo
@onready var forma: CollisionShape2D = $Forma

func _ready() -> void:
	_origen = position
	_sala_origen = Vector2i(floori(position.x / SALA.x), floori(position.y / SALA.y))
	body_entered.connect(_entra)
	body_exited.connect(_sale)
	match tipo:
		Tipo.BRASA:
			forma.shape = _circulo(7.0)
		Tipo.CRISTAL:
			# si ya se recogio en esta partida no se vuelve a crear
			if Juego.tiene_cristal(cristal_id):
				queue_free()
				return
			forma.shape = _circulo(8.0)
		Tipo.CARTEL:
			forma.shape = _rect(Vector2(20, 28))
			forma.position = Vector2(0, -14)
			_region(Rect2(8 * 16, 10 * 16, 16, 16), Vector2(0, -8))
		Tipo.REGISTRO:
			forma.shape = _rect(Vector2(24, 32))
			forma.position = Vector2(0, -16)
			_region(Rect2(13 * 16, 9 * 16, 16, 16), Vector2(0, -8))
		Tipo.FUEGO:
			forma.shape = _circulo(radio_fuego)
		Tipo.META:
			forma.shape = _rect(Vector2(16, 48))
			forma.position = Vector2(0, -24)
			_region(Rect2(13 * 16, 10 * 16, 16, 32), Vector2(0, -16))
			modulate = Color(1.4, 1.2, 1.0)
		Tipo.NPC:
			forma.shape = _rect(Vector2(48, 32))
			forma.position = Vector2(0, -16)
			_cargar_npc()
		Tipo.TORRETA:
			forma.disabled = true
			_reloj = desfase
			var m := get_tree().get_first_node_in_group("mundo")
			if m:
				m.entro_sala.connect(_entro_sala)

func _circulo(r: float) -> CircleShape2D:
	var s := CircleShape2D.new()
	s.radius = r
	return s

func _rect(t: Vector2) -> RectangleShape2D:
	var s := RectangleShape2D.new()
	s.size = t
	return s

func _region(r: Rect2, pos: Vector2) -> void:
	var at := AtlasTexture.new()
	at.atlas = TILES
	at.region = r
	dibujo.texture = at
	dibujo.position = pos

# el tinte de cada zona vuelve verdes las gemas; esto lo compensa para que se vean doradas
func _oro() -> Color:
	var m := get_tree().get_first_node_in_group("mundo")
	if m == null:
		return Color.WHITE
	var t: Color = m.tinte.color
	return Color(0.95 / maxf(t.r, 0.3), 0.85 / maxf(t.g, 0.3), 0.55 / maxf(t.b, 0.3))

func _feik() -> Node:
	return get_tree().get_first_node_in_group("jugador")

func _interfaz() -> Node:
	return get_tree().get_first_node_in_group("interfaz")

func _cargar_npc() -> void:
	var tex: Texture2D = load("res://personajes/npc/%s.png" % npc_id)
	var datos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://personajes/npc/%s.json" % npc_id))
	var w: int = datos["cuadro"][0]
	var h: int = datos["cuadro"][1]
	var esc: float = datos.get("escala", 1.0)
	for a in datos["animaciones"]:
		_anims[a["nombre"]] = [int(a["fila"]), int(a["cuadros"]), float(a["fps"])]
	dibujo.texture = tex
	_cara = AtlasTexture.new()
	_cara.atlas = tex
	_cara.region = Rect2(0, 0, w, h)
	dibujo.hframes = tex.get_width() / w
	dibujo.vframes = tex.get_height() / h
	dibujo.scale = Vector2(esc, esc)
	dibujo.position = Vector2(0, -h * esc / 2.0)
	_aviso = Label.new()
	_aviso.text = "arriba: hablar"
	if ResourceLoader.exists("res://interfaces/tema_feik.tres"):
		_aviso.theme = load("res://interfaces/tema_feik.tres")
	_aviso.theme_type_variation = &"AvisoHablar"
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.size = Vector2(80, 12)
	_aviso.position = Vector2(-40, -h * esc - 16)
	_aviso.visible = false
	add_child(_aviso)

func _animar_npc() -> void:
	var a: Array = _anims.get("hablar" if _hablando and _anims.has("hablar") else "reposo", [0, 1, 1.0])
	dibujo.frame = a[0] * dibujo.hframes + int(_t * a[2]) % a[1]
	var f := _feik()
	if f == null or not _cerca:
		return
	dibujo.flip_h = f.global_position.x < global_position.x
	if not (Input.is_action_just_pressed("arriba") and f.is_on_floor()):
		return
	var ui := _interfaz()
	if ui == null:
		return
	if not _hablando:
		_conv = DIALOGOS.conversacion(npc_id)
		if _conv.is_empty():
			return
		_hablando = true
		_linea = 0
		_aviso.visible = false
	elif ui.escribiendo():
		ui.completar_texto()
		return
	else:
		_linea += 1
	if _linea >= _conv.size():
		_hablando = false
		_aviso.visible = true
		ui.borrar_texto()
		return
	ui.mostrar_texto(_conv[_linea], 0.0, nombre, true, _cara)

func _process(delta: float) -> void:
	_t += delta
	match tipo:
		Tipo.NPC:
			_animar_npc()
		Tipo.BRASA, Tipo.FUEGO, Tipo.CRISTAL, Tipo.TORRETA:
			queue_redraw()
	if tipo == Tipo.TORRETA:
		_torreta(delta)
	if velocidad != Vector2.ZERO:
		position += velocidad * delta
		if es_proyectil:
			var m := get_tree().get_first_node_in_group("mundo")
			var s := Vector2i(floori(position.x / SALA.x), floori(position.y / SALA.y))
			if s != _sala_origen or position.distance_to(_origen) > 600.0 \
					or (m and m.es_solido(position)):
				queue_free()
				return
	# se revisa cada frame para que el dash pueda atravesarlo
	if tipo == Tipo.FUEGO and _toca_feik and _activo:
		var f := _feik()
		if f and not f.intangible and f.estado != f.E.MUERTA:
			get_tree().get_first_node_in_group("mundo").matar_feik()

func _entro_sala(s: Vector2i) -> void:
	if s == _sala_origen:
		_reloj = desfase

func _torreta(delta: float) -> void:
	var m := get_tree().get_first_node_in_group("mundo")
	if m == null or m.sala != _sala_origen:
		return
	_reloj -= delta
	if _reloj <= 0.0:
		_reloj = intervalo
		var k: Node = load("res://mapa/cosa.tscn").instantiate()
		k.tipo = Tipo.FUEGO
		k.es_proyectil = true
		k.velocidad = Vector2(dir_disparo * 150.0, 0)
		k.radio_fuego = 5.0
		k.position = position + Vector2(dir_disparo * 10, 0)
		get_parent().add_child(k)
		m.sonar("fuego")

func _draw() -> void:
	if not _activo:
		return
	match tipo:
		Tipo.BRASA:
			var f := _feik()
			var llena: bool = f != null and f.dashes >= 1
			var cuadro := int(_t * 10.0) % 7
			draw_texture_rect_region(GEMA_BRASA, Rect2(-6, -6, 12, 12), Rect2(cuadro * 12, 0, 12, 12),
				Color(0.5, 0.5, 0.55, 0.8) if llena else Color.WHITE)
		Tipo.CRISTAL:
			var cuadro := int(_t * 10.0) % 7
			var y := sin(_t * 2.5) * 2.0
			draw_texture_rect_region(GEMA_ORO, Rect2(-6, -6 + y, 12, 12), Rect2(cuadro * 12, 0, 12, 12), _oro())
		Tipo.FUEGO:
			if es_proyectil:
				var cuadro := int(_t * 12.0) % 3
				var lado := -1.0 if velocidad.x < 0.0 else 1.0
				draw_set_transform(Vector2.ZERO, 0.0, Vector2(lado, 1.0))
				draw_texture_rect_region(BOLA, Rect2(-9, -7, 17, 13), Rect2(cuadro * 17, 0, 17, 13), FRIO)
				draw_set_transform(Vector2.ZERO)
			else:
				var cuadro := (int(_t * 8.0) + int(position.y)) % 4
				draw_texture_rect_region(FUEGO_FRIO, Rect2(-10, -17, 20, 25), Rect2(cuadro * 20, 0, 20, 25))
		Tipo.TORRETA:
			var aviso := clampf(1.0 - _reloj / 0.35, 0.0, 1.0) if _reloj < 0.35 else 0.0
			draw_texture(GARGOLA, Vector2(-17, -25), Color(1, 1, 1).lerp(Color(1.3, 1.8, 2.4), aviso))

func _entra(cuerpo: Node) -> void:
	if not _activo or _recogido or not cuerpo.is_in_group("jugador"):
		return
	var interfaz := _interfaz()
	var mundo := get_tree().get_first_node_in_group("mundo")
	match tipo:
		Tipo.BRASA:
			if cuerpo.dashes >= 1:
				return
			cuerpo.recargar_dash()
			_activo = false
			queue_redraw()
			mundo.sonar("cristal")
		Tipo.CRISTAL:
			_recoger(cuerpo, mundo)
		Tipo.CARTEL:
			if interfaz:
				interfaz.mostrar_texto(texto, 0.0)
		Tipo.REGISTRO:
			Juego.guardar()
			if da_nodo and not Juego.tiene_nodo:
				Juego.tiene_nodo = true
				mundo.temblar(3.0, 0.35)
				mundo.sonar("impulso")
				if interfaz:
					interfaz.mostrar_texto("Bajo el monumento queda una brasa encendida.\nV o I: dejar un Nodo. Otra vez: volar hasta él.", 6.0)
			else:
				if interfaz:
					interfaz.mostrar_texto("Partida guardada.", 2.0)
			mundo.sonar("registro")
		Tipo.FUEGO:
			_toca_feik = true
		Tipo.META:
			_activo = false
			if interfaz:
				interfaz.mostrar_final()
		Tipo.NPC:
			_cerca = true
			_aviso.visible = true

func _recoger(cuerpo: Node, mundo: Node) -> void:
	_recogido = true
	set_deferred("monitoring", false)
	forma.set_deferred("disabled", true)
	Juego.recoger_cristal(cristal_id, zona)
	cuerpo.recargar_dash()
	mundo.sonar("cristal")
	mundo.destello(global_position, Color("#FFD27A"))
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "position:y", position.y - 18.0, 0.35).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2(1.8, 1.8), 0.35)
	tw.tween_property(self, "modulate:a", 0.0, 0.35)
	tw.chain().tween_callback(queue_free)

func _sale(cuerpo: Node) -> void:
	if not cuerpo.is_in_group("jugador"):
		return
	_toca_feik = false
	var interfaz := _interfaz()
	if interfaz and (tipo == Tipo.CARTEL or (tipo == Tipo.NPC and _hablando)):
		interfaz.borrar_texto()
	if tipo == Tipo.NPC:
		_cerca = false
		_hablando = false
		_aviso.visible = false

func reiniciar() -> void:
	if es_proyectil:
		queue_free()
		return
	_toca_feik = false
	if tipo == Tipo.BRASA:
		_activo = true
		queue_redraw()
	if tipo == Tipo.TORRETA:
		_reloj = desfase
