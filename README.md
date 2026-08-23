# MinecraftDeck

[![CI](https://github.com/AlexGoodD/MinecraftDeck/actions/workflows/ci.yml/badge.svg)](https://github.com/AlexGoodD/MinecraftDeck/actions/workflows/ci.yml)

MinecraftDeck es una interfaz ligera para Steam Deck que permite explorar y ejecutar instancias de Minecraft administradas por Prism Launcher. Está pensada como un intermediario cómodo para seleccionar una instancia con el mando sin navegar primero por la interfaz completa de Prism Launcher.

## Estado

El proyecto es de uso personal y se encuentra en desarrollo. La rama `main` contiene siempre la última versión estable y cada versión publicada se conserva mediante un tag `vX.Y.Z` y una GitHub Release.

Versión actual: `0.1.0`.

## Funcionalidades

- Detecta las instalaciones habituales de Prism Launcher en Linux y Flatpak.
- Ordena y muestra las instancias configuradas en Prism Launcher.
- Lee el nombre, la versión de Minecraft y el loader de cada instancia.
- Utiliza el icono personalizado de la instancia cuando está disponible.
- Permite navegar con teclado, ratón o mando.
- Ejecuta la instancia seleccionada mediante Prism Launcher Flatpak.

## Requisitos

### Para usar la aplicación

- Steam Deck o una distribución Linux x86_64.
- Prism Launcher instalado mediante Flatpak.
- Una o más instancias creadas previamente en Prism Launcher.

MinecraftDeck busca datos en estas rutas:

```text
~/.var/app/org.prismlauncher.PrismLauncher/data/PrismLauncher
~/.local/share/PrismLauncher
```

El lanzamiento se realiza mediante:

```text
/usr/bin/flatpak run org.prismlauncher.PrismLauncher --launch ID_DE_INSTANCIA
```

### Para desarrollar

- Godot `4.7.2` estándar, sin soporte de .NET.
- Git.
- Bash y `zip` para usar todo el flujo de publicación.
- Plantillas de exportación de Godot `4.7.2` para generar el ejecutable.

## Ejecutar desde el editor

1. Clona el repositorio.
2. Abre `project.godot` con Godot `4.7.2`.
3. Ejecuta el proyecto con <kbd>F5</kbd>.

Desde terminal también puedes ejecutar:

```bash
godot --path .
```

En macOS, si Godot no está en el `PATH`, los scripts detectan automáticamente la instalación en `/Applications/Godot.app`.

## Validación y pruebas

Ejecuta todas las verificaciones con:

```bash
./tools/check.sh
```

El comando importa los recursos, valida todos los archivos GDScript y ejecuta el runner de pruebas. Para indicar una instalación concreta de Godot:

```bash
GODOT_BIN=/ruta/al/ejecutable/godot ./tools/check.sh
```

Las pruebas cubren:

- carga de scripts y escenas principales;
- lectura de archivos `instance.cfg`;
- lectura de metadata desde `mmc-pack.json`;
- detección de la carpeta de Prism Launcher;
- orden, nombre, versión, loader e iconos de las instancias;
- valores predeterminados cuando faltan archivos.

Además, antes de publicar una versión se debe comprobar manualmente en Steam Deck:

- navegación horizontal con el mando;
- selección y enfoque de tarjetas;
- lanzamiento de una instancia real;
- regreso al modo juego después de cerrar Minecraft.

## Flujo de ramas

`main` es la única rama permanente y siempre debe estar estable. El trabajo se realiza en ramas cortas:

| Tipo | Uso | Ejemplo |
| --- | --- | --- |
| `feat` | Funcionalidad nueva | `feat/filtros-de-instancias` |
| `fix` | Corrección | `fix/iconos-personalizados` |
| `refactor` | Cambio interno | `refactor/lector-de-prism` |
| `chore` | Mantenimiento | `chore/actualizacion-de-godot` |
| `docs` | Documentación | `docs/instalacion-en-deck` |
| `test` | Pruebas | `test/configuracion-de-instancias` |

Puedes crear una rama validada con:

```bash
./tools/new-branch.sh feat filtros-de-instancias
```

Cada rama se integra a `main` mediante un pull request después de que CI termine correctamente. No se mantiene una rama `develop` ni ramas de versiones antiguas; los tags y las GitHub Releases conservan ese historial.

## Versionado

MinecraftDeck sigue Semantic Versioning:

- PATCH, por ejemplo `0.1.1`: correcciones compatibles.
- MINOR, por ejemplo `0.2.0`: funcionalidad nueva o cambios incompatibles mientras el proyecto esté en `0.x`.
- MAJOR, por ejemplo `1.0.0`: cambios incompatibles después de alcanzar una versión estable.

La versión se almacena en `application/config/version` dentro de `project.godot`. Los cambios destinados a usuarios se registran primero bajo `[Unreleased]` en `CHANGELOG.md`.

## Preparar una versión

Desde un `main` limpio y sincronizado:

```bash
./tools/start-release.sh 0.2.0
```

El script:

1. valida la versión y el estado del repositorio;
2. crea `release/v0.2.0`;
3. actualiza `project.godot`;
4. convierte el contenido de `[Unreleased]` en la entrada de la versión.

Después debes revisar los cambios, completar las pruebas manuales y abrir un pull request hacia `main`.

## Publicar una versión

Cuando el pull request de release ya esté integrado y `main` vuelva a estar limpio y sincronizado:

```bash
./tools/publish-release.sh 0.2.0
```

El script valida, compila el proyecto, crea el tag anotado `v0.2.0` y solicita confirmación antes de publicarlo. El push del tag activa GitHub Actions, que vuelve a validar el proyecto, genera el paquete Linux y crea la GitHub Release automáticamente.

También puedes generar un artefacto local sin publicar:

```bash
./tools/build.sh
```

El archivo resultante se guarda en `dist/MinecraftDeck-vX.Y.Z-linux-x86_64.zip`.

## Estructura del proyecto

```text
assets/       Imágenes e iconos.
components/   Escenas reutilizables de interfaz.
scenes/       Escenas principales.
scripts/      Código GDScript de la aplicación.
tests/        Runner y pruebas automatizadas.
tools/        Automatización local de desarrollo y releases.
```

## Limitaciones conocidas

- El lanzamiento requiere la instalación Flatpak de Prism Launcher.
- Las rutas de Prism Launcher están enfocadas en Linux y Steam Deck.
- La navegación y el lanzamiento real requieren pruebas manuales en el dispositivo.
- Solo existe un preset de exportación para Linux x86_64.
