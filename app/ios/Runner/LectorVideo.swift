import AVFoundation
import Flutter
import UIKit

/// Els fotogrames d'un vídeo, per a lib/danys/lector_video.dart. Fa el mateix que
/// MainActivity.kt a Android.
final class LectorVideo {
  private var generador: AVAssetImageGenerator?

  /// El costat llarg màxim: el model treballa a 640 px i els vídeos de Rodi són de 720.
  private static let costatMaxim: CGFloat = 1280

  static func registra(_ missatger: FlutterBinaryMessenger) {
    let lector = LectorVideo()
    // En un fil a part: treure un fotograma és lent i la pantalla no s'ha d'aturar.
    let canal = FlutterMethodChannel(
      name: "rodi/video",
      binaryMessenger: missatger,
      codec: FlutterStandardMethodCodec.sharedInstance(),
      taskQueue: missatger.makeBackgroundTaskQueue?()
    )
    canal.setMethodCallHandler { crida, resultat in
      autoreleasepool {
        do {
          switch crida.method {
          case "obre":
            resultat(try lector.obre(crida.arguments as? String ?? ""))
          case "fotograma":
            let microsegons = (crida.arguments as? NSNumber)?.int64Value ?? 0
            resultat(lector.fotograma(microsegons))
          case "tanca":
            lector.generador = nil
            resultat(nil)
          default:
            resultat(FlutterMethodNotImplemented)
          }
        } catch {
          resultat(
            FlutterError(code: "VIDEO", message: error.localizedDescription, details: nil))
        }
      }
    }
  }

  /// Obre el vídeo i torna la durada en mil·lisegons.
  private func obre(_ cami: String) throws -> Int {
    generador = nil
    let video = AVURLAsset(url: URL(fileURLWithPath: cami))
    let durada = video.duration
    guard let pista = video.tracks(withMediaType: .video).first,
      durada.isNumeric, durada.seconds > 0
    else {
      throw NSError(
        domain: "rodi/video", code: 1,
        userInfo: [NSLocalizedDescriptionKey: "El vídeo no es pot obrir."])
    }
    let nou = AVAssetImageGenerator(asset: video)
    // Que surti dret, com a Android.
    nou.appliesPreferredTrackTransform = true
    let mida = pista.naturalSize
    if max(mida.width, mida.height) > Self.costatMaxim {
      nou.maximumSize = CGSize(width: Self.costatMaxim, height: Self.costatMaxim)
    }
    generador = nou
    return Int(durada.seconds * 1000)
  }

  /// El fotograma més proper a l'instant, en RGBA. Nil si no n'hi ha cap.
  private func fotograma(_ microsegons: Int64) -> [String: Any]? {
    guard let generador = generador else { return nil }
    let instant = CMTime(value: microsegons, timescale: 1_000_000)
    // Primer l'exacte; si no es pot (per exemple, al final), el més proper.
    for tolerancia in [CMTime.zero, CMTime.positiveInfinity] {
      generador.requestedTimeToleranceBefore = tolerancia
      generador.requestedTimeToleranceAfter = tolerancia
      if let imatge = try? generador.copyCGImage(at: instant, actualTime: nil) {
        return rgba(imatge)
      }
    }
    return nil
  }

  private func rgba(_ imatge: CGImage) -> [String: Any]? {
    let ample = imatge.width
    let alt = imatge.height
    guard let colors = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
    var dades = Data(count: ample * alt * 4)
    let fet = dades.withUnsafeMutableBytes { bytes -> Bool in
      guard
        let context = CGContext(
          data: bytes.baseAddress,
          width: ample,
          height: alt,
          bitsPerComponent: 8,
          bytesPerRow: ample * 4,
          space: colors,
          bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
            | CGBitmapInfo.byteOrder32Big.rawValue
        )
      else { return false }
      context.draw(imatge, in: CGRect(x: 0, y: 0, width: ample, height: alt))
      return true
    }
    guard fet else { return nil }
    return ["ample": ample, "alt": alt, "rgba": FlutterStandardTypedData(bytes: dades)]
  }
}
