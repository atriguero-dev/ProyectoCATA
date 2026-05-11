class_name Mejora
extends CanvasLayer


const MEJORAS: Dictionary = {
	"Mas Ataque": [25],
	"Mas Vida": [25],
	"Recuperacion Vida": [30],
	"Multiplicador Daño": [1],
	"Velocidad": [15],
	"Velocidad Disparo": [4]
}

var _jugador: Node2D

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_jugador = get_tree().get_nodes_in_group("Jugador")[0]

func _construirMenu() -> void:
	var panel := $ColorRect/Panel
	var mejoras := _rollMejoras(3)
	for i in mejoras.size():
		_crearBoton(mejoras[i], i, panel)

func _crearBoton(nombre: String, indice: int, panel: Control) -> void:
	var boton := Button.new()
	boton.set_script(load("res://Scripts/AsignacionMultiopcion.gd"))
	boton.text = nombre
	boton.custom_minimum_size = Vector2(180, 60)
	boton.set_anchors_preset(Control.PRESET_CENTER)
	var separacion: float = 220.0
	var offset_x: float = (indice - 1) * separacion
	boton.offset_left   = offset_x - 90
	boton.offset_right  = offset_x + 90
	boton.offset_top    = -10
	boton.offset_bottom = 30
	boton.pressed.connect(_on_mejora_elegida.bind(nombre))
	boton.pressed.connect(boton.sonidoPresionarBoton)
	boton.mouse_entered.connect(boton.sonidoSeleccionBoton)
	panel.add_child(boton)

func _on_mejora_elegida(nombre: String) -> void:
		# 1. CERRAR CON ANIMACIÓN: En lugar de visible = false, llamamos al script del ColorRect
	await $ColorRect/Panel.cerrar()
	
	# 2. Borramos los botones del nivel actual
	for boton in $ColorRect/Panel.get_children():
		if boton is Button:
			boton.queue_free()
	visible = false

	# 3. Aplicamos la mejora al jugador.
	_jugador.aplicarMejora(nombre)

func _rollMejoras(cantidad: int) -> Array:
	var total: int = 0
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
		while j < MEJORAS.size() and not found:
			cumulative += MEJORAS.values()[j][0]
			if roll < cumulative:
				result = MEJORAS.keys()[j]
				found = true
			j += 1
		resultado.append(result)
		i += 1
	return resultado
