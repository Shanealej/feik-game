extends AnimatableBody2D

enum Modo { CAE, MUEVE }

const TILES := preload("res://mapa/tiles/Dungeon Tile Set.png")

@export var modo: Modo = Modo.CAE
@export var destino := Vector2.ZERO
@export var tiempo := 2.0

var _inicio := Vector2.ZERO
var _estado := 0
var _t := 0.0
var _tween: Tween

@onready var dibujo: Sprite2D = $Dibujo
@onready var forma: CollisionShape2D = $Forma

func _ready() -> void:
	_inicio = position
	var at := AtlasTexture.new()
	at.atlas = TILES
	at.region = Rect2(16, 9 * 16, 48, 16)
	dibujo.texture = at
	if modo == Modo.CAE:
		dibujo.modulate = Color(1.15, 0.95, 0.8)
	_arrancar()

func _arrancar() -> void:
	if modo != Modo.MUEVE:
		return
	if _tween:
		_tween.kill()
	_tween = create_tween().set_loops().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(self, "position", _inicio + destino, tiempo) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "position", _inicio, tiempo) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _physics_process(delta: float) -> void:
	if modo != Modo.CAE:
		return
	match _estado:
		0:
			if _feik_encima():
				_estado = 1
				_t = 0.5
				var m := get_tree().get_first_node_in_group("mundo")
				if m:
					m.sonar("cae")
		1:
			_t -= delta
			dibujo.position = Vector2(randf_range(-1, 1), 8)
			if _t <= 0.0:
				_estado = 2
				_t = 1.0
				dibujo.position = Vector2(0, 8)
		2:
			_t -= delta
			position.y += 400.0 * delta
			if _t <= 0.0:
				_estado = 3
				_t = 2.0
				visible = false
				forma.set_deferred("disabled", true)
		3:
			_t -= delta
			if _t <= 0.0:
				reiniciar()

func _feik_encima() -> bool:
	var f := get_tree().get_first_node_in_group("jugador")
	return f != null and f.is_on_floor() and absf(f.global_position.x - global_position.x) <= 26.0 \
		and absf(f.global_position.y - global_position.y) <= 3.0

func reiniciar() -> void:
	_estado = 0
	position = _inicio
	visible = true
	forma.set_deferred("disabled", false)
	dibujo.position = Vector2(0, 8)
	_arrancar()
