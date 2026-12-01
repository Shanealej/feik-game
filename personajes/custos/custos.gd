extends Area2D

enum F { DORMIDO, AVISO, GOLPE, DESCANSO, MUERTO }

const TEX := preload("res://personajes/custos/custos.png")
const CUADRO := Vector2(202, 191)
const SUELO_Y := 15 * 16
const VELOCIDAD := 45.0
const ALTURA := 54.0
const GUARDAR_FASE_2 := true
const LADO := 44.0

var vida := 12
var fase := F.DORMIDO
var ataque := 0
var _t := 0.0
var _inv := 0.0
var _base := Vector2.ZERO
var _reloj := 0.0
var _atrae := 0.0
var sala := Vector2i.ZERO
var _o := Vector2.ZERO
var _inicio := Vector2.ZERO
var _toca_feik := false
var _llego_fase_2 := false

@onready var dibujo: AnimatedSprite2D = $Dibujo
@onready var boca: Marker2D = $Boca

func _ready() -> void:
	_base = position
	_inicio = position
	sala = Vector2i(floori(_base.x / 480.0), floori(_base.y / 272.0))
	_o = Vector2(sala) * Vector2(480, 272)
	add_to_group("cosa")
	dibujo.sprite_frames = _frames()
	dibujo.play("reposo")
	body_entered.connect(_toca)
	body_exited.connect(func(c): if c.is_in_group("jugador"): _toca_feik = false)
	var mundo := get_tree().get_first_node_in_group("mundo")
	mundo.entro_sala.connect(_entro_sala)

func _frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for a in [["reposo", 0, 6, 7.0, true], ["ataque", 1, 18, 24.0, false]]:
		sf.add_animation(a[0])
		sf.set_animation_speed(a[0], a[3])
		sf.set_animation_loop(a[0], a[4])
		for i in a[2]:
			var at := AtlasTexture.new()
			at.atlas = TEX
			at.region = Rect2(Vector2(i, a[1]) * CUADRO, CUADRO)
			sf.add_frame(a[0], at)
	return sf

func _entro_sala(s: Vector2i) -> void:
	if s == sala and fase == F.DORMIDO and not Juego.jefe_vencido:
		despertar()

func despertar() -> void:
	var mundo := get_tree().get_first_node_in_group("mundo")
	mundo.cerrar_puerta_jefe()
	var ui := get_tree().get_first_node_in_group("interfaz")
	if ui:
		ui.mostrar_zona("Custos")
	mundo.poner_musica("custos")
	fase = F.DESCANSO
	_t = 1.5

func _mult() -> float:
	return 0.7 if vida <= 6 else 1.0

func _feik() -> Node:
	return get_tree().get_first_node_in_group("jugador")

func _physics_process(delta: float) -> void:
	if fase == F.DORMIDO or fase == F.MUERTO:
		return
	_reloj += delta
	if _toca_feik:
		var fk := _feik()
		if fk and not fk.intangible and fk.estado != fk.E.MUERTA:
			get_tree().get_first_node_in_group("mundo").matar_feik()
	_perseguir(delta)
	position = _base + Vector2(sin(_reloj * 1.3) * 6.0, sin(_reloj * 2.1) * 6.0)
	_inv -= delta
	if _atrae > 0.0:
		_atrae -= delta
		var f := _feik()
		if f.estado != f.E.MUERTA:
			f.empujar((global_position - f.global_position).normalized() * 90.0)
	_t -= delta
	if _t > 0.0:
		return
	match fase:
		F.AVISO:
			_golpe()
			fase = F.GOLPE
			_t = 1.5 if ataque == 2 else 0.3
		F.GOLPE:
			fase = F.DESCANSO
			_t = 1.2 * _mult()
			dibujo.play("reposo")
			dibujo.modulate = Color.WHITE
		F.DESCANSO:
			ataque = (ataque + 1) % 3
			fase = F.AVISO
			_t = 0.6 * _mult()
			dibujo.play("ataque")
			dibujo.modulate = Color(1.4, 1.4, 1.8)

func _perseguir(delta: float) -> void:
	var f := _feik()
	if f == null or f.estado == f.E.MUERTA:
		return
	var lado: float = 1.0 if _base.x >= f.global_position.x else -1.0
	var meta: Vector2 = Vector2(f.global_position.x + lado * LADO, f.global_position.y - ALTURA)
	meta.x = clampf(meta.x, _o.x + 50.0, _o.x + 430.0)
	meta.y = clampf(meta.y, _o.y + 60.0, _o.y + SUELO_Y - 40.0)
	var v := VELOCIDAD / _mult()
	if fase == F.AVISO or fase == F.GOLPE:
		v *= 0.4
	_base = _base.move_toward(meta, v * delta)
	var a_la_derecha: bool = f.global_position.x > global_position.x
	dibujo.flip_h = a_la_derecha
	boca.position.x = 22.0 if a_la_derecha else -22.0

func _golpe() -> void:
	var mundo := get_tree().get_first_node_in_group("mundo")
	var rapido := 1.0 / _mult()
	match ataque:
		0:
			var objetivo: Vector2 = _feik().global_position + Vector2(0, -12)
			var dir: Vector2 = (objetivo - boca.global_position).normalized()
			mundo.sonar("fuego")
			for a in [-0.35, 0.0, 0.35]:
				_fuego(boca.global_position, dir.rotated(a) * 140.0 * rapido, 5.0)
		1:
			_fuego(Vector2(_o.x + 480 - 24, _o.y + SUELO_Y - 8), Vector2(-220.0 * rapido, 0), 7.0)
			mundo.temblar(3.0, 0.2)
		2:
			_atrae = 1.5
			mundo.temblar(1.0, 1.5)

func _fuego(pos: Vector2, v: Vector2, r: float) -> void:
	var k: Node = load("res://mapa/cosa.tscn").instantiate()
	k.tipo = 3
	k.es_proyectil = true
	k.velocidad = v
	k.radio_fuego = r
	k.position = pos
	get_parent().add_child(k)

func _toca(cuerpo: Node) -> void:
	if cuerpo.is_in_group("jugador") and fase != F.MUERTO and fase != F.DORMIDO:
		_toca_feik = true

func reiniciar() -> void:
	if fase == F.DORMIDO or fase == F.MUERTO:
		return
	vida = 6 if GUARDAR_FASE_2 and _llego_fase_2 else 12
	_toca_feik = false
	ataque = 0
	_atrae = 0.0
	_inv = 0.0
	fase = F.DESCANSO
	_t = 1.5
	_base = _inicio
	position = _inicio
	dibujo.play("reposo")
	dibujo.modulate = Color.WHITE

func recibir_golpe() -> void:
	if _inv > 0.0 or fase == F.DORMIDO or fase == F.MUERTO:
		return
	vida -= 1
	_inv = 0.25
	var mundo := get_tree().get_first_node_in_group("mundo")
	mundo.sonar("golpe")
	dibujo.modulate = Color(3, 3, 3)
	get_tree().create_timer(0.1).timeout.connect(func(): dibujo.modulate = Color.WHITE)
	if vida == 6 and not _llego_fase_2:
		_llego_fase_2 = true
	if vida <= 0:
		_morir()

func _morir() -> void:
	fase = F.MUERTO
	_atrae = 0.0
	Juego.jefe_vencido = true
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	for c in get_tree().get_nodes_in_group("cosa"):
		if c.get("es_proyectil"):
			c.queue_free()
	var mundo := get_tree().get_first_node_in_group("mundo")
	mundo.temblar(4.0, 0.6)
	mundo.poner_musica("")
	mundo.sonar("morir")
	var ui := get_tree().get_first_node_in_group("interfaz")
	if ui:
		ui.mostrar_texto("La puerta se abre.", 3.0)
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "position:y", _o.y + SUELO_Y - 30.0, 1.2)
	tw.tween_property(dibujo, "modulate:a", 0.0, 1.2)
	await tw.finished
	var meta: Node = load("res://mapa/cosa.tscn").instantiate()
	meta.tipo = 4
	meta.position = Vector2(_o.x + 240, _o.y + SUELO_Y)
	get_parent().add_child(meta)
