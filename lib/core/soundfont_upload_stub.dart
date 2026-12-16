import '../models/piano_soundfont_models.dart';
import 'soundfont_upload_error.dart';

/// 非 Web 编译占位；钢琴音色后台入口只在浏览器中提供真实文件选择与上传。
class BrowserSoundfontFile {
  const BrowserSoundfontFile._();

  String get name => '';
  String get contentType => 'application/octet-stream';
  int get sizeBytes => 0;
}

class BrowserSoundfontUploader {
  BrowserSoundfontUploader._();

  static Future<BrowserSoundfontFile?> pick() async => null;

  static Future<void> upload({
    required BrowserSoundfontFile source,
    required PianoSoundfontUploadTicket ticket,
    required void Function(int sent, int total) onProgress,
  }) => Future<void>.error(
    const BrowserSoundfontUploadException(
      reason: 'DIRECT_UPLOAD_FAILED',
      message: '钢琴音色文件上传仅支持 Web 后台',
    ),
  );
}
