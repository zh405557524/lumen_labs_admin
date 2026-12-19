/// 浏览器直传 OSS 的可回报失败；reason 只使用服务端允许的稳定分类。
class BrowserSoundfontUploadException implements Exception {
  const BrowserSoundfontUploadException({
    required this.reason,
    required this.message,
  });

  final String reason;
  final String message;

  @override
  String toString() => message;
}
