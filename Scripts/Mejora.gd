class_name Mejora
extends CanvasLayer

# --- Constantes y Variables ---

# Diccionario que almacena el nombre de la mejora y su "peso" o probabilidad de aparecer [0]
const MEJORAS: Dictionary = {
	"Mas Ataque": [25],
	"Mas Vida": [25],
	"Recuperacion Vida": [30],
	"Multiplicador Daño": [1],
	"Velocidad": [15],
	"Velocidad Disparo": [4]
}

var _jugador: Node2D


# --- Ciclo de Vida ---

"""
Esta función se ejecuta cuando el nodo se añade al árbol de la escena.
Asegura que el menú de mejoras se dibuje por encima del resto del juego (layer = 10) 
y establece el modo de proceso para que funcione y responda incluso cuando el juego 
principal está pausado (PROCESS_MODE_ALWAYS).
"""
func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	# Obtiene y guarda la referencia al nodo del jugador buscando en su grupo
	_jugador = get_tree().get_nodes_in_group("Jugador")[0]


# --- Interfaz y Menús ---

"""
Prepara y muestra las opciones de mejora disponibles para el jugador.
Llama a la función probabilística para obtener una lista de mejoras al azar 
y recorre dicha lista creando un botón físico en el panel para cada una.
"""
func _construirMenu() -> void:
	var panel := $ColorRect/Panel
	
	# Pedimos exactamente 3 mejoras aleatorias según su probabilidad
	var mejoras := _rollMejoras(3)
	
	for i in mejoras.size():
		_crearBoton(mejoras[i], i, panel)

"""
Instancia y configura dinámicamente un nodo Button para representar una mejora.
Calcula matemáticamente su posición en la pantalla basándose en su índice,
le inyecta el script de sonidos y conecta sus señales de interacción.
"""
func _crearBoton(nombre: String, indice: int, panel: Control) -> void:
	var boton := Button.new()
	
	# Se le asigna dinámicamente un script para manejar sus sonidos por defecto
	boton.set_script(load("res://Scripts/AsignacionMultiopcion.gd"))
	boton.text = nombre
	boton.custom_minimum_size = Vector2(180, 60)
	boton.set_anchors_preset(Control.PRESET_CENTER)
	
	# Cálculo de la separación horizontal de los botones basándose en su orden (indice)
	var separacion: float = 220.0
	var offset_x: float = (indice - 1) * separacion
	
	boton.offset_left   = offset_x - 90
	boton.offset_right  = offset_x + 90
	boton.offset_top    = -10
	boton.offset_bottom = 30
	
	# Conectamos las señales. Al presionar, enviamos el nombre de la mejora usando bind()
	boton.pressed.connect(_on_mejora_elegida.bind(nombre))
	boton.pressed.connect(boton.sonidoPresionarBoton)
	boton.mouse_entered.connect(boton.sonidoSeleccionBoton)
	
	panel.add_child(boton)


# --- Interacciones y Señales ---

"""
Se dispara cuando el jugador hace clic en uno de los botones de mejora generados.
Detiene la interacción, reproduce la animación de salida de la interfaz, 
limpia la memoria borrando los botones usados y transfiere la mejora al personaje.
"""
func _on_mejora_elegida(nombre: String) -> void:
	# 1. CERRAR CON ANIMACIÓN: En lugar de visible = false, llamamos al script del ColorRect
	# Utilizamos await para pausar la ejecución de esta función hasta que la animación termine
	await $ColorRect/Panel.cerrar()
	
	# 2. Borramos los botones del nivel actual para dejar el panel limpio para el próximo nivel
	for boton in $ColorRect/Panel.get_children():
		if boton is Button:
			boton.queue_free()
			
	visible = false

	# 3. Aplicamos la mejora al jugador enviando el nombre de la estadística elegida.
	_jugador.aplicarMejora(nombre)


# --- Otras funciones ---

"""
Función matemática que simula el lanzamiento de unos dados con peso (Gacha/Loot).
Recibe la cantidad de mejoras que debe devolver y selecciona nombres del diccionario 
MEJORAS teniendo en cuenta la probabilidad individual de cada una.
Devuelve un Array de Strings con los nombres elegidos.
"""
func _rollMejoras(cantidad: int) -> Array:
	var total: int = 0
	
	# Suma el peso acumulado de todas las mejoras disponibles
	for datos in MEJORAS.values():
		total += datos[0]
		
	var resultado: Array = []
	var i: int = 0
	
	while i < cantidad:
		var roll: float = randf() * total
		var cumulative: int = 0
		var result: String = MEJORAS.keys()[0]
		var found: bool = false
		var j: int = 0
		
		# Recorre las probabilidades acumulativas hasta que el dado caiga dentro del rango
		while j < MEJORAS.size() and not found:
			cumulative += MEJORAS.values()[j][0]
			if roll < cumulative:
				result = MEJORAS.keys()[j]
				found = true
			j += 1
			
		resultado.append(result)
		i += 1
		
	return resultado
