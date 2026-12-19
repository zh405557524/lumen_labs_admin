# Lumen Labs Admin

Lumen Labs 个人工作室后台管理系统，Flutter Web 独立项目。

## 本地运行

后端默认地址为 `http://localhost:8081`，登录页中可以临时修改。

```bash
flutter pub get
flutter run -d chrome
```

也可以构建静态产物后本地预览：

```bash
flutter build web --no-wasm-dry-run --no-web-resources-cdn
python3 -m http.server 58439 --bind 127.0.0.1 --directory build/web
```

然后打开：

```text
http://127.0.0.1:58439
```

## 配置

可通过 Dart define 覆盖默认后端地址和环境标识：

```bash
flutter run -d chrome \
  --dart-define=ADMIN_API_BASE_URL=http://localhost:8081 \
  --dart-define=ADMIN_ENV=dev
```

常用环境值：

```text
ADMIN_ENV=dev
ADMIN_ENV=test
ADMIN_ENV=prod
```

后台接口仍统一从登录页填写的后端地址发起，接口路径由 `lib/core/api_client.dart` 与 `lib/data/admin_repository.dart` 维护。

正式构建会锁定后端地址，避免管理员账号密码被提交到其他服务器：

```bash
flutter build web --release \
  --no-wasm-dry-run \
  --no-web-resources-cdn \
  --dart-define=ADMIN_API_BASE_URL=https://www.lumentrain.com \
  --dart-define=ADMIN_ENV=prod
```

## 正式发布

当前服务器同时承载官网、管理后台和后端 API：

```text
https://www.lumentrain.com/         公司官网
https://www.lumentrain.com/admin/   Flutter 管理后台
https://www.lumentrain.com/api/**   后端接口
```

通过本机私有部署脚本发布，脚本会依次执行格式检查、静态分析、测试、构建、SHA256 上传校验、Nginx 校验和公网健康检查；失败时自动回滚：

```bash
./.local/prod/bin/deploy.sh config-check
./.local/prod/bin/deploy.sh deploy
./.local/prod/bin/deploy.sh status
./.local/prod/bin/deploy.sh health
```

完整说明见 `.local/prod/README.md`。SSH 密码只允许无回显输入，不得保存到仓库或部署配置。

## 校验

```bash
dart format lib test
flutter analyze
flutter test
flutter build web --no-wasm-dry-run --no-web-resources-cdn
git diff --check
```

## Git 忽略

仓库不提交本地生成物、IDE 配置、构建产物和本地密钥配置，包括：

```text
.dart_tool/
build/
.flutter-plugins*
.idea/
*.iml
.DS_Store
.local/
.env*
*.log
```

## 当前说明

- 后台仅支持 `android_interview`、`zhixingli`、`solfeggio`，请求通过 `X-App-Code` 与服务端 schema 隔离。
- 所有页面只读取或写入真实服务端接口；项目不包含 Demo 登录、种子数据、失败回退假数据或本地假写入。
- `android_interview` 提供 Offer Hunter 内容管理，`solfeggio` 提供钢琴视奏曲库；无服务端能力的旧业务入口已移除。
- 工作台支持最近 7/30 天和最多 31 天自定义范围；用户页和曲库页提供真实汇总、组合筛选、分页及右侧详情面板。
- 工作台收入、支付订单数、昨日对比及订单趋势由后端统一排除测试账号、Apple 沙盒和 Google Play 测试购买；订单记录保留用于排查。
- 钢琴视奏谱面使用全页结构化编辑器，支持手机旋律、大谱表、JSON 双向应用、服务端校验、发布检查和脏数据离开保护。
- 乐谱预览复用固定提交 `91add6505843bf711e5573b8e0b6ba2c3fe9f0d0` 下的 `packages/simple_sheet_music`，不要改成浮动 Git 分支。
- 用户删除、资源物理删除和角色权限修改只对超级管理员 `admin` 显示，服务端仍执行最终权限校验。
- 登录失效（401）会清理令牌并返回登录页；权限不足（403）保留会话并显示提示。
