#!/usr/bin/env bash

set -Eeuo pipefail

repository_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

if [[ $# -ne 1 ]]; then
	printf 'Uso: %s <version-sin-v>\n' "$0" >&2
	exit 1
fi

version="$1"
tag_name="v${version}"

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
	printf 'Solo se puede publicar desde main.\n' >&2
	exit 1
fi

git fetch origin main --tags

if [[ "$(git rev-parse HEAD)" != "$(git rev-parse origin/main)" ]]; then
	printf 'main no está sincronizada con origin/main.\n' >&2
	exit 1
fi

configured_version="$(sed -n 's/^config\/version="\([^"]*\)"/\1/p' project.godot)"

if [[ "${configured_version}" != "${version}" ]]; then
	printf 'project.godot contiene la versión %s, no %s.\n' "${configured_version}" "${version}" >&2
	exit 1
fi

if ! grep -Fq "## [${version}]" CHANGELOG.md; then
	printf 'CHANGELOG.md no contiene una entrada para %s.\n' "${version}" >&2
	exit 1
fi

if git show-ref --verify --quiet "refs/tags/${tag_name}"; then
	printf 'El tag ya existe: %s\n' "${tag_name}" >&2
	exit 1
fi

"${repository_root}/tools/build.sh"
git tag -a "${tag_name}" -m "MinecraftDeck ${tag_name}"

printf 'Se creó el tag local %s para el commit %s.\n' "${tag_name}" "$(git rev-parse --short HEAD)"
read -r -p "¿Publicar ${tag_name} en origin y activar la release? [s/N] " confirmation

case "${confirmation}" in
	s|S|si|SI|sí|SÍ)
		git push origin "${tag_name}"
		printf 'Tag publicado. GitHub Actions generará la release.\n'
		;;
	*)
		printf 'El tag permanece solo en local.\n'
		;;
esac
