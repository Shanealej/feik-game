extends RefCounted

const NPC := {
	"mora": {
		"especiales": [
			["sello0", ["…Se abrió. Hacía mucho que no lo veía abierto.", "El pueblo está al otro lado. Pregunta allí por la salida."]],
		],
		"charlas": [
			["Este paso lo cerraron los Vígiles. Hace tanto que ya no me acuerdo.",
			 "Para abrirlo hacen falta tres cristales del alba. Brillan dorados. Hay por estos caminos."],
			["Detrás de mí está Mansio, el pueblo. Allí sabrán decirte cómo salir de aquí.",
			 "Yo no. Yo solo vigilo esta piedra."],
			["Las cadenas de atrás solo dejan pasar lo que va deprisa.",
			 "Y el fuego frío igual. Si corres de golpe, no te tocan."],
		],
		"relleno": [
			["Te faltan {faltan}."],
			["Sin prisa. Esta puerta no se va a ir a ningún lado."],
		],
	},
	"vanitas": {
		"especiales": [
			["sello1", ["¿Abriste el sello del monumento? Los Vígiles van a estar de un humor…", "Mejor para mí. Cuando se enfadan, se distraen y no cobran el puesto."]],
		],
		"charlas": [
			["Bienvenida al mercado de Mansio. Aquí se vende de todo, menos puertas.",
			 "Las quitaron todas después de la Quema. Desde entonces nadie cierra nada."],
			["¿Salir de Latebra? Hay una sola puerta que sigue en pie.",
			 "Está en Clausura, la iglesia de los Vígiles. Al otro lado de la ciudad vieja.",
			 "Nadie la cruza. Pero tampoco nadie lo intenta, así que quién sabe."],
			["Lo que vendo sale de abajo, de la ciudad enterrada. Cosas de antes de la noche.",
			 "Un candelabro, media campana, una cuchara… La cuchara está casi nueva."],
		],
		"relleno": [
			["Llevas {cristales} cristales. No te los compro: los Vígiles dicen que no existen."],
			["Si encuentras algo bonito abajo, ya sabes dónde estoy."],
		],
	},
	"clavis": {
		"especiales": [
			["muertes>=15", ["Llevas {muertes} caídas. Rezaré por ti. Y por el suelo, que también sufre."]],
		],
		"charlas": [
			["Bendita seas. Soy Clavis. Rezo por las puertas que quitamos.",
			 "Cada llave de este rosario era de una casa del pueblo."],
			["La puerta de Clausura la guarda Custos, el señor de los Vígiles.",
			 "Dicen que él trajo la noche para protegernos del fuego. Desde entonces no ha vuelto a amanecer."],
			["Los caminos los cierran los Vígiles con sellos. Solo ceden ante la luz del alba.",
			 "Cuando la noche cayó, el último amanecer se rompió en pedazos. Esos cristales dorados son lo que queda."],
		],
		"relleno": [
			["Que Custos te guarde."],
			["Al sello de las afueras le faltan {faltan} cristales. Mira en los tejados."],
		],
	},
	"decorum": {
		"especiales": [],
		"charlas": [
			["Shhh. No mires arriba. La luna está perfectamente.",
			 "Ese polvo que cae no es de la luna. Es… decoración. Yo lo limpio."],
			["En Mansio todo está en orden. Sin puertas, sin secretos, sin polvo.",
			 "Bueno, polvo sí. Pero me lo como antes de que alguien lo vea."],
		],
		"relleno": [
			["Si alguien pregunta, aquí no pasa nada."],
			["La plaza tiene que estar limpia. Los Vígiles pasan revista."],
		],
	},
	"erro": {
		"especiales": [
			["sello1", ["Ya está abierto. El agujero del monumento baja a Immemor, la ciudad vieja.",
				"Allí abajo hay una chimenea que sube hasta la iglesia. Es el único camino."]],
		],
		"charlas": [
			["Hola. ¿Vas hacia la niebla? No sirve. Por mucho que camines, vuelves a la plaza.",
			 "Lo he intentado más veces de las que recuerdo."],
			["El camino a Clausura no va por arriba. Va por debajo.",
			 "Ese monumento tiene un agujero que baja a la ciudad vieja. Pero los Vígiles lo sellaron."],
			["Para abrirlo necesitas cuatro cristales de por aquí: el mercado, los tejados, la plaza…",
			 "Yo los he visto brillar. Nunca he tenido valor de cogerlos."],
		],
		"relleno": [
			["Te faltan {faltan} cristales para el sello del monumento."],
			["La niebla siempre está ahí. Uno se acostumbra."],
		],
	},
	"folia": {
		"especiales": [],
		"charlas": [
			["¡Ah! Perdón, no te había visto. Soy Folia. Recojo páginas de los registros viejos.",
			 "Cuentan cómo era el pueblo antes de la noche. Tenía puertas, y amanecía todos los días."],
			["Hay páginas que dicen que la Quema empezó dentro de la ciudad.",
			 "Que fueron los vecinos los que prendieron fuego a sus puertas para poder salir.",
			 "Los Vígiles dicen que eso es mentira. Yo… solo guardo las páginas."],
		],
		"relleno": [
			["Perdón. Ya me voy. Bueno, tú te vas. Perdón."],
			["Si encuentras alguna página por ahí, déjala donde estaba, por favor."],
		],
	},
	"tabula": {
		"especiales": [
			["sello2", ["El sello de la chimenea ya no está. Arriba queda Clausura.", "Yo me quedo aquí. Alguien tiene que ordenar esto."]],
		],
		"charlas": [
			["Silencio, por favor. Esto es Immemor, la ciudad vieja. Ahora es un archivo.",
			 "Cada lápida guarda un nombre. Los que llegaban a Latebra dejaban aquí el suyo."],
			["Esta ciudad se enterró después de la Quema y encima construyeron Mansio.",
			 "Por eso las calles de aquí abajo acaban en paredes."],
			["La salida está al final: una chimenea que sube hasta la iglesia.",
			 "La sellaron, como todo. Tres cristales y se abre."],
		],
		"relleno": [
			["El sello de la chimenea pide {req}. Llevas {zona_cristales}."],
			["No pises las lápidas, por favor."],
		],
	},
	"tenebrio": {
		"especiales": [],
		"charlas": [
			["¿Quién anda ahí arriba? Ah, es el suelo. Desde abajo todo parece techo.",
			 "Soy Tenebrio. Cavo estos túneles desde que se hundió la calle."],
			["Más adelante la calle se hundió la noche de la Quema. No hay forma de saltar esos huecos.",
			 "Los que pasaron, pasaron corriendo de golpe. Como si volaran un momento."],
		],
		"relleno": [
			["Cava, cava."],
			["Si oyes ruido en las paredes, soy yo."],
		],
	},
}

static func conversacion(id: String) -> PackedStringArray:
	if not NPC.has(id):
		return PackedStringArray()
	var datos: Dictionary = NPC[id]
	var elegida: Array = []
	for e in datos["especiales"]:
		var clave: String = id + ":" + e[0]
		if not Juego.vistos.has(clave) and _cumple(e[0]):
			Juego.vistos[clave] = true
			elegida = e[1]
			break
	if elegida.is_empty():
		var v: int = Juego.visitas.get(id, 0)
		var charlas: Array = datos["charlas"]
		var relleno: Array = datos["relleno"]
		elegida = charlas[v] if v < charlas.size() else relleno[(v - charlas.size()) % relleno.size()]
		Juego.visitas[id] = v + 1
	var out := PackedStringArray()
	for l in elegida:
		out.append(_rellenar(l))
	return out

static func _cumple(c: String) -> bool:
	if c == "terminado":
		return Juego.veces_terminado > 0
	if c == "jefe":
		return Juego.jefe_vencido
	if c == "nodo":
		return Juego.tiene_nodo
	if c.begins_with("sello"):
		return Juego.sello_abierto(int(c.substr(5)))
	if c.begins_with("cristales>="):
		return Juego.cristales.size() >= int(c.substr(11))
	if c.begins_with("muertes>="):
		return Juego.muertes >= int(c.substr(9))
	push_warning("condición de diálogo desconocida: " + c)
	return false

static func _rellenar(t: String) -> String:
	var z := Juego.zona
	return t.format({"cristales": Juego.cristales.size(), "zona_cristales": Juego.cristales_zona(z),
		"req": Juego.requeridos(z), "faltan": Juego.faltan(z), "muertes": Juego.muertes})
