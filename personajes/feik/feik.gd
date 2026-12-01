extends CharacterBody2D

enum E { NORMAL, PARED, DASH, IMPULSO, MUERTA }

const MAX_RUN := 205.0
const RUN_ACCEL := 2800.0
const RUN_REDUCE := 900.0
const AIR_MULT := 0.65
const GRAVITY := 1800.0
const HALF_GRAV := 80.0
const MAX_FALL := 320.0
const FAST_FALL := 480.0
const JUMP := -210.0
const JUMP_H := 80.0
const VAR_JUMP := 0.2
const COYOTE := 0.1
const BUFFER := 0.1
const CLIMB_UP := -90.0
const CLIMB_DOWN := 160.0
const CLIMB_SLIP := 60.0
const STAMINA := 110.0
const COSTE_SUBIR := 45.45
const COSTE_QUIETA := 10.0
const COSTE_SALTO := 27.5
const WALLJUMP_H := 260.0
const WALLJUMP_LOCK := 0.16
const WALL_CHECK := 6.0
const DASH_SPEED := 480.0
const DASH_TIME := 0.15
const END_DASH := 320.0
const DASH_COOLDOWN := 0.12
const INTANGIBLE := 0.32
const CAPA_MUNDO := 1
# los velos estan en la capa 5 (valor 16); en el dash se quita de la mascara y se atraviesan
const CAPA_VELO := 16
const IMPULSO_SPEED := 600.0
const ATAQUE_ACTIVO := 0.15
const ATAQUE_ESPERA := 0.18
const ESPADA_X := 19.0

var estado := E.NORMAL
var mira := 1
var dashes := 1
var energia := STAMINA
var en_suelo := false
var nodo_pos: Variant = null

var _coyote := 0.0
var _buffer := 0.0
var _var_jump := 0.0
var _lock := 0.0
var _lock_dir := 0
var _dash_t := 0.0
var _dash_cd := 0.0
var _dash_dir := Vector2.ZERO
var _impulso_t := 0.0
var _congelado := 0.0
var _ataque_t := 0.0
var _ataque_cd := 0.0
var _pared_dir := 1
var _empuje := Vector2.ZERO
var _estaba_suelo := false
var _subiendo_pared := false
var intangible := false
var _intang_t := 0.0
var _fantasma_t := 0.0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var estela: CPUParticles2D = $Estela
@onready var espada: Area2D = $Espada

func _ready() -> void:
	espada.area_entered.connect(_on_espada)

func mundo() -> Node:
	return get_tree().get_first_node_in_group("mundo")

func _physics_process(delta: float) -> void:
	if estado == E.MUERTA:
		return
	if _congelado > 0.0:
		_congelado -= delta
		return

	_temporizadores(delta)
	var x := _eje("izquierda", "derecha")
	var y := _eje("arriba", "abajo")
	if Input.is_action_just_pressed("saltar"):
		_buffer = BUFFER

	en_suelo = is_on_floor()
	if en_suelo:
		_coyote = COYOTE
		energia = STAMINA
		if _dash_cd <= 0.0 and estado != E.DASH:
			dashes = 1

	if Input.is_action_just_pressed("atacar") and _ataque_cd <= 0.0:
		_atacar()
	if Input.is_action_just_pressed("nodo") and Juego.tiene_nodo and estado != E.IMPULSO:
		_nodo()
	if Input.is_action_just_pressed("dash") and dashes > 0 and _dash_cd <= 0.0 \
			and estado != E.DASH and estado != E.IMPULSO:
		_empezar_dash(x, y)

	match estado:
		E.NORMAL:
			_normal(delta, x, y)
		E.PARED:
			_pared(delta, x, y)
		E.DASH:
			_dash(delta)
		E.IMPULSO:
			_impulso(delta)

	var antes := global_position
	velocity += _empuje
	move_and_slide()
	velocity -= _empuje
	_empuje = Vector2.ZERO

	if estado == E.IMPULSO and get_slide_collision_count() > 0 \
			and global_position.distance_to(antes) < IMPULSO_SPEED * delta * 0.3:
		_terminar_impulso(false)

	if is_on_floor() and not _estaba_suelo:
		_aplastar(Vector2(0.6, 0.4))
		var mu := mundo()
		if mu:
			mu.polvo(global_position)
	_estaba_suelo = is_on_floor()
	_animar(x)
	if _ataque_t > 0.0:
		queue_redraw()

func _temporizadores(delta: float) -> void:
	_buffer -= delta
	_coyote -= delta
	_var_jump -= delta
	_lock -= delta
	_dash_cd -= delta
	_ataque_cd -= delta
	if intangible:
		_intang_t -= delta
		_fantasma_t -= delta
		if _fantasma_t <= 0.0:
			_fantasma_t = 0.035
			_dejar_fantasma()
		# no volver a ser solida dentro de un velo o se queda atascada
		if _intang_t <= 0.0 and not _dentro_de_velo():
			_fin_intangible()
	if _ataque_t > 0.0:
		_ataque_t -= delta
		if _ataque_t <= 0.0:
			espada.set_deferred("monitoring", false)
			queue_redraw()

func _eje(neg: String, pos: String) -> int:
	var v := Input.get_axis(neg, pos)
	return 0 if absf(v) < 0.3 else int(signf(v))

func _normal(delta: float, x: int, y: int) -> void:
	if _lock > 0.0:
		x = _lock_dir
	var mult := 1.0 if en_suelo else AIR_MULT
	var objetivo := x * MAX_RUN
	if absf(velocity.x) > MAX_RUN and signf(velocity.x) == x:
		velocity.x = move_toward(velocity.x, objetivo, RUN_REDUCE * mult * delta)
	else:
		velocity.x = move_toward(velocity.x, objetivo, RUN_ACCEL * mult * delta)
	if x != 0:
		mira = x

	var tope := FAST_FALL if y > 0 else MAX_FALL
	var g := GRAVITY
	if absf(velocity.y) < HALF_GRAV and Input.is_action_pressed("saltar"):
		g *= 0.5
	velocity.y = move_toward(velocity.y, tope, g * delta)

	if _var_jump > 0.0:
		if Input.is_action_pressed("saltar"):
			velocity.y = minf(velocity.y, JUMP)
		else:
			_var_jump = 0.0

	if _buffer > 0.0:
		if _coyote > 0.0:
			_saltar(x)
		else:
			var lado := _pared_cerca()
			if lado != 0:
				_salto_pared(lado)

	if not is_on_floor() and velocity.y >= 0.0 and _lock <= 0.0 and x != 0 and _toca_pared(x):
		estado = E.PARED
		_pared_dir = x
		mira = x
		velocity = Vector2.ZERO
		dashes = maxi(dashes, 1) if _dash_cd <= 0.0 else dashes

func _pared(delta: float, x: int, y: int) -> void:
	if _dash_cd <= 0.0:
		dashes = 1
	if is_on_floor() or x == -_pared_dir or (x == 0 and y == 0):
		estado = E.NORMAL
		return
	if not _toca_pared(_pared_dir):
		estado = E.NORMAL
		if _subiendo_pared:
			velocity = Vector2(_pared_dir * 90.0, -150.0)
		return
	_subiendo_pared = false
	if energia <= 0.0:
		velocity.y = move_toward(velocity.y, CLIMB_SLIP, 900.0 * delta)
	elif y < 0:
		velocity.y = CLIMB_UP
		energia -= COSTE_SUBIR * delta
		_subiendo_pared = true
	elif y > 0:
		velocity.y = CLIMB_DOWN
	else:
		velocity.y = 0.0
		energia -= COSTE_QUIETA * delta
	velocity.x = _pared_dir * 10.0
	if _buffer > 0.0:
		energia -= COSTE_SALTO
		_salto_pared(_pared_dir)

func _dash(delta: float) -> void:
	_dash_t -= delta
	velocity = _dash_dir * DASH_SPEED
	if _dash_t <= 0.0:
		velocity = _dash_dir * END_DASH
		if _dash_dir.y < 0.0:
			velocity.y *= 0.75
		estado = E.NORMAL
		estela.emitting = false

func _impulso(delta: float) -> void:
	_impulso_t -= delta
	var d: Vector2 = nodo_pos - global_position
	if d.length() < 10.0 or _impulso_t <= 0.0:
		_terminar_impulso(true)
		return
	velocity = d.normalized() * IMPULSO_SPEED

func _saltar(x: int) -> void:
	velocity.y = JUMP
	velocity.x += x * JUMP_H
	_var_jump = VAR_JUMP
	_buffer = 0.0
	_coyote = 0.0
	_aplastar(Vector2(0.4, 0.6))
	_sonar("saltar")

func _salto_pared(lado: int) -> void:
	velocity = Vector2(-lado * WALLJUMP_H, JUMP)
	_lock = WALLJUMP_LOCK
	_lock_dir = -lado
	_var_jump = VAR_JUMP
	_buffer = 0.0
	mira = -lado
	estado = E.NORMAL
	_aplastar(Vector2(0.4, 0.6))
	_sonar("saltar")

func _empezar_dash(x: int, y: int) -> void:
	var d := Vector2(x, y)
	if d == Vector2.ZERO:
		d = Vector2(mira, 0)
	_dash_dir = d.normalized()
	if x != 0:
		mira = x
	velocity = _dash_dir * DASH_SPEED
	estado = E.DASH
	_dash_t = DASH_TIME
	_dash_cd = DASH_COOLDOWN
	dashes -= 1
	_var_jump = 0.0
	estela.emitting = true
	_congelado = 0.03
	_empezar_intangible()
	var m := mundo()
	if m:
		m.temblar(1.5, 0.08)
	_sonar("dash")

func _empezar_intangible() -> void:
	intangible = true
	_intang_t = INTANGIBLE
	_fantasma_t = 0.0
	collision_mask = CAPA_MUNDO

func _fin_intangible() -> void:
	intangible = false
	_intang_t = 0.0
	collision_mask = CAPA_MUNDO | CAPA_VELO

func _dentro_de_velo() -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = $Forma.shape
	q.transform = $Forma.global_transform
	q.collision_mask = CAPA_VELO
	return not get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()

func _dejar_fantasma() -> void:
	var m := mundo()
	if m == null:
		return
	var f := Sprite2D.new()
	f.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	f.global_position = sprite.global_position
	f.scale = sprite.scale
	f.offset = sprite.offset
	f.flip_h = sprite.flip_h
	f.modulate = Color(1.0, 0.62, 0.3, 0.55)
	f.z_index = -1
	m.add_child(f)
	var tw := f.create_tween()
	tw.tween_property(f, "modulate:a", 0.0, 0.22)
	tw.tween_callback(f.queue_free)

func _nodo() -> void:
	var m := mundo()
	if nodo_pos == null:
		nodo_pos = global_position + Vector2(0, -12)
		if m:
			m.poner_nodo(nodo_pos)
	else:
		estado = E.IMPULSO
		_impulso_t = 1.2
		_sonar("impulso")
		estela.emitting = true
		_var_jump = 0.0

func _terminar_impulso(llego: bool) -> void:
	var dir := velocity.normalized()
	estado = E.NORMAL
	estela.emitting = false
	velocity = dir * (IMPULSO_SPEED * 0.5) if llego else Vector2.ZERO
	dashes = 1
	nodo_pos = null
	var m := mundo()
	if m:
		m.quitar_nodo()

func _atacar() -> void:
	_ataque_t = ATAQUE_ACTIVO
	_ataque_cd = ATAQUE_ACTIVO + ATAQUE_ESPERA
	# mover el Area entera; con scale.x el golpe salia por la espalda
	espada.position.x = ESPADA_X * mira
	espada.set_deferred("monitoring", true)
	queue_redraw()
	_sonar("espada")

func _on_espada(area: Area2D) -> void:
	if area.is_in_group("enemigo") and area.has_method("recibir_golpe"):
		area.recibir_golpe()
		velocity.x = -mira * 120.0
		var m := mundo()
		if m:
			m.impacto((espada.global_position + area.global_position) * 0.5)

func _draw() -> void:
	if _ataque_t > 0.0:
		var a0 := -PI * 0.45 if mira > 0 else PI * 0.55
		var c := Vector2(mira * 12, -18)
		draw_arc(c, 20.0, a0, a0 + PI * 0.9, 14, Color("#F6A253"), 3.0)
		draw_arc(c, 16.0, a0 + 0.2, a0 + PI * 0.7, 12, Color("#FBF3EE"), 1.0)

func _toca_pared(dir: int) -> bool:
	return _probar_solo_piedra(Vector2(dir * 2, 0))

func _pared_cerca() -> int:
	for d in [1, -1]:
		if _probar_solo_piedra(Vector2(d * WALL_CHECK, 0)):
			return d
	return 0

func _probar_solo_piedra(mov: Vector2) -> bool:
	var antes := collision_mask
	collision_mask = CAPA_MUNDO
	var choca := test_move(global_transform, mov)
	collision_mask = antes
	return choca

func _animar(x: int) -> void:
	sprite.modulate = Color.WHITE if dashes > 0 else Color(0.7, 0.7, 0.85)
	if intangible:
		sprite.modulate.a = 0.35 if int(_intang_t * 40.0) % 2 == 0 else 0.6
	var anim := "idle"
	sprite.speed_scale = 1.0
	match estado:
		E.DASH, E.IMPULSO:
			anim = "dash"
		E.PARED:
			anim = "wall_climb"
			mira = _pared_dir
			sprite.speed_scale = 0.0 if velocity.y == 0.0 else 1.0
		_:
			if is_on_floor():
				if absf(velocity.x) > 10.0:
					anim = "run"
					sprite.speed_scale = maxf(0.4, absf(velocity.x) / MAX_RUN)
			else:
				anim = "fall"
	if sprite.animation != anim:
		sprite.play(anim)
	sprite.flip_h = mira < 0

func _aplastar(s: Vector2) -> void:
	sprite.scale = s
	var tw := create_tween()
	tw.tween_property(sprite, "scale", Vector2(0.5, 0.5), 0.1)

func _sonar(nombre: String) -> void:
	var m := mundo()
	if m:
		m.sonar(nombre)

func recargar_dash() -> void:
	dashes = 1

func reaparecer(pos: Vector2) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	estado = E.NORMAL
	dashes = 1
	energia = STAMINA
	nodo_pos = null
	sprite.visible = true
	estela.emitting = false
	_var_jump = 0.0
	_lock = 0.0
	_fin_intangible()

func morir() -> void:
	estado = E.MUERTA
	velocity = Vector2.ZERO
	sprite.visible = false
	estela.emitting = false
	_fin_intangible()

func congelar(seg: float) -> void:
	_congelado = seg

func empujar(v: Vector2) -> void:
	_empuje += v

func puntos_peligro() -> Array:
	var p := global_position
	return [p + Vector2(-5, -1), p + Vector2(5, -1), p + Vector2(0, -12), p + Vector2(0, -23)]
