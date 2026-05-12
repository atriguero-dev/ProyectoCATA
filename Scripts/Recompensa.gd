class_name Recompensa
extends Area2D

# --- Constantes y Variables ---
const MONEDAS: Dictionary = {
	"": [0, 5],
	"Cobre": [10, 55],
	"Plata": [30, 25],
	"Platino": [70, 10],
	"Oro":   [90, 5]
}

var _tipo: String
var _sprite: AnimatedSprite2D
var aumentoRecompensa: float = 1.0


# --- Ciclo de Vida ---

"""
Esta función se ejecuta al instanciar el nodo en la escena.
Comprueba si a la recompensa ya se le asignó un tipo (por ejemplo, al cargar una partida).
Si no tiene tipo definido, tira los dados para generarlo de forma aleatoria. Dependiendo del resultado se inicializa o se destruye.
"""
func _ready() -> void:
	# Si está vacío, significa que es un drop natural, así que tiramos los dados.
	if _tipo == null or _tipo == "":
		_tipo = _rollTipo()
		
	if _tipo != "":
		_preajusteRecompensa()
		_generarMoneda()
	else:
		queue_free()


# --- Inicialización y Configuración ---

"""
Prepara el nodo para interactuar correctamente con el mundo físico y las mecánicas del juego.
Establece que el nodo debe pausarse cuando el juego se pausa, configura las capas de colisión 
para detectar al jugador y lo añade al grupo global "Recompensa".
"""
func _preajusteRecompensa() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = 0
	collision_layer = 3
	collision_mask = 1
	add_to_group("Recompensa")

"""
Crea y añade dinámicamente los nodos hijos necesarios (forma de colisión y sprite) 
para que la moneda exista y sea visible en el juego, configurando su aspecto según la rareza.
"""
func _generarMoneda() -> void:
	var colision := CollisionShape2D.new()
	var forma := CircleShape2D.new()
	forma.radius = 8
	colision.shape = forma
	add_child(colision)

	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = load("res://Imagenes/Sprites/Recompensas/AnimacionRecompensa.tres")
	_sprite.play("Recompensa_" + _tipo)
	scale = Vector2(1.5, 1.5)
	
	# Asegura que el pixel art mantenga sus bordes nítidos al escalar el nodo
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)

	body_entered.connect(_on_body_entered)
	_iniciarTemporizador()


# --- Mecánicas de Tiempo y Visuales ---

"""
Programa la autodestrucción temporal de la moneda para evitar que el mapa se sature indefinidamente.
Calcula los tiempos y crea temporizadores (Timers de un solo uso en el árbol) para los eventos.
"""
func _iniciarTemporizador() -> void:
	var tiempoTotal: float = 25.0
	var tiempoAviso: float = 5.0

	# Llama a la función de parpadeo exactamente 5 segundos antes de que termine el tiempo total
	get_tree().create_timer(tiempoTotal - tiempoAviso, false).timeout.connect(_iniciarParpadeo)
	
	# Llama a queue_free para destruir el nodo cuando se agota el tiempo
	get_tree().create_timer(tiempoTotal, false).timeout.connect(queue_free)

"""
Aplica un efecto visual de advertencia al jugador animando la transparencia (canal alfa) del objeto.
Utiliza un Tween en bucle para alternar constantemente entre opaco y transparente cada 0.2 segundos.
"""
func _iniciarParpadeo() -> void:
	var tween = create_tween().set_loops()
	tween.tween_property(self, "modulate", Color(modulate.r, modulate.g, modulate.b, 0.0), 0.2)
	tween.tween_property(self, "modulate", Color(modulate.r, modulate.g, modulate.b, 1.0), 0.2)


# --- Interacciones y Colisiones ---

"""
Se dispara automáticamente cuando un cuerpo físico atraviesa el área de detección de la moneda.
Comprueba que quien colisiona es el jugador, revisa sus temporizadores internos y le otorga la recompensa.
"""
func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Jugador"):
		if body._tiempoRecompensa <= 0.0:
			if body.has_method("recibirExperiencia"):
				# Otorga la experiencia base multiplicada por los aumentos del jugador en la partida
				body.recibirExperiencia(MONEDAS[_tipo][0] * aumentoRecompensa)
				
				Acciones.aplicarEfecto(Acciones.EFECTOS.get("RecogerMoneda"))
				
				# Reinicia el cooldown de recogida del jugador para evitar bugs de recolección múltiple simultánea
				body._tiempoRecompensa = body.cooldownRecompensa
				queue_free()


# --- Otras funciones ---

"""
Función estática (puede llamarse sin instanciar la clase) que elige la rareza de la moneda usando 
un sistema de pesos (probabilidades). Devuelve el string ("Cobre", "Plata", etc.) correspondiente.
"""
static func _rollTipo() -> String:
	var total: int = 0
	
	# Suma las probabilidades de todos los elementos del diccionario (el índice [1] de los arrays)
	for datos in MONEDAS.values():
		total += datos[1]
		
	var roll: float = randf() * total
	var cumulative: int = 0
	var result: String = MONEDAS.keys()[0]
	var found: bool = false
	var i: int = 0
	
	# Acumula las probabilidades hasta alcanzar el número aleatorio generado
	while i < MONEDAS.size() and not found:
		cumulative += MONEDAS.values()[i][1]
		if roll < cumulative:
			result = MONEDAS.keys()[i]
			found = true
		i += 1
		
	return result
