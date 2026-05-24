extends Area2D

# --- Constantes y Variables ---
var velocidad: float = 600.0
var direccion: Vector2 = Vector2.ZERO
var danho: int = 0
var tipoProyectil: String = ""
var _sprite: AnimatedSprite2D
var _impactado: bool = false


# --- Ciclo de Vida ---

"""
Esta función se ejecuta al instanciar el proyectil en la escena.
Delega todo el proceso de creación en tres pasos estructurados: 
preajuste de propiedades, generación visual/física y postajuste de orientación.
"""
func _ready() -> void:
	_preajusteProyectil()
	_generarProyectil()
	_postajusteProyectil()

"""
Esta función se ejecuta de forma constante y sincronizada con el motor de físicas.
Se utiliza para calcular la traslación del proyectil de forma suave en cada frame.
El parámetro (delta) se multiplica para que la velocidad de viaje sea consistente 
independientemente de los FPS a los que se ejecute el juego.
"""
func _physics_process(delta: float) -> void:
	position += direccion * velocidad * delta


# --- Inicialización y Configuración ---

"""
Configura las propiedades base del nodo antes de generar sus hijos.
Activa el monitoreo de áreas, asegura que se pause correctamente con el juego y 
establece la máscara de colisiones para que solo detecte enemigos (Capa 2).
"""
func _preajusteProyectil() -> void:
	monitoring = true
	process_mode = Node.PROCESS_MODE_PAUSABLE
	collision_layer = 0
	collision_mask = 2

"""
Crea y añade dinámicamente el sprite animado y el área de colisión del proyectil.
Calcula matemáticamente el tamaño de la caja de colisión basándose en las 
dimensiones reales de la textura que se va a mostrar.
"""
func _generarProyectil() -> void:
	var colision := CollisionShape2D.new()
	var forma := CircleShape2D.new()
	scale = Vector2(2, 2)
	colision.shape = forma
	
	# Desactivamos la colisión temporalmente para evitar impactos falsos durante la creación
	colision.disabled = true
	add_child(colision)
	
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = _obtener_frames()
	_sprite.play(tipoProyectil)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)
	
	# Espera exactamente un frame de físicas para que el motor cargue el sprite y 
	# podamos extraer el tamaño real de su textura sin que dé error.
	await get_tree().physics_frame
	
	var textura := _sprite.sprite_frames.get_frame_texture(_sprite.animation, 0)
	
	# Ajusta el radio de colisión usando el ancho de la textura escalada
	forma.radius = textura.get_size().x / 2.5
	colision.disabled = false

"""
Ajusta la rotación y orientación del proyectil una vez ha sido generado.
También conecta la señal de impacto y arranca el temporizador de autodestrucción 
para evitar fugas de memoria si el proyectil sale del mapa.
"""
func _postajusteProyectil() -> void:
	# Rota el nodo entero hacia el ángulo en radianes de la dirección de disparo
	rotation = direccion.angle()
	
	# Voltea el sprite verticalmente si se dispara hacia la izquierda para que no se vea boca abajo
	_sprite.flip_v = direccion.x < 0
	
	body_entered.connect(_on_body_entered)
	
	# Programa la destrucción (queue_free) del proyectil a los 2 segundos exactos
	get_tree().create_timer(2.0, false).timeout.connect(queue_free)


# --- Lógica de Atributos y Visuales ---

"""
Verifica qué clase de personaje está utilizando el jugador para asignar el daño, 
la animación y los efectos de sonido correspondientes al hechizo.
Devuelve el recurso SpriteFrames cargado para aplicárselo al proyectil.
"""
func _obtener_frames() -> SpriteFrames:
	match Acciones.personajeUtilizado:
		"Piromante":
			_aplicarValores(12, "Proyectil_Fuego")
			Acciones.aplicarEfecto(Acciones.EFECTOS.get("HechizoFuego"))
		"Druida":
			_aplicarValores(5, "Proyectil_Viento")
			Acciones.aplicarEfecto(Acciones.EFECTOS.get("HechizoViento"))
		_:
			_aplicarValores(10, "Proyectil_Normal")
			Acciones.aplicarEfecto(Acciones.EFECTOS.get("HechizoNormal"))
			
	return load("res://Imagenes/Sprites/AnimacionProyectiles/AnimacionProyectil.tres")

"""
Suma el daño base de la habilidad con el daño actual de las estadísticas del jugador
y establece el nombre de la animación que deberá reproducir el sprite.
"""
func _aplicarValores(valor: int, proyectil: String) -> void:
	# Busca al jugador activo en la escena actual usando su grupo
	var jugador = get_tree().get_nodes_in_group("Jugador")[0]
	danho = valor + jugador.ataque
	tipoProyectil = proyectil


# --- Interacciones y Colisiones ---

"""
Se ejecuta automáticamente cuando un nodo entra en el área del proyectil.
Filtra para asegurar que el objeto impactado es un enemigo, previene impactos 
múltiples simultáneos y le aplica la fórmula de daño final antes de destruirse.
"""
func _on_body_entered(body: Node) -> void:
	# Se verifica `not _impactado` para evitar que un solo proyectil golpee a dos enemigos apilados
	if body.is_in_group("Enemigo") and not _impactado:
		_impactado = true
		
		if body.has_method("recibirDanho"):
			var jugador = get_tree().get_nodes_in_group("Jugador")[0]
			
			# Multiplica el daño base del proyectil por el multiplicador de la partida/jugador
			var danhoFinal: int = int(danho * jugador.multiplicadorDanho)
			body.recibirDanho(danhoFinal)
			
		queue_free()
