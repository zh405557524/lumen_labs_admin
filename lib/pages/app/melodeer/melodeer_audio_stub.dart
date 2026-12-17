/// 非浏览器环境（单元测试）用的空实现：不能播放。
class BrowserAudio {
  /// 播放地址；非浏览器环境直接报错。
  Future<void> play(String url) async {
    throw UnsupportedError('当前环境不能播放音频');
  }

  /// 停止播放。
  void stop() {}
}
