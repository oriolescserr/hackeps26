import Flutter
import UIKit

/// Deixa triar on es desa un fitxer, per a lib/dades/baixades.dart.
final class Baixades: NSObject, UIDocumentPickerDelegate {
  /// El fitxer que espera que es triï on desar-lo.
  private var pendent: (carpeta: URL, resultat: FlutterResult)?

  static func registra(_ missatger: FlutterBinaryMessenger) {
    let baixades = Baixades()
    let canal = FlutterMethodChannel(name: "rodi/baixades", binaryMessenger: missatger)
    canal.setMethodCallHandler { crida, resultat in
      guard crida.method == "desa" else {
        resultat(FlutterMethodNotImplemented)
        return
      }
      baixades.triaOn(crida, resultat)
    }
  }

  private func triaOn(_ crida: FlutterMethodCall, _ resultat: @escaping FlutterResult) {
    guard pendent == nil else {
      resultat(Self.error("Ja s'està triant on desar un fitxer."))
      return
    }
    guard let arguments = crida.arguments as? [String: Any],
      let nom = arguments["nom"] as? String,
      let bytes = arguments["bytes"] as? FlutterStandardTypedData,
      let pantalla = Self.pantallaVisible()
    else {
      resultat(Self.error("No es pot triar on desar el fitxer."))
      return
    }
    // El selector copia un fitxer que ja existeix: en fem un de temporal.
    let carpeta = FileManager.default.temporaryDirectory
      .appendingPathComponent(UUID().uuidString, isDirectory: true)
    let fitxer = carpeta.appendingPathComponent(nom)
    do {
      try FileManager.default.createDirectory(at: carpeta, withIntermediateDirectories: true)
      try bytes.data.write(to: fitxer)
    } catch {
      resultat(Self.error(error.localizedDescription))
      return
    }
    pendent = (carpeta, resultat)
    let selector = UIDocumentPickerViewController(forExporting: [fitxer], asCopy: true)
    selector.delegate = self
    pantalla.present(selector, animated: true)
  }

  func documentPicker(
    _ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]
  ) {
    // El nom amb què ha quedat: es pot canviar en triar el lloc.
    acaba(urls.first?.lastPathComponent)
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    acaba(nil)
  }

  private func acaba(_ nom: String?) {
    guard let fet = pendent else { return }
    pendent = nil
    try? FileManager.default.removeItem(at: fet.carpeta)
    fet.resultat(nom)
  }

  private static func error(_ missatge: String) -> FlutterError {
    FlutterError(code: "BAIXADES", message: missatge, details: nil)
  }

  private static func pantallaVisible() -> UIViewController? {
    let escenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let finestres = escenes.flatMap { $0.windows }
    var pantalla = (finestres.first { $0.isKeyWindow } ?? finestres.first)?.rootViewController
    while let sobre = pantalla?.presentedViewController {
      pantalla = sobre
    }
    return pantalla
  }
}
