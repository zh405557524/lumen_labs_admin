import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// 浏览器里用 `<audio>` 播放后台试听地址；同一时间只保留一个。
class BrowserAudio {
  web.HTMLAudioElement? _audio;

  /// 播放地址（先停掉上一个）。
  Future<void> play(String url) async {
    stop();
    final audio = web.HTMLAudioElement()..src = url;
    _audio = audio;
    await audio.play().toDart;
  }

  /// 停止播放。
  void stop() {
    _audio?.pause();
    _audio = null;
  }
}
