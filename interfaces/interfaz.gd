extends CanvasLayer

enum P { NADA, TITULO, PAUSA, FINAL, CREDITOS }

const CREDITOS := preload("res://interfaces/creditos.gd")
const TEMA := preload("res://interfaces/tema_feik.tres")
const GEMA := preload("res://mapa/efectos/gema_oro.png")
const NARANJA := Color("#F6A253")
const DORADO := Color("#FFD27A")
const LETRAS_POR_SEG := 48.0
const VEL_CREDITOS := 38.0

var pantalla := P.NADA
var _texto_t := 0.0
var _tween_zona: Tween
var _letras := 0.0
var _hay_mas := false
var _creditos_desde := P.TITULO

@onready var fundido: ColorRect = $Fundido
@onready var contador: Label = $Contador/Texto
@onready var cristales_texto: Label = $Cristales/Fila/Texto
@onready var cristales_icono: Control = $Cristales/Fila/Icono
@onready var zona: Control = $Zona
@onready var zona_nombre: Label = $Zona/Nombre
@onready var zona_lugar: Label = $Zona/Lugar
@onready var dialogo: PanelContainer = $Dialogo
@onready var dialogo_nombre: Label = $Dialogo/Fila/Caja/Nombre
@onready var dialogo_texto: Label = $Dialogo/Fila/Caja/Texto
@onready var dialogo_pista: Label = $Dialogo/Fila/Caja/Pie/Pista
@onready var flecha: Control = $Dialogo/Fila/Caja/Pie/Flecha
@onready var retrato: PanelContainer = $Dialogo/Fila/Retrato
@onready var retrato_imagen: TextureRect = $Dialogo/Fila/Retrato/Imagen
@onready var menu: PanelContainer = $Menu
@onready var titulo: Label = $Menu/Caja/Titulo
@onready var subtitulo: Label = $Menu/Caja/Subtitulo
@onready var boton1: Button = $Menu/Caja/Boton1
@onready var boton2: Button = $Menu/Caja/Boton2
@onready var boton3: Button = $Menu/Caja/Boton3
@onready var creditos: Control = $Creditos
@onready var rollo: VBoxContainer = $Creditos/Recorte/Rollo

func _ready() -> void:
	# el tema de la ventana no pasa a traves del CanvasLayer: se pone en cada caja
	get_tree().root.theme = TEMA
	for c in get_children():
		if c is Control:
			c.theme = TEMA
	boton1.pressed.connect(_boton1)
	boton2.pressed.connect(_boton2)
	boton3.pressed.connect(_boton3)
	flecha.draw.connect(func():
		var y := sin(Time.get_ticks_msec() * 0.008) * 2.0
		flecha.draw_colored_polygon(PackedVector2Array([Vector2(0, 2 + y), Vector2(12, 2 + y), Vector2(6, 10 + y)]), NARANJA))
	cristales_icono.draw.connect(func():
		cristales_icono.draw_texture_rect_region(GEMA, Rect2(1, 4, 12, 12), Rect2(0, 0, 12, 12)))
	_armar_creditos()
	mostrar_titulo.call_deferred()

func _process(delta: float) -> void:
	contador.text = "Caídas %d · %s" % [Juego.muertes, Juego.tiempo_texto()]
	var z := clampi(Juego.zona, 0, 3)
	var hay := Juego.cristales_zona(z)
	var req := Juego.requeridos(z)
	cristales_texto.text = "Cristales %d / %d" % [hay, req]
	cristales_texto.modulate = DORADO if hay >= req else Color.WHITE
	if dialogo.visible and dialogo_texto.visible_characters != -1:
		_letras += LETRAS_POR_SEG * delta
		dialogo_texto.visible_characters = int(_letras)
		if _letras >= dialogo_texto.get_total_character_count():
			dialogo_texto.visible_characters = -1
	var completo := not escribiendo()
	flecha.visible = completo and _hay_mas
	dialogo_pista.visible = completo and _hay_mas
	if flecha.visible:
		flecha.queue_redraw()
	if _texto_t > 0.0:
		_texto_t -= delta
		if _texto_t <= 0.0:
			borrar_texto()
	if pantalla == P.CREDITOS:
		_mover_creditos(delta)

func _unhandled_input(e: InputEvent) -> void:
	if pantalla == P.CREDITOS:
		if e.is_action_pressed("pausa") or e.is_action_pressed("saltar") or e.is_action_pressed("atacar"):
			_cerrar_creditos()
		return
	if e.is_action_pressed("pausa"):
		if pantalla == P.NADA:
			_abrir(P.PAUSA, "Pausa", "", ["Continuar", "Créditos", "Salir"])
		elif pantalla == P.PAUSA:
			_cerrar()

func mostrar_titulo() -> void:
	_abrir(P.TITULO, "FEIK", "Lo ya elegido\n\nFlechas + Z saltar · X dash · C espada · V Nodo\nWASD + Espacio saltar · Shift dash · J espada · I Nodo\nArriba: hablar · Esc pausa",
		["Jugar", "Créditos", "Salir"])

func mostrar_final() -> void:
	Juego.jugando = false
	Juego.terminar_partida()
	get_tree().get_first_node_in_group("mundo").poner_musica("crepusum")
	borrar_texto()
	await fundir(1.0, 0.8)
	_abrir(P.FINAL, "Espera… Este no es mi hogar.\n¿Dónde estoy?",
		"Caídas: %d · Tiempo: %s · Cristales: %d" % [Juego.muertes, Juego.tiempo_texto(), Juego.cristales.size()],
		["Créditos", "Otra vez", "Salir"])
	titulo.add_theme_font_size_override("font_size", 24)
	await get_tree().create_timer(3.0, true, false, true).timeout
	if pantalla == P.FINAL:
		abrir_creditos()

func _abrir(p: P, t: String, s: String, botones: Array) -> void:
	pantalla = p
	titulo.remove_theme_font_size_override("font_size")
	titulo.text = t
	subtitulo.text = s
	subtitulo.visible = s != ""
	var lista := [boton1, boton2, boton3]
	for i in lista.size():
		lista[i].visible = i < botones.size()
		if i < botones.size():
			lista[i].text = botones[i]
	menu.visible = true
	creditos.visible = false
	get_tree().paused = true
	boton1.grab_focus()

func _cerrar() -> void:
	menu.visible = false
	pantalla = P.NADA
	get_tree().paused = false

func _boton1() -> void:
	match pantalla:
		P.TITULO:
			Juego.jugando = true
			_cerrar()
			mostrar_zona("Crepusum")
			mostrar_texto("¿Dónde estoy?", 3.0, "Feik")
		P.PAUSA:
			_cerrar()
		P.FINAL:
			abrir_creditos()

func _boton2() -> void:
	match pantalla:
		P.TITULO, P.PAUSA:
			abrir_creditos()
		P.FINAL:
			_otra_vez()

func _boton3() -> void:
	get_tree().quit()

func _otra_vez() -> void:
	Juego.reiniciar()
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().reload_current_scene()

func _armar_creditos() -> void:
	for entrada in CREDITOS.LISTA:
		var l := Label.new()
		l.text = entrada[1]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		match entrada[0]:
			"grande":
				l.theme_type_variation = &"Titulo"
				l.add_theme_font_size_override("font_size", 24)
			"seccion":
				l.theme_type_variation = &"CreditoSeccion"
			"hueco":
				l.custom_minimum_size = Vector2(0, 18)
			_:
				l.theme_type_variation = &"Creditos"
		rollo.add_child(l)

func abrir_creditos() -> void:
	_creditos_desde = pantalla if pantalla != P.CREDITOS else P.TITULO
	pantalla = P.CREDITOS
	menu.visible = false
	creditos.visible = true
	get_tree().paused = true
	rollo.position.y = $Creditos/Recorte.size.y

func _mover_creditos(delta: float) -> void:
	var vel := VEL_CREDITOS * (4.0 if Input.is_action_pressed("abajo") else 1.0)
	rollo.position.y -= vel * delta
	if rollo.position.y < -rollo.size.y:
		_cerrar_creditos()

func _cerrar_creditos() -> void:
	creditos.visible = false
	match _creditos_desde:
		P.FINAL:
			_abrir(P.FINAL, "Espera… Este no es mi hogar.\n¿Dónde estoy?",
				"Caídas: %d · Tiempo: %s · Cristales: %d" % [Juego.muertes, Juego.tiempo_texto(), Juego.cristales.size()],
				["Créditos", "Otra vez", "Salir"])
			titulo.add_theme_font_size_override("font_size", 24)
		P.PAUSA:
			_abrir(P.PAUSA, "Pausa", "", ["Continuar", "Créditos", "Salir"])
		_:
			mostrar_titulo()

func mostrar_texto(t: String, seg: float, nombre := "", hay_mas := false, cara: Texture2D = null) -> void:
	retrato.visible = cara != null
	retrato_imagen.texture = cara
	dialogo_nombre.text = nombre
	dialogo_nombre.visible = nombre != ""
	dialogo_texto.text = t
	_letras = 0.0
	dialogo_texto.visible_characters = 0
	_hay_mas = hay_mas
	dialogo.visible = t != ""
	_texto_t = seg

func escribiendo() -> bool:
	return dialogo.visible and dialogo_texto.visible_characters != -1

func completar_texto() -> void:
	dialogo_texto.visible_characters = -1

func borrar_texto() -> void:
	dialogo.visible = false
	dialogo_texto.text = ""
	_texto_t = 0.0

func mostrar_zona(nombre: String, lugar := "") -> void:
	zona_nombre.text = nombre
	zona_lugar.text = lugar
	zona_lugar.visible = lugar != ""
	if _tween_zona:
		_tween_zona.kill()
	_tween_zona = create_tween()
	_tween_zona.tween_property(zona, "modulate:a", 1.0, 0.5)
	_tween_zona.tween_interval(1.8)
	_tween_zona.tween_property(zona, "modulate:a", 0.0, 0.8)

func fundir(alpha: float, seg: float) -> void:
	var tw := create_tween()
	tw.tween_property(fundido, "color:a", alpha, seg)
	await tw.finished
