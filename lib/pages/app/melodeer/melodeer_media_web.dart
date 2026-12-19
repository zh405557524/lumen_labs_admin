import 'package:web/web.dart' as web;

/// 浏览器新标签页打开后台试看地址（MV 视频）。
void openMelodeerMediaTab(String url) {
  web.window.open(url, '_blank');
}
