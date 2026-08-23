#!/usr/bin/env bash

set -Eeuo pipefail

repository_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
project_file="${repository_root}/project.godot"
version="$(sed -n 's/^config\/version="\([^"]*\)"/\1/p' "${project_file}")"

if [[ ! "${version}" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
	printf 'La versión de project.godot no cumple Semantic Versioning: %s\n' "${version}" >&2
	exit 1
fi

"${repository_root}/tools/check.sh"

if [[ -n "${GODOT_BIN:-}" && -x "${GODOT_BIN}" ]]; then
	godot_binary="${GODOT_BIN}"
elif command -v godot >/dev/null 2>&1; then
	godot_binary="$(command -v godot)"
elif command -v godot4 >/dev/null 2>&1; then
	godot_binary="$(command -v godot4)"
elif [[ -x "/Applications/Godot.app/Contents/MacOS/Godot" ]]; then
	godot_binary="/Applications/Godot.app/Contents/MacOS/Godot"
else
	printf 'No se encontró Godot. Define GODOT_BIN con la ruta al ejecutable.\n' >&2
	exit 1
fi

distribution_directory="${repository_root}/dist"
build_directory="${distribution_directory}/linux-x86_64"
artifact_path="${distribution_directory}/MinecraftDeck-v${version}-linux-x86_64.zip"

if [[ "${build_directory}" != "${repository_root}/dist/linux-x86_64" ]]; then
	printf 'Se rechazó una ruta de compilación insegura.\n' >&2
	exit 1
fi

rm -rf "${build_directory}"
mkdir -p "${build_directory}"
rm -f "${artifact_path}"

"${godot_binary}" \
	--headless \
	--path "${repository_root}" \
	--log-file "${repository_root}/.godot/automation_logs/export.log" \
	--export-release "Steam Deck" \
	"${build_directory}/MinecraftDeck.x86_64"

executable_path="${build_directory}/MinecraftDeck.x86_64"
package_path="${build_directory}/MinecraftDeck.pck"

if [[ ! -x "${executable_path}" || ! -f "${package_path}" ]]; then
	printf 'La exportación no generó el ejecutable y el paquete esperados.\n' >&2
	printf 'Comprueba que las plantillas de exportación de Godot estén instaladas.\n' >&2
	exit 1
fi

(
	cd "${build_directory}"
	zip -q -r "${artifact_path}" .
)

if [[ ! -s "${artifact_path}" ]]; then
	printf 'No se pudo generar el archivo de distribución.\n' >&2
	exit 1
fi

printf 'Artefacto generado: %s\n' "${artifact_path}"
