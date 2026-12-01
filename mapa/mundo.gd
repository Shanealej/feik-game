extends Node2D

signal entro_sala(sala: Vector2i)

const SALA := Vector2(480, 272)
const T := 16
const COLS := 30
const FILAS := 17
const COSA := preload("res://mapa/cosa.tscn")
const PLATAFORMA := preload("res://mapa/plataforma.tscn")
const VELO := preload("res://mapa/velo.gd")
const SELLO := preload("res://mapa/sello.gd")
const TEX_TILES := preload("res://mapa/tiles/Dungeon Tile Set.png")
const FONDOS := {
	0: [["crepusum/cielo", 0.0], ["crepusum/montes", 0.05], ["crepusum/nubes", 0.1],
		["crepusum/canon", 0.2], ["crepusum/delante", 0.35]],
	2: [["immemor/fondo", 0.05], ["immemor/cueva", 0.15]],
}
const TINTES := [Color("#F0C8B4"), Color("#9AA0D0"), Color("#86B8A4"), Color("#8FB4CC")]
const NOMBRES_ZONA := ["Crepusum", "Mansio", "Immemor", "Clausura"]
const TINTES_LUGAR := {
	"El Mercado": Color("#F2C9A0"),
	"La Plaza": Color("#A8AEDC"),
	"Las Afueras": Color("#8EA6A8"),
}

const VIGA := [Vector2i(1, 9), Vector2i(2, 9), Vector2i(3, 9)]
const PINCHOS := [Vector2i(2, 14), Vector2i(4, 14), Vector2i(5, 14)]
const MURO_FONDO := [Vector2i(8, 6), Vector2i(9, 6), Vector2i(8, 7), Vector2i(9, 7), Vector2i(7, 6), Vector2i(6, 7)]
const VENTANA := Vector2i(10, 2)
const ALT_IZQ := 1
const ALT_DER := 2

@onready var feik: CharacterBody2D = $Feik
@onready var camara: Camera2D = $Camara
@onready var suelo: TileMapLayer = $Suelo
@onready var pinchos: TileMapLayer = $Pinchos
@onready var detras: TileMapLayer = $Detras
@onready var cosas: Node2D = $Cosas
@onready var tinte: CanvasModulate = $Tinte
var interfaz: Node = null
@onready var efectos: AudioStreamPlayer = $Efectos
@onready var musica: AudioStreamPlayer = $Musica

const VOLUMEN_MUSICA := -10.0
const MUSICAS := ["crepusum", "mansio", "immemor", "clausura"]
var _musica_actual := "-"
var _tween_musica: Tween

var sala := Vector2i(-99, 0)
var zona := -1
var reaparicion := Vector2(104, 240)
var _piso_guardado := false
var _muriendo := false
var _temblor := 0.0
var _temblor_t := 0.0
var _marca: Line2D
var _puerta_jefe: Array[Vector2i] = []
var _tween_cam: Tween
var _indice := {}
var _fondos := {}
var _antorchas: Array[Sprite2D] = []
var lugar := ""
var SALAS: Array = []

func _ready() -> void:
	# la interfaz y la musica se usan solo si ya estan en el proyecto
	if ResourceLoader.exists("res://interfaces/interfaz.tscn"):
		interfaz = load("res://interfaces/interfaz.tscn").instantiate()
		add_child(interfaz)
	else:
		Juego.jugando = true
	for z in Juego.ZONAS:
		# solo las zonas que ya estan en el proyecto
		if ResourceLoader.exists("res://mapa/salas/%s.gd" % z):
			SALAS.append_array(load("res://mapa/salas/%s.gd" % z).SALAS)
	var ts := _crear_tileset()
	for capa in [suelo, pinchos, detras]:
		capa.tile_set = ts
	_construir()
	_crear_fondos()
	if ResourceLoader.exists("res://mapa/fondos/mansio/background.png"):
		$Lejos/FondoLejos.texture = load("res://mapa/fondos/mansio/background.png")
		$Cerca/FondoCerca.texture = load("res://mapa/fondos/mansio/middleground.png")
	_limites()
	_crear_marca()
	musica.process_mode = Node.PROCESS_MODE_ALWAYS
	efectos.play()
	feik.global_position = reaparicion
	_actualizar_sala()

func _physics_process(_delta: float) -> void:
	if _muriendo or feik.estado == feik.E.MUERTA:
		return
	var s := Vector2i(floori(feik.global_position.x / SALA.x), floori(feik.global_position.y / SALA.y))
	if s != sala and _indice.has(s):
		_actualizar_sala()
	if not _piso_guardado and feik.is_on_floor() and _suelo_firme(feik.global_position):
		reaparicion = feik.global_position
		_piso_guardado = true
	for p in feik.puntos_peligro():
		var c := pinchos.local_to_map(pinchos.to_local(p))
		if pinchos.get_cell_source_id(c) == -1:
			continue
		var peligro := false
		match pinchos.get_cell_alternative_tile(c):
			ALT_IZQ:
				peligro = fposmod(p.x, T) >= 6.0
			ALT_DER:
				peligro = fposmod(p.x, T) <= 10.0
			_:
				peligro = fposmod(p.y, T) >= 7.0
		if peligro:
			matar_feik()
			return
	if feik.global_position.y > (sala.y + 1) * SALA.y + 24:
		matar_feik()

func _process(delta: float) -> void:
	if _temblor_t > 0.0:
		_temblor_t -= delta
		camara.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _temblor
	else:
		camara.offset = Vector2.ZERO
	if _marca.visible:
		_marca.scale = Vector2.ONE * (1.0 + sin(Time.get_ticks_msec() * 0.01) * 0.15)
	_mover_fondos()
	var cuadro := int(Time.get_ticks_msec() / 110.0) % 4
	for a in _antorchas:
		a.frame = cuadro

func _punto_seguro(x: float, x0: float) -> Vector2:
	var y := _suelo_debajo(x)
	if y < 0.0:
		for borde in [x0 + 24.0, x0 + SALA.x - 24.0]:
			y = _suelo_debajo(borde)
			if y >= 0.0:
				return Vector2(borde, y)
		return Vector2.INF
	return Vector2(x, y)

func _suelo_debajo(x: float) -> float:
	var col := floori(x / T)
	var fila0 := sala.y * FILAS
	var desde := maxi(fila0 + 1, floori(feik.global_position.y / T) - 1)
	for fila in range(desde, fila0 + FILAS):
		if suelo.get_cell_source_id(Vector2i(col, fila)) != -1 and suelo.get_cell_source_id(Vector2i(col, fila - 1)) == -1:
			return fila * T
	return -1.0

func _suelo_firme(pie: Vector2) -> bool:
	var c := suelo.local_to_map(suelo.to_local(pie + Vector2(0, 4)))
	return suelo.get_cell_source_id(c) != -1

func _actualizar_sala() -> void:
	var primera := sala.x == -99
	sala = Vector2i(floori(feik.global_position.x / SALA.x), floori(feik.global_position.y / SALA.y))
	var x0 := sala.x * SALA.x
	var seguro := _punto_seguro(clampf(feik.global_position.x, x0 + 10, x0 + SALA.x - 10), x0)
	if seguro != Vector2.INF:
		reaparicion = seguro
	_piso_guardado = false
	for c in get_tree().get_nodes_in_group("cosa"):
		if c.get("tipo") == 0 and not c.get("es_proyectil"):
			c.reiniciar()
	var destino := Vector2(sala) * SALA
	if primera:
		camara.position = destino
	else:
		feik.congelar(0.25)
		if _tween_cam:
			_tween_cam.kill()
		_tween_cam = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_tween_cam.tween_property(camara, "position", destino, 0.25)
	var datos_sala: Dictionary = SALAS[_indice[sala]]
	var z: int = datos_sala["zona"]
	var nuevo_lugar: String = datos_sala.get("lugar", "")
	if nuevo_lugar != lugar:
		lugar = nuevo_lugar
		var tw_l := create_tween()
		tw_l.tween_property(tinte, "color", TINTES_LUGAR.get(lugar, TINTES[z]), 0.6 if not primera else 0.0)
		if not primera and lugar != "" and z == zona:
			if interfaz:
				interfaz.mostrar_zona(NOMBRES_ZONA[z], lugar)
	if z != zona:
		zona = z
		Juego.zona = z
		for k in _fondos:
			_fondos[k].visible = k == z
		$Lejos.visible = z == 1
		$Cerca.visible = z == 1
		var tw := create_tween()
		tw.tween_property(tinte, "color", TINTES_LUGAR.get(lugar, TINTES[z]), 0.6 if not primera else 0.0)
		if not Juego.jefe_vencido:
			poner_musica(MUSICAS[z])
		if not primera and interfaz:
			interfaz.mostrar_zona(NOMBRES_ZONA[z], lugar)
			Juego.guardar()
	entro_sala.emit(sala)

func _limites() -> void:
	var cuerpo := StaticBody2D.new()
	cuerpo.collision_layer = 1
	var forma := CollisionShape2D.new()
	var linea := WorldBoundaryShape2D.new()
	linea.normal = Vector2.DOWN
	forma.shape = linea
	forma.position = Vector2(0, 0)
	cuerpo.add_child(forma)
	add_child(cuerpo)

func matar_feik() -> void:
	if _muriendo:
		return
	_muriendo = true
	Juego.muertes += 1
	sonar("morir")
	_explosion(feik.global_position + Vector2(0, -12))
	feik.morir()
	temblar(2.0, 0.12)
	await get_tree().create_timer(0.08).timeout
	if interfaz:
		await interfaz.fundir(1.0, 0.15)
	quitar_nodo()
	for c in get_tree().get_nodes_in_group("cosa"):
		c.reiniciar()
	feik.reaparecer(reaparicion)
	if interfaz:
		await interfaz.fundir(0.0, 0.15)
	_muriendo = false

func _explosion(pos: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 24
	p.lifetime = 0.45
	p.spread = 180.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 150.0
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.0
	var g := Gradient.new()
	g.colors = PackedColorArray([Color("#FBF3EE"), Color("#F6A253"), Color(0.9, 0.47, 0.29, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	p.color_ramp = g
	p.z_index = 10
	add_child(p)
	p.emitting = true
	get_tree().create_timer(0.8).timeout.connect(p.queue_free)

func temblar(fuerza: float, seg: float) -> void:
	_temblor = fuerza
	_temblor_t = seg

func impacto(pos: Vector2) -> void:
	_chispas(pos, 14, [Color("#FFFFFF"), Color("#F6A253"), Color(0.9, 0.47, 0.29, 0.0)], 80.0, 190.0, 0.3)
	congelar_juego(0.06)
	temblar(2.5, 0.12)

func polvo(pie: Vector2) -> void:
	var p := _chispas(pie, 6, [Color(0.8, 0.78, 0.85, 0.8), Color(0.8, 0.78, 0.85, 0.0)], 15.0, 40.0, 0.3)
	p.direction = Vector2.UP
	p.spread = 70.0
	p.gravity = Vector2(0, 60)

func destello(pos: Vector2, color: Color) -> void:
	_chispas(pos, 18, [Color.WHITE, color, Color(color, 0.0)], 30.0, 110.0, 0.5)

func _chispas(pos: Vector2, n: int, colores: Array, vmin: float, vmax: float, vida: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = n
	p.lifetime = vida
	p.spread = 180.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = vmin
	p.initial_velocity_max = vmax
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.5
	var g := Gradient.new()
	g.colors = PackedColorArray(colores)
	var offs := PackedFloat32Array()
	for i in colores.size():
		offs.append(float(i) / maxf(1.0, colores.size() - 1.0))
	g.offsets = offs
	p.color_ramp = g
	p.z_index = 10
	add_child(p)
	p.emitting = true
	get_tree().create_timer(vida + 0.3).timeout.connect(p.queue_free)
	return p

func es_solido(pos: Vector2) -> bool:
	return suelo.get_cell_source_id(suelo.local_to_map(suelo.to_local(pos))) != -1

func congelar_juego(seg: float) -> void:
	Engine.time_scale = 0.05
	await get_tree().create_timer(seg, true, false, true).timeout
	Engine.time_scale = 1.0

func sonar(nombre: String) -> void:
	var ruta := "res://musica/efectos/%s.wav" % nombre
	if ResourceLoader.exists(ruta):
		var pb := efectos.get_stream_playback() as AudioStreamPlaybackPolyphonic
		if pb:
			pb.play_stream(load(ruta))

func poner_musica(nombre: String) -> void:
	if nombre == _musica_actual:
		return
	_musica_actual = nombre
	if _tween_musica:
		_tween_musica.kill()
	_tween_musica = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if musica.playing:
		_tween_musica.tween_property(musica, "volume_db", -40.0, 0.4)
	_tween_musica.tween_callback(func():
		musica.stop()
		var s := _cargar_musica(nombre)
		if s == null:
			return
		musica.stream = s
		musica.volume_db = VOLUMEN_MUSICA
		musica.play())

# la musica de cada zona es musica/<zona>.(ogg, mp3 o wav); la del jefe, musica/custos
func _cargar_musica(nombre: String) -> AudioStream:
	if nombre == "":
		return null
	var base := "res://musica/%s" % nombre
	for ext in ["ogg", "mp3", "wav"]:
		if not ResourceLoader.exists(base + "." + ext):
			continue
		var s: AudioStream = load(base + "." + ext)
		if s is AudioStreamWAV:
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_begin = 0
			s.loop_end = int(s.get_length() * s.mix_rate)
		else:
			s.loop = true
		return s
	return null

func _crear_marca() -> void:
	_marca = Line2D.new()
	var pts := PackedVector2Array()
	for i in 13:
		pts.append(Vector2.from_angle(TAU * i / 12.0) * 5.0)
	_marca.points = pts
	_marca.width = 2.0
	_marca.default_color = Color("#FF8030")
	_marca.z_index = 8
	_marca.visible = false
	add_child(_marca)

func poner_nodo(pos: Vector2) -> void:
	_marca.position = pos
	_marca.visible = true
	sonar("nodo")

func quitar_nodo() -> void:
	if _marca:
		_marca.visible = false

func cerrar_puerta_jefe() -> void:
	var borde := (_puerta_jefe[0].x + 1) * T + 10.0
	while feik.global_position.x < borde:
		await get_tree().physics_frame
	for c in _puerta_jefe:
		suelo.set_cell(c, 0, Vector2i(2, 2))
	temblar(3.0, 0.3)
	reaparicion = Vector2(borde + 24.0, _suelo_debajo(borde + 24.0))
	_piso_guardado = true

func _crear_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)
	var src := TileSetAtlasSource.new()
	src.texture = TEX_TILES
	src.texture_region_size = Vector2i(T, T)
	ts.add_source(src, 0)
	var usados: Array[Vector2i] = []
	for y in range(1, 4):
		for x in range(1, 4):
			usados.append(Vector2i(x, y))
	usados.append_array(VIGA)
	usados.append_array(PINCHOS)
	usados.append_array(MURO_FONDO)
	for y in 2:
		for x in 2:
			usados.append(VENTANA + Vector2i(x, y))
	for c in usados:
		if not src.has_tile(c):
			src.create_tile(c)
	var h := T / 2.0
	for y in range(1, 4):
		for x in range(1, 4):
			var td := src.get_tile_data(Vector2i(x, y), 0)
			td.add_collision_polygon(0)
			td.set_collision_polygon_points(0, 0, PackedVector2Array([
				Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)]))
	for c in PINCHOS:
		for alt in [ALT_IZQ, ALT_DER]:
			src.create_alternative_tile(c, alt)
			var td := src.get_tile_data(c, alt)
			td.transpose = true
			td.flip_h = alt == ALT_DER
	for c in VIGA:
		var td := src.get_tile_data(c, 0)
		td.add_collision_polygon(0)
		td.set_collision_polygon_points(0, 0, PackedVector2Array([
			Vector2(-h, -h), Vector2(h, -h), Vector2(h, -h + 5), Vector2(-h, -h + 5)]))
		td.set_collision_polygon_one_way(0, 0, true)
	return ts

func sala_de(punto: Vector2) -> int:
	return _indice.get(Vector2i(floori(punto.x / SALA.x), floori(punto.y / SALA.y)), -1)

func origen_sala(i: int) -> Vector2:
	return Vector2(SALAS[i]["pos"]) * SALA

func _construir() -> void:
	var piedra := {}
	var vigas := {}
	var velos := {}
	Juego.totales = [0, 0, 0, 0]
	for i in SALAS.size():
		var d: Dictionary = SALAS[i]
		_indice[d["pos"]] = i
		var mapa: Array = d["mapa"]
		var textos: Array = d["textos"]
		var mueve: Array = d["mueve"]
		var npcs: Array = d["npcs"]
		var n_npc := 0
		var n_texto := 0
		var n_mueve := 0
		var n_torreta := 0
		var ox: int = d["pos"].x * COLS
		var oy: int = d["pos"].y * FILAS
		var interior: bool = d["zona"] == 3
		var sello_celdas: Array[Vector2i] = []
		for deco in d["deco"]:
			if deco[0] == "guirnalda":
				_guirnalda(Vector2((ox + deco[1]) * T, (oy + deco[2]) * T), Vector2((ox + deco[3]) * T, (oy + deco[2]) * T))
			else:
				_decorado(deco[0], Vector2((ox + deco[1]) * T + T / 2.0, (oy + deco[2]) * T), ox * T)
		if d.get("ambiente", "") != "":
			_ambiente(d["ambiente"], Vector2(ox * T, oy * T))
		for y in FILAS:
			var fila: String = mapa[y]
			for x in COLS:
				var ch := fila[x]
				var c := Vector2i(ox + x, oy + y)
				var pie := Vector2(c.x * T + T / 2.0, (c.y + 1) * T)
				var centro := Vector2(c.x * T + T / 2.0, c.y * T + T / 2.0)
				if interior and ch != "#":
					detras.set_cell(c, 0, MURO_FONDO[(c.x * 7 + y * 3) % MURO_FONDO.size()])
				# "#" piedra, = viga, ^<> pinchos, c brasa, * cristal, v velo, x fuego, T/Y gargola, D sello, w muro de fondo, p pedestal de fondo, n npc, k cartel
				match ch:
					"#":
						piedra[c] = true
					"=":
						vigas[c] = true
					"^":
						pinchos.set_cell(c, 0, PINCHOS[(c.x + y) % PINCHOS.size()])
					"<":
						pinchos.set_cell(c, 0, PINCHOS[(c.x + y) % PINCHOS.size()], ALT_IZQ)
					">":
						pinchos.set_cell(c, 0, PINCHOS[(c.x + y) % PINCHOS.size()], ALT_DER)
					"S":
						reaparicion = pie
					"G":
						_puerta_jefe.append(c)
					"W":
						for yy in 2:
							for xx in 2:
								detras.set_cell(c + Vector2i(xx, yy), 0, VENTANA + Vector2i(xx, yy))
					"c":
						_cosa(0, centro)
					"*":
						var id := "s%d_%d_%d" % [i, x, y]
						Juego.totales[d["zona"]] += 1
						_cosa(6, centro, "", {"cristal_id": id, "zona": d["zona"]})
					"v":
						velos[c] = true
					"x":
						_cosa(3, centro, "", {"radio_fuego": 6.0})
					"T", "Y":
						var datos_t: Array = d["torretas"][n_torreta]
						n_torreta += 1
						_cosa(7, centro, "", {"dir_disparo": -1 if ch == "T" else 1,
							"intervalo": datos_t[0], "desfase": datos_t[1]})
					"w":
						detras.set_cell(c, 0, MURO_FONDO[(c.x * 7 + y * 3) % MURO_FONDO.size()])
					"p":
						detras.set_cell(c, 0, Vector2i(1, 1))
					"D":
						sello_celdas.append(c)
					"k":
						_cosa(1, pie, textos[n_texto])
						n_texto += 1
					"R":
						_cosa(2, pie)
					"n":
						var datos: Dictionary = npcs[n_npc]
						_cosa(5, pie, "", {"npc_id": datos["id"], "nombre": datos["nombre"]})
						n_npc += 1
					"N":
						var r := _cosa(2, pie)
						r.da_nodo = true
					"M":
						_cosa(4, pie)
					"f", "m":
						var p := PLATAFORMA.instantiate()
						p.position = Vector2(c.x * T + T * 1.5, c.y * T)
						if ch == "m":
							var mv: Array = mueve[n_mueve]
							p.modo = 1
							p.destino = Vector2(mv[0] * T, mv[1] * T)
							p.tiempo = mv[2]
							n_mueve += 1
						cosas.add_child(p)
					"B":
						var jefe: Node = load("res://personajes/custos/custos.tscn").instantiate()
						jefe.position = centro
						cosas.add_child(jefe)
		if not sello_celdas.is_empty():
			_sello(sello_celdas, d["zona"])
	for c in piedra:
		var arriba := piedra.has(c + Vector2i.UP)
		var abajo := piedra.has(c + Vector2i.DOWN)
		var izq := piedra.has(c + Vector2i.LEFT)
		var der := piedra.has(c + Vector2i.RIGHT)
		var fy := 1 if not arriba else (3 if not abajo else 2)
		var fx := 1 if not izq else (3 if not der else 2)
		suelo.set_cell(c, 0, Vector2i(fx, fy))
	for c in vigas:
		var fx := 1 if not vigas.has(c + Vector2i.LEFT) else (3 if not vigas.has(c + Vector2i.RIGHT) else 2)
		suelo.set_cell(c, 0, Vector2i(fx, 9))
	for c in velos:
		if velos.has(c + Vector2i.UP):
			continue
		var largo := 1
		while velos.has(c + Vector2i(0, largo)):
			largo += 1
		var v := VELO.new()
		v.position = Vector2(c) * T
		v.tam = Vector2(T, largo * T)
		cosas.add_child(v)

func _sello(celdas: Array[Vector2i], z: int) -> void:
	var a := celdas[0]
	var b := celdas[0]
	for c in celdas:
		a = Vector2i(mini(a.x, c.x), mini(a.y, c.y))
		b = Vector2i(maxi(b.x, c.x), maxi(b.y, c.y))
	var s := SELLO.new()
	s.zona = z
	s.position = Vector2(a) * T
	s.tam = Vector2(b - a + Vector2i.ONE) * T
	cosas.add_child(s)

func _guirnalda(desde: Vector2, hasta: Vector2) -> void:
	var cuerda := Line2D.new()
	cuerda.width = 1.0
	cuerda.default_color = Color("#2A2133")
	cuerda.z_index = -3
	var pts := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		pts.append(desde.lerp(hasta, t) + Vector2(0, sin(t * PI) * 14.0))
	cuerda.points = pts
	add_child(cuerda)
	var colores := [Color("#F6A253"), Color("#FFD27A"), Color("#E5734A")]
	for i in range(1, 12, 2):
		var farol := Polygon2D.new()
		farol.polygon = PackedVector2Array([Vector2(-2, 0), Vector2(2, 0), Vector2(2, 4), Vector2(-2, 4)])
		farol.color = colores[i % 3]
		farol.position = pts[i]
		farol.z_index = -3
		add_child(farol)

func _ambiente(tipo: String, origen: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.position = origen + SALA / 2.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = SALA / 2.0
	p.z_index = -2
	p.preprocess = 4.0
	var g := Gradient.new()
	match tipo:
		"luciernagas":
			p.amount = 22
			p.lifetime = 4.0
			p.gravity = Vector2(0, -6)
			p.initial_velocity_max = 8.0
			p.spread = 180.0
			g.colors = PackedColorArray([Color(1, 0.75, 0.4, 0), Color(1, 0.75, 0.4, 0.9), Color(1, 0.75, 0.4, 0)])
		"polvo_luna":
			p.amount = 30
			p.lifetime = 6.0
			p.gravity = Vector2(0, 8)
			p.initial_velocity_max = 4.0
			g.colors = PackedColorArray([Color(0.85, 0.9, 1, 0), Color(0.85, 0.9, 1, 0.7), Color(0.85, 0.9, 1, 0)])
		"niebla":
			p.amount = 14
			p.lifetime = 8.0
			p.direction = Vector2.LEFT
			p.spread = 10.0
			p.initial_velocity_min = 4.0
			p.initial_velocity_max = 10.0
			p.scale_amount_min = 18.0
			p.scale_amount_max = 30.0
			g.colors = PackedColorArray([Color(0.75, 0.82, 0.85, 0), Color(0.75, 0.82, 0.85, 0.12), Color(0.75, 0.82, 0.85, 0)])
		"brasas":
			p.amount = 16
			p.lifetime = 5.0
			p.gravity = Vector2(0, -10)
			p.initial_velocity_max = 6.0
			g.colors = PackedColorArray([Color(0.5, 0.86, 1, 0), Color(0.5, 0.86, 1, 0.6), Color(0.5, 0.86, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	p.color_ramp = g
	add_child(p)

func _decorado(nombre: String, pie: Vector2, borde_sala: float) -> void:
	var ruta := "res://mapa/decorado/%s.png" % nombre
	if not ResourceLoader.exists(ruta):
		return
	var tex: Texture2D = load(ruta)
	var d := Sprite2D.new()
	d.texture = tex
	d.centered = false
	var alto := tex.get_height()
	var ancho := tex.get_width()
	if nombre == "antorcha":
		d.hframes = 4
		ancho /= 4
		_antorchas.append(d)
	# si el png tiene filas transparentes abajo, bajarlo para que toque el suelo
	var usado := tex.get_image().get_used_rect()
	var vacio_abajo := alto - usado.end.y if nombre != "antorcha" else 0
	d.offset = Vector2(-ancho / 2.0, -alto + vacio_abajo)
	d.position = pie
	# recortar lo que se sale de su sala, si no se ve flotando en la de al lado
	var izq := maxf(0.0, borde_sala - (pie.x - ancho / 2.0))
	var der := maxf(0.0, (pie.x + ancho / 2.0) - (borde_sala + SALA.x))
	if nombre != "antorcha" and (izq > 0.0 or der > 0.0):
		d.region_enabled = true
		d.region_rect = Rect2(izq, 0, ancho - izq - der, alto)
		d.offset.x += izq
	d.z_index = -4
	if nombre.begins_with("casa"):
		d.modulate = Color(0.8, 0.8, 0.92)
		d.z_index = -6
	add_child(d)

func _crear_fondos() -> void:
	for z in FONDOS:
		var capa_lienzo := CanvasLayer.new()
		capa_lienzo.layer = -10
		capa_lienzo.visible = false
		add_child(capa_lienzo)
		_fondos[z] = capa_lienzo
		var cielo_hecho := false
		for capa in FONDOS[z]:
			var ruta: String = "res://mapa/fondos/%s.png" % capa[0]
			if not ResourceLoader.exists(ruta):
				continue
			var tex: Texture2D = load(ruta)
			if not cielo_hecho:
				var cielo := ColorRect.new()
				cielo.color = tex.get_image().get_pixel(0, 0)
				cielo.size = Vector2(960, 540)
				capa_lienzo.add_child(cielo)
				cielo_hecho = true
			var r := TextureRect.new()
			r.texture = tex
			r.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			r.stretch_mode = TextureRect.STRETCH_TILE
			r.size = Vector2(480 + tex.get_width() * 2, tex.get_height())
			r.scale = Vector2(2, 2)
			r.position = Vector2(0, 540 - tex.get_height() * 2)
			r.set_meta("factor", capa[1])
			r.set_meta("ancho", tex.get_width())
			capa_lienzo.add_child(r)

func _mover_fondos() -> void:
	if not _fondos.has(zona):
		return
	for r in _fondos[zona].get_children():
		if r is TextureRect:
			var ancho: float = r.get_meta("ancho")
			r.position.x = -fposmod(camara.position.x * r.get_meta("factor"), ancho) * 2.0

func _cosa(tipo: int, pos: Vector2, texto := "", extra := {}) -> Node:
	var k := COSA.instantiate()
	k.tipo = tipo
	k.texto = texto
	k.position = pos
	for prop in extra:
		k.set(prop, extra[prop])
	cosas.add_child(k)
	return k
