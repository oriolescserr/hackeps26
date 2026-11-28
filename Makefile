.DEFAULT_GOAL := ajuda
.PHONY: ajuda preparar models proves-a142 app instalar test test-script test-app revisar format prototip

ajuda: ## Mostra les ordres disponibles
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*## "}; {printf "  make %-14s %s\n", $$1, $$2}'

preparar: ## Instal·la les dependències del script i de l'app
	cd script && uv sync
	cd app && flutter pub get

MODELS := app/assets/models
HF := https://huggingface.co/sosa123454321/cekicin-damage-yolo11m-neg-onnx/resolve/ee27c2556a5c873ce2ff959eb7e491bad60c23a8
SHA_DANYS := 8ce4fd14a2bdfde54dda0aab3ebc1f8b58e23ce1f5d6429337e4675338b4e75c

models: ## Baixa el model de danys (un sol cop; després no cal xarxa)
	@echo "$(SHA_DANYS)  $(MODELS)/model_quant.onnx" | sha256sum -c --status 2>/dev/null || curl -fL -o $(MODELS)/model_quant.onnx $(HF)/model_quant.onnx
	@echo "$(SHA_DANYS)  $(MODELS)/model_quant.onnx" | sha256sum -c
	@test -f $(MODELS)/peces_quant.onnx || echo "Falta $(MODELS)/peces_quant.onnx: demaneu-lo a l'equip (vegeu $(MODELS)/LLEGEIX.md)"

VIDEOS := dades/hackeps-2026-videos-360/videos-360
PROVES := /data/local/tmp/rodi-proves
VOLTES ?= 1

proves-a142: ## Els cinc vídeos de 360° al mòbil connectat, en mode avió
	adb shell mkdir -p $(PROVES) && adb push $(VIDEOS)/*.mp4 $(PROVES)/ && adb shell chmod -R a+rX $(PROVES)
	cd app && flutter drive --profile --driver=test_driver/integration_test.dart --target=integration_test/volta_a142_test.dart --dart-define=VOLTES=$(VOLTES) $(if $(NOMS),--dart-define=VIDEOS=$(NOMS)) ; r=$$? ; adb shell rm -r $(PROVES) ; exit $$r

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
