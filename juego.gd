extends Node

signal cristales_cambiaron(zona: int)

const RUTA := "user://partida_beta.json"
const RUTA_PROGRESO := "user://progreso.json"
const ZONAS := ["crepusum", "mansio", "immemor", "clausura"]
# cristales que pide el sello de cada zona
const REQUERIDOS := [3, 4, 3, 3]

var muertes := 0
var tiempo := 0.0
var zona := 0
var tiene_nodo := false
var jefe_vencido := false
var jugando := false
var cristales := {}
var totales := [0, 0, 0, 0]
var visitas := {}
var vistos := {}
var veces_terminado := 0
var guardar_progreso := true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_controles()
	_cargar_progreso()

func _process(delta: float) -> void:
	if jugando and not get_tree().paused:
		tiempo += delta

func reiniciar() -> void:
	muertes = 0
	tiempo = 0.0
	zona = 0
	tiene_nodo = false
	jefe_vencido = false
	jugando = false
	cristales.clear()
	totales = [0, 0, 0, 0]
	visitas.clear()
	vistos.clear()

func tiene_cristal(id: String) -> bool:
	return cristales.has(id)

func recoger_cristal(id: String, z: int) -> void:
	if cristales.has(id):
		return
	cristales[id] = z
	cristales_cambiaron.emit(z)

func cristales_zona(z: int) -> int:
	var n := 0
	for id in cristales:
		if cristales[id] == z:
			n += 1
	return n

func requeridos(z: int) -> int:
	return REQUERIDOS[clampi(z, 0, REQUERIDOS.size() - 1)]

func faltan(z: int) -> int:
	return maxi(0, requeridos(z) - cristales_zona(z))

func sello_abierto(z: int) -> bool:
	return faltan(z) == 0

func guardar() -> void:
	var f := FileAccess.open(RUTA, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"muertes": muertes, "tiempo": tiempo, "zona": zona,
			"tiene_nodo": tiene_nodo, "jefe_vencido": jefe_vencido, "cristales": cristales.keys()}))

func terminar_partida() -> void:
	veces_terminado += 1
	if not guardar_progreso:
		return
	var f := FileAccess.open(RUTA_PROGRESO, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"veces_terminado": veces_terminado}))

func _cargar_progreso() -> void:
	if not FileAccess.file_exists(RUTA_PROGRESO):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(RUTA_PROGRESO))
	if d is Dictionary:
		veces_terminado = int(d.get("veces_terminado", 0))

func tiempo_texto() -> String:
	var s := int(tiempo)
	return "%02d:%02d" % [s / 60, s % 60]

func _controles() -> void:
	var teclas := {
		"izquierda": [KEY_LEFT, KEY_A], "derecha": [KEY_RIGHT, KEY_D],
		"arriba": [KEY_UP, KEY_W], "abajo": [KEY_DOWN, KEY_S],
		"saltar": [KEY_Z, KEY_SPACE, KEY_K], "dash": [KEY_X, KEY_SHIFT, KEY_L],
		"atacar": [KEY_C, KEY_J], "nodo": [KEY_V, KEY_I], "pausa": [KEY_ESCAPE, KEY_P, KEY_ENTER],
	}
	var botones := {
		"izquierda": [JOY_BUTTON_DPAD_LEFT], "derecha": [JOY_BUTTON_DPAD_RIGHT],
		"arriba": [JOY_BUTTON_DPAD_UP], "abajo": [JOY_BUTTON_DPAD_DOWN],
		"saltar": [JOY_BUTTON_A], "dash": [JOY_BUTTON_X, JOY_BUTTON_RIGHT_SHOULDER],
		"atacar": [JOY_BUTTON_B], "nodo": [JOY_BUTTON_Y, JOY_BUTTON_LEFT_SHOULDER],
		"pausa": [JOY_BUTTON_START],
	}
	var ejes := {
		"izquierda": [JOY_AXIS_LEFT_X, -1.0], "derecha": [JOY_AXIS_LEFT_X, 1.0],
		"arriba": [JOY_AXIS_LEFT_Y, -1.0], "abajo": [JOY_AXIS_LEFT_Y, 1.0],
		"dash": [JOY_AXIS_TRIGGER_RIGHT, 1.0],
	}
	for accion in teclas:
		if not InputMap.has_action(accion):
			InputMap.add_action(accion, 0.3)
		for k in teclas[accion]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(accion, e)
		for b in botones.get(accion, []):
			var e := InputEventJoypadButton.new()
			e.button_index = b
			InputMap.action_add_event(accion, e)
		if ejes.has(accion):
			var e := InputEventJoypadMotion.new()
			e.axis = ejes[accion][0]
			e.axis_value = ejes[accion][1]
			InputMap.action_add_event(accion, e)
