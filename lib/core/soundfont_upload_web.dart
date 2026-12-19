import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../models/piano_soundfont_models.dart';
import 'soundfont_upload_error.dart';

class BrowserSoundfontFile {
  const BrowserSoundfontFile._(this.file);

  final web.File file;
  String get name => file.name;
  String get contentType =>
      file.type.isEmpty ? 'application/octet-stream' : file.type;
  int get sizeBytes => file.size;
}

class BrowserSoundfontUploader {
  BrowserSoundfontUploader._();

  /// 使用原生 input 返回 Blob/File，不把 150–500 MB 文件读入 Dart 内存。
  static Future<BrowserSoundfontFile?> pick() {
    final completer = Completer<BrowserSoundfontFile?>();
    final input = web.HTMLInputElement()
      ..type = 'file'
      ..accept = '.sf2,application/octet-stream';
    late final JSFunction focusListener;

    void finish(BrowserSoundfontFile? value) {
      if (completer.isCompleted) return;
      web.window.removeEventListener('focus', focusListener);
      input.remove();
      completer.complete(value);
    }

    input.onchange = ((web.Event _) {
      final files = input.files;
      final file = files == null || files.length == 0 ? null : files.item(0);
      finish(file == null ? null : BrowserSoundfontFile._(file));
    }).toJS;
    focusListener = ((web.Event _) {
      Future<void>.delayed(const Duration(milliseconds: 350), () {
        final files = input.files;
        if (!completer.isCompleted && (files == null || files.length == 0)) {
          finish(null);
        }
      });
    }).toJS;
    web.window.addEventListener('focus', focusListener);
    input.click();
    return completer.future;
  }

  /// 直接把浏览器 File 作为 XHR 请求体 PUT 到私有 OSS，不附带后台鉴权头。
  static Future<void> upload({
    required BrowserSoundfontFile source,
    required PianoSoundfontUploadTicket ticket,
    required void Function(int sent, int total) onProgress,
  }) {
    final completer = Completer<void>();
    final request = web.XMLHttpRequest();
    request.upload.onprogress = ((web.ProgressEvent event) {
      onProgress(
        event.loaded,
        event.lengthComputable ? event.total : source.sizeBytes,
      );
    }).toJS;
    request.onload = ((web.ProgressEvent _) {
      if (request.status >= 200 && request.status < 300) {
        if (!completer.isCompleted) completer.complete();
      } else if (!completer.isCompleted) {
        completer.completeError(
          BrowserSoundfontUploadException(
            reason: 'DIRECT_UPLOAD_HTTP_ERROR',
            message: 'OSS 拒绝上传（HTTP ${request.status}）',
          ),
        );
      }
    }).toJS;
    request.onerror = ((web.ProgressEvent _) {
      if (!completer.isCompleted) {
        completer.completeError(
          const BrowserSoundfontUploadException(
            reason: 'DIRECT_UPLOAD_NETWORK_ERROR',
            message: '浏览器无法连接 OSS，请检查 Bucket 跨域规则和网络连接',
          ),
        );
      }
    }).toJS;
    request.onabort = ((web.ProgressEvent _) {
      if (!completer.isCompleted) {
        completer.completeError(
          const BrowserSoundfontUploadException(
            reason: 'DIRECT_UPLOAD_ABORTED',
            message: 'OSS 上传已取消',
          ),
        );
      }
    }).toJS;
    request.open(ticket.method, ticket.uploadUrl);
    for (final entry in ticket.headers.entries) {
      request.setRequestHeader(entry.key, entry.value);
    }
    request.send(source.file);
    return completer.future;
  }
}
