"""
Script dedicado al movimiento del personaje
"""
# Imports
extends CharacterBody2D

@export var scriptBotones: AsignacionMultiopcion

# Constantes
const VELOCIDAD: float = 150.0
const ProyectilScript = preload("res://Scripts/Proyectil.gd")

# Variables
var direccion
var animacion
var colision
var barraVida: ProgressBar
var disparandoProyectil: bool = false
var cooldown: float = 0.6
var tiempo_ultimo_disparo: float = 0.0
var invencible: bool = false
var vida = 100

func _ready() -> void:
	_aplicarVida()
	_crearBarraVida()

func _aplicarVida() -> void:
	match Acciones.personajeUtilizado:
		"Pyromancer": 
			vida = 60
		"Druid": 
			vida = 140
		_: 
			vida = 100

func _crearBarraVida() -> void:
	barraVida = ProgressBar.new()
	barraVida.max_value = vida
	barraVida.value = vida
	barraVida.size = Vector2(50, 6)
	barraVida.position = Vector2(-25, 20)  # centrada y debajo del personaje
	barraVida.show_percentage = false
	add_child(barraVida)
"""
Esta función se ejecuta cada frame.
De forma predeterminada se llama _process, al ponerle _physics delante se encarga a su vez de gestionar todo el sistema de físicas
mientras que si no lo ponemos no gestionaría dicho sistema siendo ideal para menús u objetos que no formarán parte de dicho sistema, 
de lo contrario lo mejor es ponerlo.

El parámetro que recibe (delta) es la encargada de definir el tiempo entre frames haciendo que, usarla al calcular el movimiento este sea constante 
a diferentes frames por segundo, seria el equivalente al Time.deltaTime de Unity.

El metodo move_and_collide permite usar la velocidad asignada y delta multiplicandolos para que el movimiento sea constante independientemente de los fps del equipo,
además devuelve la colision, la cual se puede guardar en una variable y usarla posteriormente 
"""
func _physics_process(delta: float) -> void:
	comprobarMovimiento()
	comprobarProyectil(delta)
	realizarMovimiento()
	
	colision = move_and_collide(velocity * delta)
	
	comprobarColision()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			disparandoProyectil = true
			tiempo_ultimo_disparo = cooldown


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			disparandoProyectil = false

"""
El método comprobarColision comprueba la colision guardada anteriormente guardando la colision o un valor nulo.
Este método comprueba si hay colision o no para realizar una acción o no hacer nada.
"""
func comprobarColision() -> void:
	if colision:
		print("El personaje se ha chocado")

"""
La función comprobarMov recoge la pulsación de las teclas de movimiento, en caso de no pulsarse ninguna
el valor sera nulo y el personaje no se moverá, de lo contrario recogerá el valor pulsado guardandolo en la variable asignada.
"""
func comprobarMovimiento() -> void:
	direccion = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

func comprobarProyectil(delta: float) -> void:
	if disparandoProyectil:
		tiempo_ultimo_disparo += delta
		if tiempo_ultimo_disparo >= cooldown:
			tiempo_ultimo_disparo = 0.0
			dispararProyectil()

"""
Realiza el movimiento del personaje, tanto izquierda a derecha como arriba y abajo.
Una vez obtenida la dirección se puede comprobar si es true o false. En caso de true se le aplica
movimiento al personaje, de lo contrario se quedará quieto y llamará al método para realizar la animación
correspondiente pasando por parámetro el nombre de la animación en cuestión.
"""
func realizarMovimiento() -> void:
	if(direccion):
		velocity = direccion * VELOCIDAD
		animacion = "Movimiento_" + Acciones.personajeUtilizado
	else:
		velocity = direccion
		animacion = "Quieto_" + Acciones.personajeUtilizado
	
	animacionYDireccionSprite()

"""
La funcion cambiarDireccionSprite permite realizar el cambio de direccion del sprite acorde a la direccion hacia donde se desea mover
el personaje. Comprobando la direccion X si es mayor o menor a 0 habilitamos o deshabilitamos el volteo del sprite así, dependiendo del 
lado al que se esté moviendo aplicará la animación correspondiente con la direccion correcta del sprite.
"""
func animacionYDireccionSprite() -> void:
	if direccion.x < 0:
		$AnimatedSprite2D.flip_h = true
	elif direccion.x > 0:
		$AnimatedSprite2D.flip_h = false
	
	$AnimatedSprite2D.play(animacion)

func dispararProyectil() -> void:
	var proyectil = Area2D.new()
	proyectil.set_script(ProyectilScript)

	var pos_raton = get_global_mouse_position()
	proyectil.global_position = global_position
	proyectil.direccion = (pos_raton - global_position).normalized()
	proyectil.global_position = global_position + Vector2(0, -25)
	get_tree().root.add_child(proyectil)

func recibirDanho(danho: int) -> void:
	if !invencible:
		vida = max(vida - danho, 0) # Devuelve la resta de la vida con el daño en caso de ser mayor y si no devuelve cero para mantener el valor
		barraVida.value = vida
		if vida <= 0:
			scriptBotones.salirGuardando()
		else:
			_animacionDanho()

func _animacionDanho() -> void:
	invencible = true
	var timer = get_tree().create_timer(0.8)
	timer.timeout.connect(func(): invencible = false)
	
	var tween = create_tween().set_loops()
	tween.tween_property(self, "modulate", Color(1, 0, 0), 0.1)
	tween.tween_property(self, "modulate", Color(1, 1, 1), 0.1)
	
	await timer.timeout
	tween.kill()
