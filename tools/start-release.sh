#!/usr/bin/env bash

set -Eeuo pipefail

repository_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

if [[ $# -ne 1 ]]; then
	printf 'Uso: %s <version-sin-v>\n' "$0" >&2
	exit 1
fi

version="$1"

if [[ ! "${version}" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
	printf 'La versión debe tener el formato X.Y.Z sin prefijo v.\n' >&2
	exit 1
fi

cd "${repository_root}"

if [[ -n "$(git status --porcelain)" ]]; then
	printf 'El repositorio tiene cambios sin confirmar.\n' >&2
	exit 1
fi

if [[ "$(git branch --show-current)" != "main" ]]; then
	printf 'Debes iniciar el release desde main.\n' >&2
	exit 1
fi

git fetch origin main --tags

if [[ "$(git rev-parse HEAD)" != "$(git rev-parse origin/main)" ]]; then
	printf 'main no está sincronizada con origin/main.\n' >&2
	exit 1
fi

branch_name="release/v${version}"
tag_name="v${version}"
configured_version="$(sed -n 's/^config\/version="\([^"]*\)"/\1/p' project.godot)"

if [[ ! "${configured_version}" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
	printf 'La versión actual de project.godot no es válida: %s\n' "${configured_version}" >&2
	exit 1
fi

IFS=. read -r current_major current_minor current_patch <<< "${configured_version}"
IFS=. read -r next_major next_minor next_patch <<< "${version}"

if ((
	next_major < current_major
	|| (next_major == current_major && next_minor < current_minor)
	|| (next_major == current_major && next_minor == current_minor && next_patch <= current_patch)
)); then
	printf 'La nueva versión %s debe ser mayor que %s.\n' "${version}" "${configured_version}" >&2
	exit 1
fi

if git show-ref --verify --quiet "refs/heads/${branch_name}"; then
	printf 'La rama local ya existe: %s\n' "${branch_name}" >&2
	exit 1
fi

if [[ -n "$(git ls-remote --heads origin "refs/heads/${branch_name}")" ]]; then
	printf 'La rama remota ya existe: %s\n' "${branch_name}" >&2
	exit 1
fi

if git show-ref --verify --quiet "refs/tags/${tag_name}"; then
	printf 'El tag ya existe: %s\n' "${tag_name}" >&2
	exit 1
fi

if ! awk '
	$0 == "## [Unreleased]" { inside = 1; next }
	inside && $0 ~ /^## \[/ { exit found ? 0 : 1 }
	inside && $0 ~ /^### / { found = 1 }
	END { if (inside && found) exit 0; exit 1 }
' CHANGELOG.md; then
	printf 'CHANGELOG.md no contiene cambios bajo [Unreleased].\n' >&2
	exit 1
fi

git switch -c "${branch_name}"

temporary_project_file="$(mktemp)"
temporary_changelog_file="$(mktemp)"
trap 'rm -f "${temporary_project_file}" "${temporary_changelog_file}"' EXIT

awk -v version="${version}" '
	/^config\/version=/ { print "config/version=\"" version "\""; next }
	{ print }
' project.godot > "${temporary_project_file}"
cp "${temporary_project_file}" project.godot

release_date="$(date +%Y-%m-%d)"
awk -v version="${version}" -v release_date="${release_date}" '
	{ print }
	$0 == "## [Unreleased]" { print ""; print "## [" version "] - " release_date }
' CHANGELOG.md > "${temporary_changelog_file}"
cp "${temporary_changelog_file}" CHANGELOG.md

printf 'Release preparado en %s. Revisa, prueba y abre un PR hacia main.\n' "${branch_name}"
