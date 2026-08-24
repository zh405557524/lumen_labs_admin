# Lumen Labs Admin

Lumen Labs 个人工作室后台管理系统，Flutter Web 独立项目。

## 本地运行

后端默认地址为 `http://localhost:8080`，登录页中可以临时修改。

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
  --dart-define=ADMIN_API_BASE_URL=http://localhost:8080 \
  --dart-define=ADMIN_ENV=dev
```

常用环境值：

```text
ADMIN_ENV=dev
ADMIN_ENV=test
ADMIN_ENV=prod
```

后台接口仍统一从登录页填写的后端地址发起，接口路径由 `lib/core/api_client.dart` 与 `lib/data/admin_repository.dart` 维护。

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

- 本轮只完成从复制工程到 `Lumen Labs Admin` 的工程身份清理。
- 旧业务模块暂时保留，后续按实际工作室后台需求逐步裁剪或替换。
- `web/index.html` 与 `web/admin.html` 的入口策略本轮不调整。
