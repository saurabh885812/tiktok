import 'dart:io';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

class VideoCacheHelper {
  /// Downloads the video and returns a cached [File].
  static Future<File> getCachedVideo(String url) async {
    final file = await DefaultCacheManager().getSingleFile(url);
    return file;
  }
}
