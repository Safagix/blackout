# BLACKOUT
## Game Design Document + Implementation Plan
### Multiplayer Horror | First Person | PS1 Aesthetic | Godot 4.6

---

## ÍNDICE
1. [Visión del Juego](#1-visión-del-juego)
2. [Stack Técnico](#2-stack-técnico)
3. [Assets: Fuentes y Criterios](#3-assets-fuentes-y-criterios)
4. [Arquitectura del Proyecto](#4-arquitectura-del-proyecto)
5. [Cámara en Primera Persona](#5-cámara-en-primera-persona)
6. [Mecánicas Principales](#6-mecánicas-principales)
7. [IA del Monstruo](#7-ia-del-monstruo)
8. [Sistema Multijugador](#8-sistema-multijugador)
9. [Diseño de Niveles](#9-diseño-de-niveles)
10. [UI/HUD](#10-uihud)
11. [Estética PS1](#11-estética-ps1)
12. [Audio](#12-audio)
13. [Progresión y Retención](#13-progresión-y-retención)
14. [Plan de Implementación para OpenCode](#14-plan-de-implementación-para-opencode)
15. [Scope de Demo](#15-scope-de-demo)

---

## 1. VISIÓN DEL JUEGO

**Género:** Horror de supervivencia multijugador cooperativo, primera persona  
**Motor:** Godot 4.6 stable  
**Jugadores:** 2–4 online o LAN  
**Duración de partida:** 15–25 min  
**Plataforma objetivo:** PC (Windows/Linux)  
**Tono de referencia:** Phasmophobia + Lethal Company + Silent Hill (PS1)  

### Premisa
Un barrio completo perdió la luz eléctrica. Algo salió con la oscuridad. Tu grupo tiene una sola noche para completar un conjunto de objetivos antes de que eso los elimine a todos. Tu única herramienta: una cámara desechable que encontraste en el bolsillo. La batería de esa cámara es tu vida.

### Pillars de diseño
| Pilar | Descripción |
|---|---|
| **Tensión constante** | El jugador nunca se siente completamente seguro |
| **Cooperación forzada** | Las misiones requieren coordinación real entre jugadores |
| **Gestión de recursos** | Pilas = oxígeno. Cada flash es una decisión |
| **Rejugabilidad** | Mapa fijo, contenido rotado aleatoriamente cada run |
| **Recompensa emocional** | Sobrevivir se siente como una victoria real |

---

## 2. STACK TÉCNICO

### Motor y versión
- **Godot 4.6 stable** (aprovechando mejoras en física de sonido, ENet multiplayer e importación de assets).
- Renderizador: **Forward+** (para soporte óptimo de luces dinámicas, sombras y niebla volumétrica) o **Compatibility** (para máximo rendimiento retro).
- Scripting: **GDScript** estricto y tipado para lógica de juego.

### Networking
- **ENet** (integrado en Godot 4.6) para LAN/online peer-to-peer con un modelo Host/Cliente.
- Protocolo: **UDP** para sincronización rápida de posiciones y **RPCs confiables** para eventos críticos (muertes, flashes, misiones).

### Herramientas complementarias
| Herramienta | Uso | Costo |
|---|---|---|
| Blender 4.x | Modelado/ajuste de assets | Gratis |
| GIMP / Krita | Retexturas pixeladas 64x64 | Gratis |
| Audacity | Procesado de audio, bitcrusher | Gratis |
| LMMS | Música ambient generativa | Gratis |
| Git + GitHub | Control de versiones | Gratis |
| Godot Multiplayer Debugger | Debugging de red integrado | Gratis (built-in) |

---

## 3. ASSETS: FUENTES Y CRITERIOS

### Regla de oro para assets
Todo asset debe pasar por un **proceso de PS1-ificación** antes de entrar al juego:
1. Reducir textura a máximo 128×128 (preferible 64×64)
2. Reducir paleta de colores (máximo 32 colores por textura)
3. Eliminar normal maps y PBR — solo albedo
4. Exportar como `.png` sin filtro bilineal (Godot 4.6: configurar en propiedades de importación a `Filter: Nearest`)

### Fuentes primarias de assets

#### Horror / Ambiente
- **https://itch.io/game-assets/tag-godot/tag-horror** (filtrar por "PS1 horror", "low poly horror", "horror environment")
- Packs recomendados:
  - `Low Poly Horror Environment Pack` (casas, autos, mobiliario)
  - `PS1 Style Asset Pack`
  - `Horror Props Pack` (puertas, ventanas, objetos interactivos)

#### Personajes / Monstruo
- **Quaternius** (quaternius.com) — packs de personajes low poly de uso libre (CC0), ideales para retexturizar en Krita.
- El monstruo se modifica en Blender: elongar extremidades, oscurecer textura, eliminar rasgos faciales.

#### UI y Fuentes
- Pixel UI packs en Itch.io.
- Fuente tipográfica: **Press Start 2P** (Google Fonts, SIL Open Font License).

---

## 4. ARQUITECTURA DEL PROYECTO

### Estructura de carpetas
```
res://
├── assets/
│   ├── models/
│   │   ├── player/
│   │   ├── monster/
│   │   ├── props/
│   │   └── environment/
│   ├── textures/
│   │   ├── environment/
│   │   └── ui/
│   ├── audio/
│   │   ├── ambient/
│   │   ├── sfx/
│   │   └── music/
│   └── fonts/
├── scenes/
│   ├── core/
│   │   ├── GameManager.tscn       # Autoload - singleton
│   │   ├── NetworkManager.tscn    # Autoload - singleton
│   │   └── AudioManager.tscn     # Autoload - singleton
│   ├── player/
│   │   ├── Player.tscn            # CharacterBody3D + FPS controller
│   │   ├── PlayerCamera.tscn      # Subescena de cámara con flash
│   │   └── PlayerHUD.tscn         # UI local del jugador
│   ├── monster/
│   │   ├── Monster.tscn           # CharacterBody3D + AI
│   │   └── MonsterStates/         # Scripts de estados de IA
│   ├── world/
│   │   ├── Level_Barrio.tscn      # Nivel demo
│   │   ├── chunks/                # Segmentos modulares del mapa
│   │   └── interactables/         # Puertas, radios, fusibles, etc.
│   ├── systems/
│   │   ├── MissionManager.tscn
│   │   ├── BatterySystem.tscn
│   │   ├── DarknessSystem.tscn
│   │   └── PhotoGallery.tscn
│   └── ui/
│       ├── MainMenu.tscn
│       ├── Lobby.tscn
│       ├── HUD.tscn
│       └── EndScreen.tscn
├── scripts/
│   ├── player/
│   │   ├── player_controller.gd
│   │   ├── camera_flash.gd
│   │   ├── player_inventory.gd
│   │   └── player_network.gd
│   ├── monster/
│   │   ├── monster_ai.gd
│   │   ├── state_machine.gd
│   │   └── states/
│   │       ├── state_patrol.gd
│   │       ├── state_alert.gd
│   │       ├── state_hunt.gd
│   │       └── state_hunger.gd
│   ├── systems/
│   │   ├── mission_manager.gd
│   │   ├── battery_system.gd
│   │   ├── darkness_system.gd
│   │   └── noise_system.gd
│   └── world/
│       ├── interactable.gd        # Clase base
│       ├── door.gd
│       ├── radio.gd
│       ├── fuse_box.gd
│       └── battery_pickup.gd
├── shaders/
│   ├── ps1_3d.gdshader            # Vertex wobble + texture snap
│   ├── vhs_postprocess.gdshader   # Post-process: grain, scanlines, 15-bit color
│   ├── flash_effect.gdshader      # Destellos de luz instantánea
│   └── darkness_vignette.gdshader # Oscuridad progresiva en bordes
├── autoloads/
│   ├── GameManager.gd
│   ├── NetworkManager.gd
│   └── AudioManager.gd
└── project.godot
```

### Autoloads (singletons)
```gdscript
# project.godot → [autoload]
GameManager = "*res://autoloads/GameManager.gd"
NetworkManager = "*res://autoloads/NetworkManager.gd"
AudioManager = "*res://autoloads/AudioManager.gd"
```

---

## 5. CÁMARA EN PRIMERA PERSONA

### Configuración del nodo del Jugador
Utilizando el controlador en primera persona ya disponible en `addons/fpc/`:
```
Player (CharacterBody3D)
├── CollisionShape3D          # CapsuleShape3D, height=1.8, radius=0.3
├── Head (Node3D)             # pivot de mirada vertical, Y=1.6
│   ├── Camera3D              # fov=85, near=0.05
│   │   ├── FlashLight        # SpotLight3D — el flash de la cámara
│   │   └── AudioListener3D  # para audio 3D
│   └── CameraAnimationPlayer # bobbing, shake, etc.
└── FootstepAudioPlayer       # AudioStreamPlayer3D para pasos
```

### Parámetros de Movimiento (addons/fpc/character.gd)
- **Caminar**: 3.0 m/s (generación de ruido baja).
- **Correr**: 6.0 m/s (generación de ruido alta, atrae al monstruo).
- **Agacharse**: 1.0 m/s (completamente silencioso).
- **Head Bob frequency**: 2.0 Hz al caminar, 3.5 Hz al correr.

---

## 6. MECÁNICAS PRINCIPALES

### 6.1 Sistema de Flash (camera_flash.gd)
*   **Bucle de control**: `IDLE ➔ CHARGING ➔ READY ➔ FIRING ➔ COOLDOWN ➔ IDLE`
*   **Controles**: 
	*   *Click simple*: Iluminación ambiental instantánea breve.
	*   *Hold (2s)*: Carga el flash del capacitor de la cámara (pitido ascendente). Al soltarlo, produce un haz de luz intenso que ciega en un cono de 60 grados.
*   **Consumo**: Consume 1 carga de la cámara. Cargar el flash requiere pilas.

### 6.2 Sistema de Pilas e Intensidad de Oscuridad
*   **Pilas**: Pickup físico. Tipos de pilas:
	*   *AA común*: +3 cargas.
	*   *Pila 9V*: +8 cargas (carga completa + bonus).
	*   *Pila rota*: Causa fallos temporales en el obturador de la cámara.
*   **Estrés y Muerte en Oscuridad**:
	*   0s - 15s: Vignette leve.
	*   15s - 30s: Vignette intensa, velocidad reducida un 20%, el vertex wobble del mapa aumenta.
	*   30s - 45s: Pantalla casi negra, alucinaciones auditivas (footsteps falsos, estática), la IA del monstruo entra en modo agresivo.
	*   45s+: Muerte instantánea por infarto de estrés.

### 6.3 Sistema de Ruido y Detección
*   Correr, abrir puertas bruscamente o usar la radio genera "ruido" que se propaga mediante raycasts.
*   El monstruo se dirige hacia la última posición de los ruidos detectados, ignorando obstáculos si acumula alto enojo.

### 6.4 Sistema de Misiones (mission_manager.gd)
El juego selecciona 3 misiones aleatorias al inicio de la partida:
1.  **Señal de Emergencia**: Activar 3 transmisores de radio que emiten ruido por 10s.
2.  **Rescate**: Salvar a un NPC con temporizador antes de que lo atrape la criatura.
3.  **Fusibles**: Restaurar fusibles en zonas de oscuridad extrema (requiere 2 jugadores cooperando).
4.  **Fotografía Evidencia**: Capturar fotos de marcas en el suelo o paredes.
5.  **Combustible**: Cargar bidones de gasolina pesados que ralentizan al jugador.

---

## 7. IA DEL MONSTRUO ("El Sin Cara")

### Comportamiento y Estados
*   **Velocidad**: Camina a 3.5 m/s. No puede correr, pero su ritmo constante le permite acorralar a los jugadores.
*   **Estados**:
	*   `PATROL`: Recorre de forma aleatoria los puntos de interés de las casas.
	*   `ALERT`: Se mueve hacia la última posición donde detectó ruido o destellos.
	*   `HUNT`: Persigue activamente al jugador en línea de visión directa.
	*   `HUNGER` (Modo Hambre): Se activa cuando un jugador está en estrés extremo en la oscuridad. Aumenta su velocidad de persecución un 50%.
*   **Enojo Acumulado (`anger_level`)**: Cada vez que recibe un flash cargado, aumenta su nivel de enojo, volviéndose inmune a los aturdimientos leves y aumentando su velocidad.

---

## 8. SISTEMA MULTIJUGADOR

*   **Modelo de Red**: Host-Cliente con `MultiplayerAPI` y nodos `MultiplayerSynchronizer` de Godot 4.6.
*   **Modo Fantasma**: Al morir, los jugadores se convierten en espectros invisibles. Tienen 3 habilidades (cooldown de 60s) para ayudar al grupo:
	1.  *Distracción*: Generar ruidos lejanos para despistar al monstruo.
	2.  *Destello*: Encender una bombilla o lámpara por 5s.
	3.  *Empuje*: Mover un objeto del escenario 2 metros.
*   **Chat de Proximidad**: Audio 3D posicional. Alejarse del grupo corta la voz directa y obliga a usar la radio, la cual atrae al monstruo debido a su estática.

---

## 9. DISEÑO DE NIVELES Y ELEMENTOS

*   **Mapa Demo**: Un barrio de suburbio americano de 150m x 150m jugable.
*   **Casas A-D**: Casas fijas con interiores oscuros explorables. Las pilas y objetivos cambian de lugar proceduralmente usando un seed de sesión al inicio de la run.
*   **Puerta de Escape**: Cerrada con candado digital. Solo se abre cuando el `MissionManager` reporta todas las misiones completadas.

---

## 10. UI/HUD RETRO

*   Diseño limpio usando la fuente tipográfica pixelada **Press Start 2P**.
*   El HUD muestra el número de flashes restantes, estado del fusible de la zona y un indicador analógico de batería.
*   **Galería final**: Al terminar la run, se muestra una mesa con el carrete desarrollado con las capturas de pantalla de la partida.

---

## 11. ESTÉTICA RETRO PS1 (Godot 4.6 Shaders)

Los shaders se guardan en el directorio [shaders/](file:///c:/juego-de-terror-shooter-(copy)/shaders) y se aplican a los materiales correspondientes:

### Shader de Geometría (shaders/ps1_3d.gdshader)
Simula el vertex wobble típico de la consola PSX mediante snap de vértices.

### Shader de Pantalla (shaders/vhs_postprocess.gdshader)
Aplica scanlines, grano analógico, aberración cromática en bordes y posterización de color de 16 bits.

---

## 12. AUDIO DIRECTO

*   Utiliza los addons `raytraced_audio` y `physical_audio_3d` ya incluidos en el proyecto para calcular la atenuación física y oclusión acústica por paredes en tiempo real.
*   Música por capas dinámicas que incrementan su nivel de volumen (decapado) según la distancia al monstruo.

---

## 13. PROGRESIÓN Y RETENCIÓN
*   **XP Grupal**: Desbloquea biografías, audios de lore e información sobre la naturaleza del monstruo al salir con vida de las partidas.
*   **Darkroom (Lobby)**: Un lobby interactivo con estética de cuarto de revelado fotográfico donde los jugadores eligen sus roles y revelan las fotos antes de iniciar la siguiente run.

---

## 14. PLAN DE IMPLEMENTACIÓN PARA OPENCODE (Godot 4.6)

```
Lee toda la carpeta del proyecto Godot antes de hacer cualquier cambio.
Identifica:
  1. Qué escenas existen y su estructura de nodos
  2. Qué scripts están escritos y qué lógica implementan
  3. Qué sistemas faltan según este GDD
  4. Qué existe pero no coincide con la arquitectura definida aquí

No sobreescribas nada sin antes preguntar si hay conflicto.
Implementa en el orden de fases indicado.
Usa GDScript 4.6 tipado.
Sigue la estructura de carpetas definida en la sección 4.
```

---

## 15. SCOPE DE DEMO JUGABLE
*   **Requisito Mínimo**: 1 mapa (Barrio Residencial), 2 jugadores cooperativos sincronizados, el monstruo patrullando y persiguiendo con IA, 3 misiones completables, sistema de pilas funcional y estética visual PS1 completa activa.

*GDD versión 1.1 — BLACKOUT | Actualizado y especificado para Godot 4.6 stable.*
