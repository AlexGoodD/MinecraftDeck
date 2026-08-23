# AGENTS.md

Este es un proyecto de Godot 4.7 escrito principalmente en GDScript. Conserva la compatibilidad con la versión indicada en `project.godot` y consulta la documentación oficial de Godot cuando exista alguna duda sobre el motor o sus APIs.

## Reglas y recomendaciones

- No edites archivos dentro de `.godot/`; son cachés y datos generados por el editor.
- Conserva en Git `project.godot`, las escenas `.tscn`, los recursos del proyecto, `export_presets.cfg` y los archivos `.uid` generados por Godot.
- Evita comentarios en el código salvo que sean necesarios para explicar una decisión o comportamiento que no resulte evidente.
- No uses abreviaciones ni nombres de una sola letra. Usa nombres completos y descriptivos para variables, funciones, señales y nodos.
- Usa tipado estático en GDScript cuando sea posible.
- Mantén el estilo existente: indentación con tabulaciones, nombres de funciones y variables en `snake_case`, clases en `PascalCase` y constantes en `CONSTANT_CASE`.
- Evita editar manualmente archivos de escenas o recursos si el cambio puede realizarse de forma más segura desde el editor de Godot.
- Antes de finalizar un cambio, ejecuta `./tools/check.sh` y comprueba que no existan errores de análisis, recursos faltantes, referencias rotas ni pruebas fallidas.
- Añade bajo `[Unreleased]` en `CHANGELOG.md` cualquier cambio observable para los usuarios.
- Mantén `main` estable. Realiza el trabajo en una rama corta y abre un pull request antes de integrarlo.
- Modifica la versión únicamente durante la preparación de un release con `./tools/start-release.sh`.

## Commits

Crea siempre commits pequeños y granulares. Separa los cambios independientes en commits enfocados y nunca agrupes cambios sin relación.

Sigue el formato Conventional Commits con asunto y cuerpo descriptivo solo cuando sea estrictamente necesario.

Formato:

```text
<tipo>: <asunto corto en tiempo pasado>

[BREAKING CHANGE: <descripción si aplica>]
```

Tipos permitidos:

| Tipo | Cuándo usarlo |
| --- | --- |
| `feat` | Nueva funcionalidad |
| `fix` | Corrección de un error |
| `refactor` | Cambio de código sin funcionalidad nueva ni corrección |
| `chore` | Mantenimiento, configuración o herramientas |
| `docs` | Solo documentación |
| `test` | Añadir o corregir pruebas |
| `style` | Formato sin cambios de comportamiento |
| `perf` | Mejora de rendimiento |
| `build` | Cambios en exportación o proceso de compilación |
| `ci` | Cambios en integración o despliegue continuo |
| `revert` | Reversión de un cambio anterior |

Reglas clave:

- Escribe el mensaje en español.
- Escribe el asunto en minúsculas, en tiempo pasado (`se agregó`, `se corrigió`, `se actualizó`) y con punto final.
- Limita el asunto a 72 caracteres.
- Separa el asunto y el cuerpo con una línea en blanco.
- Describe el resultado del cambio y evita enumerar archivos.
- Usa `BREAKING CHANGE:` en el pie cuando el cambio rompa compatibilidad.
- Revisa `git diff --staged` antes de crear el commit y confirma que no incluya cachés, credenciales, binarios generados ni cambios ajenos.
- No modifiques, reordenes ni descartes cambios existentes del usuario para preparar un commit.
- No agregues trailers `Co-authored-by` ni atribuyas a Codex como coautor.
- No hagas `push`, no crees un pull request ni alteres el historial sin autorización explícita del usuario.

Ejemplos:

```text
feat: se agregó la selección de instancias de minecraft.
```

```text
fix: se corrigió la detección de prism launcher.
```

Relación con SemVer:

- `fix` implica un incremento PATCH.
- `feat` implica un incremento MINOR.
- `BREAKING CHANGE` implica un incremento MAJOR.

## Ramas y pull requests

Al recibir una descripción de cambios, sugiere el nombre de la rama y el título del pull request siguiendo Conventional Commits.

- Ramas: `tipo/descripcion-breve-con-guiones`, todo en minúsculas.
- Pull requests: `tipo(contexto): Descripción clara en pasado o presente`.
- Usa como contexto una parte concreta del proyecto, por ejemplo `launcher`, `instancias`, `interfaz`, `exportacion` o `configuracion`.

Cuando el usuario pida únicamente una sugerencia, responde exactamente con estas dos líneas y sin explicaciones:

```text
Rama: [tipo]/[descripcion]
PR: [tipo]([contexto]): [Descripción]
```

- Escribe el pull request en español.
- Redacta su descripción como una lista simple de los cambios generales realizados, sin títulos y sin enfocarte en los commits individuales.
- Si están disponibles, agrega la etiqueta `ready-for-review`, solicita revisión a `CAM-UANL` y asigna el pull request a `@alexgoodd`.
- Antes de publicar o actualizar un pull request, presenta todos sus detalles y espera la aprobación explícita del usuario.
