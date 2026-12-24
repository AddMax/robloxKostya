#!/usr/bin/env bash
# Проверки кода. Запускается внутри контейнера: ./dev check
set -uo pipefail

failed=0
step() {
	echo "== $1"
	shift
	if ! "$@"; then
		failed=1
	fi
}

# Определения типов Roblox для проверки типов (скачиваются один раз)
if [ ! -f globalTypes.d.luau ]; then
	curl -fsSL -o globalTypes.d.luau \
		https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau
fi

step "Форматирование (StyLua)" stylua --check src tools
step "Линтер (selene)" selene src
rojo sourcemap default.project.json -o sourcemap.json
step "Типы (luau-lsp)" luau-lsp analyze \
	--definitions=globalTypes.d.luau \
	--sourcemap=sourcemap.json \
	--ignore="tools/**" \
	--ignore="vendor/**" \
	src
step "Тесты (Lune)" lune run tools/tests/run

if [ "$failed" -ne 0 ]; then
	echo "Проверки не пройдены"
	exit 1
fi
echo "Все проверки пройдены"
