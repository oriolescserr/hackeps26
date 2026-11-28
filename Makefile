.DEFAULT_GOAL := ajuda
.PHONY: ajuda preparar servidor app app-sola test test-servidor test-app revisar format prototip

ajuda: ## Mostra les ordres disponibles
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*## "}; {printf "  make %-14s %s\n", $$1, $$2}'

preparar: ## Instal·la les dependències del servidor i de l'app
	cd servidor && uv sync
	cd app && flutter pub get

servidor: ## Arrenca el servidor del taller (mostra l'adreça per als mòbils)
	cd servidor && uv run rodi serveix

app: ## Executa l'app al mòbil connectat per USB
	cd app && flutter run

app-sola: ## Instal·la la release al mòbil per provar-la sense servidor
	cd app && flutter build apk --release --dart-define=SENSE_SERVIDOR=true && flutter install --release

test: test-servidor test-app ## Passa tots els tests

test-servidor: ## Tests del servidor (pytest)
	cd servidor && uv run pytest

test-app: ## Tests de l'app (flutter test)
	cd app && flutter test

revisar: ## Lint i format, sense canviar res (el mateix que la CI)
	cd servidor && uv run ruff check . && uv run ruff format --check .
	cd app && flutter analyze && dart format --output=none --set-exit-if-changed lib test

format: ## Formata tot el codi
	cd servidor && uv run ruff format . && uv run ruff check --fix .
	cd app && dart format lib test

prototip: ## Serveix prototip/ al port 8001 (mesura amb moneda)
	python3 -m http.server 8001 -d prototip
