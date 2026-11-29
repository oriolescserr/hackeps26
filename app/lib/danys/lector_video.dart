// Els fotogrames d'un vídeo, a instants fixos i ja drets.

import 'package:flutter/services.dart';

import 'imatge.dart';

abstract interface class LectorVideo {
  /// La durada en segons. Llença si el vídeo no es pot obrir.
  Future<double> obre(String cami);

  Future<Fotograma?> fotograma(double segons);

  Future<void> tanca();
}

/// MediaMetadataRetriever a Android (MainActivity.kt) i AVAssetImageGenerator a iOS
/// (LectorVideo.swift).
class LectorVideoNatiu implements LectorVideo {
  static const _canal = MethodChannel('rodi/video');

  @override
  Future<double> obre(String cami) async =>
      (await _canal.invokeMethod<int>('obre', cami))! / 1000;

  @override
  Future<Fotograma?> fotograma(double segons) async {
    final f = await _canal.invokeMapMethod<String, Object?>(
      'fotograma',
      (segons * 1e6).round(),
    );
    if (f == null) return null;
    return Fotograma(
      f['ample']! as int,
      f['alt']! as int,
      f['rgba']! as Uint8List,
    );
  }

  @override
  Future<void> tanca() => _canal.invokeMethod<void>('tanca');
}
