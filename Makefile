.DEFAULT_GOAL := ajuda
.PHONY: ajuda preparar models models-ios proves-a142 app instalar instalar-ios zip release test test-script test-app revisar format

ajuda: ## Mostra les ordres disponibles
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*## "}; {printf "  make %-14s %s\n", $$1, $$2}'

preparar: ## Instal·la les dependències del script i de l'app
	cd script && uv sync
	cd app && flutter pub get

# macOS pot no tenir sha256sum.
SHA256 := $(shell command -v sha256sum || echo shasum -a 256)
MODELS := app/assets/models
HF := https://huggingface.co/sosa123454321/cekicin-damage-yolo11m-neg-onnx/resolve/ee27c2556a5c873ce2ff959eb7e491bad60c23a8
SHA_DANYS := 8ce4fd14a2bdfde54dda0aab3ebc1f8b58e23ce1f5d6429337e4675338b4e75c

models: ## Baixa el model de danys (un sol cop; després no cal xarxa)
	@echo "$(SHA_DANYS)  $(MODELS)/model_quant.onnx" | $(SHA256) -c --status 2>/dev/null || curl -fL -o $(MODELS)/model_quant.onnx $(HF)/model_quant.onnx
	@echo "$(SHA_DANYS)  $(MODELS)/model_quant.onnx" | $(SHA256) -c
	@test -f $(MODELS)/peces_quant.onnx || echo "Falta $(MODELS)/peces_quant.onnx: demaneu-lo a l'equip (vegeu $(MODELS)/README.md)"

ML_KIT_IOS := https://github.com/d-date/google-mlkit-swiftpm/releases/download/9.0.3/LatinOCRResources.bundle.zip
SHA_ML_KIT_IOS := c790283599f67708c06fd93de61d96823ce2ad984ad00bfda5922afda0861758

models-ios: ## Baixa el model d'OCR d'iOS (a Android ja ve amb el plugin)
	@mkdir -p app/build
	curl -fL -o app/build/ocr-ios.zip $(ML_KIT_IOS)
	@echo "$(SHA_ML_KIT_IOS)  app/build/ocr-ios.zip" | $(SHA256) -c
	rm -rf app/ios/Runner/LatinOCRResources.bundle && unzip -q app/build/ocr-ios.zip -d app/ios/Runner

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

instalar-ios: models-ios ## Instal·la la release a l'iPhone connectat (cal un Mac amb Xcode)
	cd app && flutter run --release

VERSIO := $(shell sed -n 's/^version: *\([0-9.]*\).*/\1/p' app/pubspec.yaml)
APK := dist/rodi-vision.apk
ZIP := dist/rodi-vision-$(VERSIO).zip

zip: ## Fa dist/rodi-vision-<versió>.zip amb el codi (l'últim commit) i l'APK
	@test -z "$$(git status --porcelain)" || { echo "Hi ha canvis sense commit: el zip i l'APK no coincidirien."; exit 1; }
	@for m in model_quant peces_quant; do test -f $(MODELS)/$$m.onnx || { echo "Falta $(MODELS)/$$m.onnx"; exit 1; }; done
	cd app && flutter build apk --release
	mkdir -p dist && cp app/build/app/outputs/flutter-apk/app-release.apk $(APK)
	git archive --format=zip --prefix=rodi-vision/ --add-file=$(APK) -o $(ZIP) HEAD
	unzip -tq $(ZIP)

release: revisar test zip ## Publica la release a GitHub amb el zip i l'APK (cal haver fet push)
	@git fetch -q && git merge-base --is-ancestor HEAD origin/main || { echo "Falta fer push a main."; exit 1; }
	gh release create v$(VERSIO) $(ZIP) $(APK) --target $$(git rev-parse HEAD) --title "Rodi Vision $(VERSIO)" --notes "El zip porta el codi i l'APK per a Android. L'APK sol també es pot baixar a part."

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
