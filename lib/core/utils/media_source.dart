import 'package:audioplayers/audioplayers.dart';

/// Traduce una ruta de audio (`DanceEntity.audioQuPath` / `musicPath`) a la
/// [Source] que corresponde según su forma:
/// - `assets/...` → [AssetSource] (audio empaquetado en la app)
/// - `http...`    → [UrlSource]
/// - `file://...` → [DeviceFileSource] (archivo descargado en caché)
/// - otro caso    → [DeviceFileSource] tratándolo como ruta del sistema
Source audioSourceFor(String path) {
  if (path.startsWith('assets/')) {
    return AssetSource(path.replaceFirst('assets/', ''));
  }
  if (path.startsWith('http')) return UrlSource(path);
  if (path.startsWith('file://')) {
    return DeviceFileSource(Uri.parse(path).toFilePath());
  }
  return DeviceFileSource(path);
}
