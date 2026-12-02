# Proyecto C.A.T.A. 🕹️

**Proyecto C.A.T.A.** es un videojuego de acción en dos dimensiones perteneciente al género *roguelike / bullet heaven*, desarrollado como proyecto de fin de grado. El núcleo de la jugabilidad desafía al jugador a sobrevivir a oleadas masivas y dinámicas de enemigos cuyo nivel de dificultad y atributos escalan de forma proporcional al tiempo de partida.

El proyecto destaca por incorporar mecánicas avanzadas de progresión, adaptación gráfica automatizada al hardware y estrictas medidas de seguridad en la persistencia de datos locales.

---

## 🚀 Características Destacadas

### 🎮 Mecánicas de Juego y Progresión
* **Sistema de Selección de Personajes:** Dispone de 3 Personajes jugables con atributos de daño y vida diferenciados. El sistema cuenta con lógica de bloqueo/desbloqueo basado en el avance de la partida.
* **Mecánica de Disparo Híbrida:** Sistema de combate reactivo basado en el control de ratón. Diseñado con el fin de mantener al jugador activo durante la partida es posible hacer muchos clics seguidos o mantener pulsado, a gusto del consumidor, cabe recalcar que, en la mayoría de los casos al inicio de la partida, será necesario clicar mucho, sin embargo es posible mantener pulsado de forma viable mediante la adquisición de mejoras específicas dentro de dicha partida.

### 🔒 Seguridad, Criptografía y Persistencia
* **Persistencia Segura con SQLite:** Toda la información estructural del juego se gestiona localmente a través de una base de datos SQLite protegida mediante un sistema de cifrado.
* **Sistema Anti-Tamper / Validación de Integridad:** Los archivos de configuración de usuario y las partidas guardadas, en formato JSON, ejecutan un protocolo automático de verificación. En caso de detectarse cualquier alteración maliciosa, inyección de código o modificación externa del archivo, el sistema invalida los datos corruptos, ejecuta una purga de seguridad y regenera un archivo limpio desde cero para garantizar la legitimidad de la sesión.
Esto mismo se aplica para la base de datos.

### 🖥️ Adaptación Gráfica Dinámica
* **Lógica de Pantalla Completa Automatizada:** El motor analiza al iniciar la resolución nativa del monitor del usuario. Si coincide exactamente con la resolución de renderizado base del software, se inicializa automáticamente en modo pantalla completa nativo, de lo contrario, optimiza la ejecución en modo ventana.

---

## 🛠️ Stack Tecnológico
* **Motor Gráfico:** Godot Engine (v4.6)
* **Lenguaje de Programación:** GDScript
* **Base de Datos:** SQLite
* **Control de Versiones:** GitHub -> GitLab
(Repositorio de GitHub trasladado a GitLab, seguirá existiendo en GitHub pero no será mantenido ni proporcionado para su visibilidad)

---

## 🎓 Carácter Académico y Propiedad Intelectual (Disclaimer)
Este software ha sido desarrollado con fines puramente didácticos como Proyecto Final para el Ciclo Formativo de Grado Superior en **Desarrollo de Aplicaciones Multiplataforma (DAM)** en el **I.E.S. Cristóbal de Monroy** (Curso 25/26), por Alejandro Castro Rubio y Adrián Triguero Ojeda.

### ⚖️ Declaración de Cumplimiento de Derechos de Autor:
Con el objetivo de garantizar el estricto cumplimiento de las normativas de propiedad intelectual y distanciarse de cualquier infracción de copyright:
1. **Recursos Visuales y Sonoros:** Todos los elementos artísticos (sprites, texturas, vídeos) y recursos de audio (música, efectos de sonido) utilizados en este proyecto provienen de fuentes de autoría propia o de repositorios con licencias de uso libre (como Creative Commons CC0, licencias MIT o dominio público), libres de regalías (*royalty-free*).
2. **Mecánicas e Inspiración:** Aunque el juego se inspira conceptualmente en las dinámicas populares de supervivencia del género, toda la lógica de programación, algoritmos de colisión, estructuras de bases de datos y código fuente han sido escritos e implementados desde cero de forma independiente por los autores.

Este proyecto se presenta públicamente de forma gratuita, sin fines de lucro, pasarelas de pago ni monetización de ningún tipo, sirviendo exclusivamente como demostración técnica.

---

## 🔧 Nota sobre la instalación:
Una vez descargada la versión para su sistema es recomendable extraer el contenido dentro de una carpeta ya que se creará una carpeta al iniciar el juego con los datos de la configuración, base de datos, etc.

---

## 📌 Nota sobre el estado del proyecto:
Al tratarse de un **desarrollo enfocado exclusivamente a fines educativos**, este repositorio se encuentra actualmente en estado de **archivo permanente y "congelado"**. Es posible que se detecten *bugs* menores o fallos de optimización según el hardware, pero **el software se considera concluido y no recibirá actualizaciones, parches ni soporte técnico posterior**.