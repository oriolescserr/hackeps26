<h1 align="center">
  <img src="rodi-vision.svg" alt="Rodi Vision" width="100%">
</h1>
<p align="center">
  <strong>Com compilar Rodi Vision i instal·lar-la al mòbil, pas a pas.</strong><br>
  Repte de Rodi Motor Services | HackEPS 2026, 10a edició | Equip <strong>Lorem Ipsum</strong>
</p>
<p align="center">
  <img alt="Versió 1.0.0" src="https://img.shields.io/badge/versi%C3%B3-1.0.0-F6D000?labelColor=36373A">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-app-F6D000?labelColor=36373A&logo=flutter&logoColor=white">
  <img alt="Android i iOS" src="https://img.shields.io/badge/plataforma-Android%20%7C%20iOS-F6D000?labelColor=36373A">
  <img alt="Windows, Linux i macOS" src="https://img.shields.io/badge/compila%20a-Windows%20%7C%20Linux%20%7C%20macOS-F6D000?labelColor=36373A">
</p>

## Abans de començar
 
Aquesta guia és per a qui descarrega el codi de GitHub per **compilar-lo, provar-lo o modificar-lo**. Dues coses que convé saber:
 
- **Els models d'IA no són al repositori.** S'han de posar a mà abans de compilar (vegeu [Obtenir el codi i els models](#obtenir-el-codi-i-els-models)).
- **L'app no necessita internet un cop instal·lada:** tota la intel·ligència s'executa al mòbil.
## Què cal tenir
 
Provat amb **Flutter 3.50.1** i un **mòbil Android**.
 
- **[Android Studio](https://developer.android.com/studio)** complet: porta l'SDK d'Android i `adb`.
- **[Flutter](https://docs.flutter.dev/get-started/install)** estable, amb la carpeta `bin` al `PATH`.
- **[Git](https://git-scm.com/)**, que Flutter utilitza internament.
- **Un mòbil Android** i un cable que transmeti dades, no només de càrrega.
- **`peces_quant.onnx`**, el model de peces. Es demana a l'equip ([detalls](../app/assets/models/README.md)); sense ell, tot funciona excepte la volta de 360°.
## Preparar l'entorn
 
Es fa una sola vegada.
 
1. **Android Studio.** Obriu-lo i seguiu l'assistent inicial. A *Settings > Languages & Frameworks > Android SDK > SDK Tools* comproveu que hi ha **Command-line Tools**, **Platform-Tools** i **Build-Tools**. Afegiu-hi **NDK (Side by side)** i **CMake**: la compilació els necessita i, si falten, Flutter intenta instal·lar-los sol.
2. **Flutter.** Descomprimiu l'SDK en una ruta senzilla (per exemple `C:\dev\flutter`, mai dins `Program Files`), afegiu-ne `bin` al `PATH` i obriu una terminal nova.
3. **Validació:**
```bash
flutter doctor --android-licenses   # accepteu-les totes amb "y"
flutter doctor
```
 
Només cal que *Flutter* i *Android toolchain* surtin amb ✓. El ✗ de **Visual Studio** es pot ignorar.
 
## Preparar el mòbil
 
1. **Opcions de desenvolupador.** A *Ajustos > Sobre el telèfon*, toqueu 7 vegades el *Número de compilació* (a Xiaomi, la *Versió de MIUI/HyperOS*).
2. **Depuració USB.** Activeu-la a *Ajustos > Opcions de desenvolupador*. A **Xiaomi, Redmi i POCO** activeu també *Instal·lar via USB* i *Depuració USB (ajustos de seguretat)*, que demanen un compte Mi.
3. **Cable i autorització.** Connecteu el mòbil i accepteu l'avís *Permetre la depuració USB?* (marqueu *Permetre sempre*).
4. **Comprovació:**
```bash
flutter devices   # el mòbil ha de sortir amb plataforma "android"
```
 
Si surt `unauthorized`, torneu al pas 3. Si la terminal no reconeix `adb`, feu servir la ruta completa, `%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe`, o afegiu aquesta carpeta al `PATH`.
 
## Obtenir el codi i els models
 
```bash
git clone <URL-del-repositori>
cd Rodri
```
 
- **Ubicació.** No deixeu el projecte dins d'una carpeta sincronitzada amb OneDrive: provoca errors de fitxers en ús i alenteix la compilació. Una ruta com `C:\dev\Rodri` va bé.
- **Model de peces.** Poseu `peces_quant.onnx` a `app/assets/models/`.
- **Model de danys.** El baixa l'script del pas següent. Per fer-ho a mà, la URL és a la variable `HF` del [`Makefile`](../Makefile) i el SHA-256 ha de ser `8ce4fd14a2bdfde54dda0aab3ebc1f8b58e23ce1f5d6429337e4675338b4e75c`.
Els models s'incrusten a l'app en compilar-la: han d'estar a `app/assets/models/` **abans** de compilar. Les llicències dels models són a la secció de [llicències del README](../README.md#llicències-i-dades); en particular, no publiqueu els fitxers dels models ni l'APK resultant.
 
## Compilar i instal·lar
 
En **qualsevol** sistema:
 
```bash
flutter pub get
flutter build apk --release
adb install -r build/app/outputs/flutter-apk/app-release.apk
```
 
La primera compilació triga uns minuts perquè descarrega Gradle i components de l'SDK; les següents són molt més ràpides. Per a la demo, feu servir sempre el mode **release**: el mode *debug* és molt més lent amb l'OCR i els models.

## Actualitzar l'app després de modificar el codi

Cada vegada que feu canvis al codi i vulgueu instal·lar la nova versió al mòbil, no cal generar l'APK manualment ni desinstal·lar l'aplicació anterior.

1. **Connecteu el mòbil.** Connecteu-lo a l'ordinador amb el cable USB i assegureu-vos que la depuració USB està activada.
2. **Obriu una terminal.** Situeu-vos dins de la carpeta `app/` del projecte.
3. **Executeu:**

```bash
flutter run --release
```
Flutter compila automàticament la nova versió i la instal·la al mòbil, substituint l'aplicació anterior.

- **Actualització automàtica:** no cal esborrar ni desinstal·lar la versió anterior.
- **Dades:** les dades locals de l'aplicació es conserven habitualment durant l'actualització.
- **Temps:** la compilació pot trigar uns minuts, però les següents solen ser més ràpides.
- **Important:** manteniu el mòbil connectat i desbloquejat durant el procés.

 
## iOS

> [!NOTE]
> No tenim cap iPhone ni cap Mac: aquests passos **no s'han pogut comprovar**.

L'APK no serveix per a iOS. Cal un **Mac amb Xcode 16 o superior**, **Flutter 3.47 o superior** i un **iPhone amb iOS 16 o superior**, amb el *mode de desenvolupador* activat (*Configuració > Privacitat i seguretat*).

1. **Models.** Poseu `peces_quant.onnx` a `app/assets/models/` i, des de l'arrel del projecte, executeu `make preparar models models-ios`. L'últim baixa el model d'OCR d'iOS, que no és al repositori; sense ell Xcode no compila.
2. **Signatura.** Obriu `app/ios/Runner.xcworkspace` amb Xcode i, a *Runner > Signing & Capabilities*, trieu el vostre equip (val un Apple ID gratuït). Si l'identificador `cat.rodi.rodiVision` ja està agafat, canvieu-lo.
3. **Instal·lació.** Amb l'iPhone connectat i desbloquejat, executeu `make instalar-ios`. El primer cop, confieu en el desenvolupador a *Configuració > General > VPN i gestió de dispositius*.

## Problemes habituals
 
- **`Device ... is not authorized`:** desbloqueu el mòbil i accepteu l'avís de depuració USB. Si no surt, *Opcions de desenvolupador > Revocar autoritzacions de depuració USB* i torneu a connectar el cable.
- **`"adb" no se reconoce`:** feu servir la ruta completa de `adb.exe` o afegiu `platform-tools` al `PATH`.
- **`Expected to find project root`:** esteu a la carpeta equivocada. Les ordres de Flutter s'executen dins `app/`.
- **`Invoke-WebRequest no se reconoce`:** esteu a CMD i l'ordre és de PowerShell. Escriviu `powershell` primer, o feu servir `curl -L -o ...`.
- **`Android Gradle Plugin version ... is lower than Flutter's minimum`:** pugeu la versió de `com.android.application` a `app/android/settings.gradle.kts`, o compileu amb `--android-skip-build-dependency-validation`.
- **`Android sdkmanager did not install NDK`:** accepteu les llicències (`flutter doctor --android-licenses`) i torneu-ho a provar; si no, instal·leu *NDK (Side by side)* i *CMake* des d'Android Studio.
- **`INSTALL_FAILED_USER_RESTRICTED`:** a Xiaomi, Redmi i POCO, activeu *Instal·lar via USB* i *Depuració USB (ajustos de seguretat)*, i premeu *Instal·lar* al quadre que surt al mòbil. Si no hi ha manera, copieu `app/build/app/outputs/flutter-apk/app-release.apk` al mòbil i obriu-lo des del gestor d'arxius, permetent instal·lar apps desconegudes.
- **Errors estranys de fitxers en ús o compilació molt lenta:** moveu el projecte fora d'OneDrive.
- **La volta de 360° no funciona:** falta `peces_quant.onnx` a `app/assets/models/`. Poseu-lo i torneu a compilar.
## Comprovar que tot va bé
 
- **Inici:** l'app s'obre i mostra el camp de la matrícula.
- **Flanc:** feu o escolliu la foto del flanc d'un pneumàtic; l'app proposa mida, índexs i DOT.
- **Informe:** hi surt el semàfor per pneumàtic i es pot generar el PDF.
Els tests són amb `make test` (Linux i macOS) o, des de `app/`, amb `flutter test`. Per modificar el codi, vegeu la [guia de desenvolupament](desenvolupament.md).
 
## L'equip
 
**Lorem Ipsum**, estudiants de la **Universitat de Lleida, Campus d'Igualada**:
 
- Oriol Escolà
- Albert Mas
- Marc Nicolas
HackEPS 2026 està organitzada per **LleidaHack**. El repte el proposa **Rodi Motor Services**.
 
<p align="center">
  <img src="../app/assets/logo-hackeps.png" alt="HackEPS, 10a edició" width="220">
</p>
 
