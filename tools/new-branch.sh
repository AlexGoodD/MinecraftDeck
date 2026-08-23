#!/usr/bin/env bash

set -Eeuo pipefail

repository_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

if [[ $# -ne 2 ]]; then
	printf 'Uso: %s <tipo> <descripcion-con-guiones>\n' "$0" >&2
	exit 1
fi

branch_type="$1"
description="$2"

case "${branch_type}" in
	feat|fix|refactor|chore|docs|test|style|perf|build|ci|revert) ;;
	*)
		printf 'Tipo de rama no permitido: %s\n' "${branch_type}" >&2
		exit 1
		;;
esac

if [[ ! "${description}" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]]; then
	printf 'La descripción debe usar minúsculas, números y guiones.\n' >&2
	exit 1
fi

cd "${repository_root}"

if [[ -n "$(git status --porcelain)" ]]; then
	printf 'El repositorio tiene cambios sin confirmar.\n' >&2
	exit 1
fi

if [[ "$(git branch --show-current)" != "main" ]]; then
	printf 'Debes crear la rama desde main.\n' >&2
	exit 1
fi

git fetch origin main

if [[ "$(git rev-parse HEAD)" != "$(git rev-parse origin/main)" ]]; then
	printf 'main no está sincronizada con origin/main.\n' >&2
	exit 1
fi

branch_name="${branch_type}/${description}"

if git show-ref --verify --quiet "refs/heads/${branch_name}"; then
	printf 'La rama local ya existe: %s\n' "${branch_name}" >&2
	exit 1
fi

if [[ -n "$(git ls-remote --heads origin "refs/heads/${branch_name}")" ]]; then
	printf 'La rama remota ya existe: %s\n' "${branch_name}" >&2
	exit 1
fi

git switch -c "${branch_name}"
printf 'Rama creada: %s\n' "${branch_name}"
