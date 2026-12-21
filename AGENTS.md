# AGENTS.md

## 进入工程后的第一步

进入本工程后，不要一次性读取 `.cursor/rules/` 下所有规则文件。必须先根据用户请求判断任务类型，再按“项目规则要求”读取最小必要规则文件。

本文件只负责帮助新对话快速定位工程和规则入口，不能替代 `.cursor/rules/`。如果本文件与已按需读取的项目规则冲突，以 `.cursor/rules/` 为准。

## 固定工程地址

- Web/Admin 工程：`/Users/soul/code/soul/lumen_labs_admin`

后端服务和前端 App 工程尚未在本后台工程中固定。涉及接口联调、业务裁剪或跨工程引用时，先从用户提供的路径、README 或当前任务上下文确认，不要沿用复制来源工程路径。

## 工作区（产品、接口、开发计划）

- 后台本身和小鹿计费后台（售价、成本、风控、经营报表页面）：`/Users/soul/work/MakeCodePlanWord/projects/Lumen Labs后台/`（按版本分文件夹，入口 `README.md`）；接口契约在开发中版本的 `03-技术规划/api.md`。
- 小鹿写歌业务页面（作品、MV、选项等）：`/Users/soul/work/MakeCodePlanWord/projects/小鹿写歌/`。
- 按开发中版本的 `04-开发计划/开发计划.md` 执行，只改计划列出的文件；实现和契约不一致时停下来报告，由写计划的人先改契约。
- 共用后端：`/Users/soul/code/soul/service`。

## 项目规则要求

- 当前工程是 Lumen Labs 个人工作室 Flutter Web 后台管理端。
- 项目规则目录：`/Users/soul/code/soul/lumen_labs_admin/.cursor/rules/`
- 规则加载策略：不得在新对话或任务开始时一次性读取 `.cursor/rules/` 下所有文件；只读取与当前任务直接相关的规则。
- 编码前必须先读取 `06-编码工作流程.mdc`，再按任务类型读取相关规则。
- UI 任务必须读取 `04-后台管理UI规则.mdc`。
- 接口、登录态、权限、token 相关任务必须读取 `05-接口与鉴权规则.mdc`。
- 结构调整或新增模块必须读取 `02-项目结构目录.mdc`。

如果 `.cursor/rules/` 不存在、必要规则读取失败，或规则之间存在无法判断的冲突，必须暂停并向用户确认，不能直接编码。

## 编码前检查

开始修改前必须确认：

- 当前工作目录是否为 `/Users/soul/code/soul/lumen_labs_admin`。
- 已按任务类型读取本工程 `.cursor/rules/` 中必要规则。
- 已查看相关 `lib/core/`、`lib/data/`、`lib/models/`、`lib/pages/` 代码。
- 涉及后端接口时，已确认本轮目标后端工程路径或接口文档来源。

## 验证要求

- Dart 文件修改后运行 `dart format`。
- Flutter Web 代码修改后至少运行 `flutter analyze`。
- 涉及接口、登录态、页面状态或复杂交互时运行 `flutter test`。
- 完成后运行 `git diff --check`。
