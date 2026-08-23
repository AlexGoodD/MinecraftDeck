#!/usr/bin/env bash

set -Eeuo pipefail

repository_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

resolve_godot_binary() {
	if [[ -n "${GODOT_BIN:-}" && -x "${GODOT_BIN}" ]]; then
		printf '%s\n' "${GODOT_BIN}"
		return
	fi

	if command -v godot >/dev/null 2>&1; then
		command -v godot
		return
	fi

	if command -v godot4 >/dev/null 2>&1; then
		command -v godot4
		return
	fi

	if [[ -x "/Applications/Godot.app/Contents/MacOS/Godot" ]]; then
		printf '%s\n' "/Applications/Godot.app/Contents/MacOS/Godot"
		return
	fi

	printf 'No se encontró Godot. Define GODOT_BIN con la ruta al ejecutable.\n' >&2
	exit 1
}

godot_binary="$(resolve_godot_binary)"
log_directory="${repository_root}/.godot/automation_logs"
mkdir -p "${log_directory}"

printf 'Godot: %s\n' "$("${godot_binary}" --version)"
printf 'Importando recursos...\n'
"${godot_binary}" \
	--headless \
	--path "${repository_root}" \
	--log-file "${log_directory}/import.log" \
	--import

printf 'Validando GDScript...\n'
while IFS= read -r -d '' script_path; do
	"${godot_binary}" \
		--headless \
		--path "${repository_root}" \
		--log-file "${log_directory}/check.log" \
		--check-only \
		--script "${script_path}"
done < <(find "${repository_root}/scripts" "${repository_root}/tests" -type f -name '*.gd' -print0)

printf 'Ejecutando pruebas...\n'
"${godot_binary}" \
	--headless \
	--path "${repository_root}" \
	--log-file "${log_directory}/tests.log" \
	--script "${repository_root}/tests/run_tests.gd"

printf 'Todas las verificaciones terminaron correctamente.\n'
