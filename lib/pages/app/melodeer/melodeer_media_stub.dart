/// 非浏览器环境（单元测试）用的空实现：不能开新标签页。
void openMelodeerMediaTab(String url) {
  throw UnsupportedError('当前环境不能打开新标签页');
}
