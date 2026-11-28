.DEFAULT_GOAL := ajuda
.PHONY: ajuda preparar app instalar test test-script test-app revisar format prototip

ajuda: ## Mostra les ordres disponibles
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*## "}; {printf "  make %-14s %s\n", $$1, $$2}'

preparar: ## Instal·la les dependències del script i de l'app
	cd script && uv sync
	cd app && flutter pub get

app: ## Executa l'app al mòbil connectat per USB
	cd app && flutter run

instalar: ## Instal·la la release al mòbil sense esborrar-ne les dades
	cd app && flutter build apk --release && adb install -r build/app/outputs/flutter-apk/app-release.apk

test: test-script test-app ## Passa tots els tests

test-script: ## Tests del script de correcció (pytest)
	cd script && uv run pytest

test-app: ## Tests de l'app (flutter test)
	cd app && flutter test

revisar: ## Lint i format, sense canviar res (el mateix que la CI)
	cd script && uv run ruff check . && uv run ruff format --check .
	cd app && flutter analyze && dart format --output=none --set-exit-if-changed lib test

format: ## Formata tot el codi
	cd script && uv run ruff format . && uv run ruff check --fix .
	cd app && dart format lib test

prototip: ## Serveix prototip/ al port 8001 (mesura amb moneda)
	python3 -m http.server 8001 -d prototip
