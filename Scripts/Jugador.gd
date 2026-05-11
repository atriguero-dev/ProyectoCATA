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
var barraExperiencia: ProgressBar
var disparandoProyectil: bool = false
var cooldownDisparo: float = 0.6
var tiempo_ultimo_disparo: float = 0.0
var invencible: bool = false
var vida: int
var puntuacion: int = 0
var _cooldown_colision: float = 0.0

var experienciaNecesitada: int = 75
var experienciaActual: int = 0
var experienciaSobrante: int = 0
var nivel: int = 1
var _nivelesPendientes: int = 0

var cooldownRecompensa: float = 0.01
var _tiempoRecompensa: float = 0.0

var vidaMaxima: int = 100
var multiplicadorDanho: float = 1.0
var velocidad: float = VELOCIDAD
var velocidadDisparo: float = cooldownDisparo
var ataque: int

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	get_parent().get_node("Interfaz/Panel/Puntuacion").text = "%d puntos" % puntuacion
	get_parent().get_node("Interfaz/Panel/Nivel").text = "Lv. %d" % nivel
	_aplicarVida()
	_crearBarraVida()
	_crearBarraExperiencia()
	_crearAreaProteccion()

func _aplicarVida() -> void:
	match Acciones.personajeUtilizado:
		"Pyromancer": 
			vidaMaxima = 50
		"Druid": 
			vidaMaxima = 140
		_: 
			vidaMaxima = 100
	
	vida = vidaMaxima

func _crearAreaProteccion() -> void:
	var lado := maxf(get_viewport().get_visible_rect().size.x, get_viewport().get_visible_rect().size.y)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(lado, lado)

	var collision := CollisionShape2D.new()
	collision.shape = shape

	var area := Area2D.new()
	area.name = "SpawnArea"
	area.add_child(collision)
	add_child(area)

func _crearBarraExperiencia() -> void:
	barraExperiencia = ProgressBar.new()
	barraExperiencia.max_value = experienciaNecesitada
	barraExperiencia.value = experienciaActual
	barraExperiencia.custom_minimum_size = Vector2(40, 3)
	barraExperiencia.set_deferred("size", Vector2(40, 3))
	barraExperiencia.position = Vector2(-20, 35)  # Un poco más abajo que la de vida
	barraExperiencia.show_percentage = false
	barraExperiencia.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.2, 0.2, 0.2)
	fondo.corner_radius_top_left = 2
	fondo.corner_radius_top_right = 2
	fondo.corner_radius_bottom_left = 2
	fondo.corner_radius_bottom_right = 2

	var estiloExp := StyleBoxFlat.new()
	estiloExp.bg_color = Color(0.699, 0.654, 0.0, 1.0)  # Azul para experiencia
	estiloExp.corner_radius_top_left = 2
	estiloExp.corner_radius_top_right = 2
	estiloExp.corner_radius_bottom_left = 2
	estiloExp.corner_radius_bottom_right = 2

	barraExperiencia.add_theme_stylebox_override("background", fondo)
	barraExperiencia.add_theme_stylebox_override("fill", estiloExp)
	add_child(barraExperiencia)

func _crearBarraVida() -> void:
	barraVida = ProgressBar.new()
	barraVida.max_value = vida
	barraVida.value = vida
	barraVida.custom_minimum_size = Vector2(40, 3)
	barraVida.set_deferred("size", Vector2(40, 3))
	barraVida.position = Vector2(-20, 30)
	barraVida.show_percentage = false
	barraVida.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.2, 0.2, 0.2)
	fondo.corner_radius_top_left = 2
	fondo.corner_radius_top_right = 2
	fondo.corner_radius_bottom_left = 2
	fondo.corner_radius_bottom_right = 2

	var _estiloVida = StyleBoxFlat.new()
	_estiloVida.bg_color = Color.GREEN
	_estiloVida.corner_radius_top_left = 2
	_estiloVida.corner_radius_top_right = 2
	_estiloVida.corner_radius_bottom_left = 2
	_estiloVida.corner_radius_bottom_right = 2

	barraVida.add_theme_stylebox_override("background", fondo)
	barraVida.add_theme_stylebox_override("fill", _estiloVida)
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
	if !Acciones.personajeMuerto:
		
		if _tiempoRecompensa > 0.0:
			_tiempoRecompensa -= delta
		
		comprobarMovimiento()
		comprobarProyectil(delta)
		realizarMovimiento()
		
		colision = move_and_collide(velocity * delta)
		
		comprobarColision(delta)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			disparandoProyectil = true
			tiempo_ultimo_disparo = cooldownDisparo


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			disparandoProyectil = false

"""
El método comprobarColision comprueba la colision guardada anteriormente guardando la colision o un valor nulo.
Este método comprueba si hay colision o no para realizar una acción o no hacer nada.
"""
func comprobarColision(delta) -> void:
	
	if _cooldown_colision > 0.0:
		_cooldown_colision -= delta
	if colision:
		if _cooldown_colision <= 0.0:
			Acciones.aplicarEfecto(Acciones.EFECTOS.get("ColisionPersonaje"))
			_cooldown_colision = 1.0
	else:
		_cooldown_colision = 0.0
"""
La función comprobarMov recoge la pulsación de las teclas de movimiento, en caso de no pulsarse ninguna
el valor sera nulo y el personaje no se moverá, de lo contrario recogerá el valor pulsado guardandolo en la variable asignada.
"""
func comprobarMovimiento() -> void:
	direccion = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

func comprobarProyectil(delta: float) -> void:
	if disparandoProyectil:
		tiempo_ultimo_disparo += delta
		if tiempo_ultimo_disparo >= velocidadDisparo:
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
		velocity = direccion * min(velocidad, 250)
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
	proyectil.global_position = global_position + Vector2(0, 0)
	get_tree().current_scene.add_child(proyectil)

func recibirDanho(danho: int) -> void:
	if !invencible:
		vida = max(vida - danho, 0) # Devuelve la resta de la vida con el daño en caso de ser mayor y si no devuelve cero para mantener el valor
		Acciones.aplicarEfecto(Acciones.EFECTOS.get("RecibirDanho"))
		barraVida.value = vida
		if vida <= 0:
			_muertePersonaje()
		else:
			_animacionDanho()
func recibirCura(cura: int) -> void:
	vida = min(vida + cura, vidaMaxima)
	barraVida.value = vida

func _muertePersonaje() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Acciones.personajeMuerto = true
	var botonPausa = owner.find_child("BotonPausa", true, false)
	botonPausa.disabled = true
	Acciones.juegoPausado()
	Acciones.aplicarEfecto(Acciones.EFECTOS.get("SonidoMuerte"))
	await get_tree().create_timer(1.0).timeout
	
	Acciones._recogerDatosPartida()
	var d : Dictionary = Acciones.datosPartidaGuardado
	
	if d.has("jugador") and d.has("partida"):
		var j: Dictionary = d["jugador"]
		var p: Dictionary = d["partida"]
		var segundos_totales: int = int(float(p["tiempo"]))
		var horas: int = int(float(segundos_totales) / 3600)
		var minutos: int = int(float(segundos_totales) / 60) % 60
		var segs: int = segundos_totales % 60
		var duracion := "%02d:%02d:%02d" % [horas, minutos, segs]
		
		Dao.insertarPartidaFinalizada(j["nombreJugador"], j["personajeUtilizado"], j["puntuacion"], duracion)
	
	Acciones.aplicarEfecto(Acciones.EFECTOS.get("EfectoMuerte"))
	barraVida.visible = false
	barraExperiencia.visible = false
	scale = Vector2(0.2, 0.2)
	$AnimatedSprite2D.play("AnimacionMuerte")
	Acciones.borrarArchivoPartida()
	await $AnimatedSprite2D.animation_finished
	scriptBotones.salirSinGuardar()
	Acciones.juegoPausado()

func _animacionDanho() -> void:
	invencible = true
	var timer = get_tree().create_timer(0.8, false)
	timer.timeout.connect(func(): invencible = false)
	
	var tween = create_tween().set_loops()
	tween.set_process_mode(Tween.TWEEN_PROCESS_IDLE)
	tween.tween_property(self, "modulate", Color(1, 0, 0), 0.1)
	tween.tween_property(self, "modulate", Color(1, 1, 1), 0.1)
	
	await timer.timeout
	tween.kill()

func recibirExperiencia(experiencia: int) -> void:
	experienciaActual += experiencia
	puntuacion += experiencia
	get_parent().get_node("Interfaz/Panel/Puntuacion").text = "%d puntos" % puntuacion
	while experienciaActual >= experienciaNecesitada:
		nivel += 1
		experienciaActual -= experienciaNecesitada
		experienciaNecesitada = int(experienciaNecesitada * 1.15)
		barraExperiencia.max_value = experienciaNecesitada
		_nivelesPendientes += 1
	barraExperiencia.value = experienciaActual
	get_parent().get_node("Interfaz/Panel/Nivel").text = "Lv. %d" % nivel
	_comprobarExperienciaPendiente()

func _comprobarExperienciaPendiente():
	if _nivelesPendientes > 0:
		_nivelesPendientes -= 1
		_mostrarMenuMejoras()
		get_tree().paused = true
	else:
		Acciones.eligiendoRecompensa = false
		if get_tree().paused:
			Acciones.juegoPausado()
			_reanudarDisparo()

func _mostrarMenuMejoras() -> void:
	var menu := get_parent().get_node("MenuMejora")
	menu.visible = true
	menu.get_node("ColorRect/Panel").abrir()
	menu._construirMenu()
	Acciones.eligiendoRecompensa = true

func aplicarMejora(nombre: String) -> void:
	match nombre:
		"Mas Ataque":
			ataque += 3
		"Mas Vida":
			vidaMaxima += 10
			vida = min(vida + 10, vidaMaxima)
			barraVida.max_value = vidaMaxima
			barraVida.value = vida
		"Recuperacion Vida":
			recibirCura(20)
		"Multiplicador Daño":
			multiplicadorDanho += 0.33
		"Velocidad":
			velocidad = min(velocidad + 15, 250.0)
		"Velocidad Disparo":
			velocidadDisparo = max(velocidadDisparo - 0.05, 0.01)
	
	_comprobarExperienciaPendiente()

func _reanudarDisparo() -> void:
	disparandoProyectil = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
