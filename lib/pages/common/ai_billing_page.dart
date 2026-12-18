import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/formatters.dart';
import '../../data/admin_repository.dart';
import '../../models/admin_models.dart';

class AiBillingPage extends StatefulWidget {
  const AiBillingPage({
    super.key,
    required this.repository,
    required this.initialTab,
  });

  final AdminRepository repository;
  final int initialTab;

  @override
  State<AiBillingPage> createState() => _AiBillingPageState();
}

class _AiBillingPageState extends State<AiBillingPage> {
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      await Future.wait([
        widget.repository.loadAiModelProviders(),
        widget.repository.loadBillingItems(),
        widget.repository.loadAiModels(),
        widget.repository.loadBillingBindings(),
        widget.repository.loadChargeOrders(),
      ]);
    } catch (exception) {
      error = readableError(exception);
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      initialIndex: widget.initialTab.clamp(0, 3),
      child: Column(
        children: [
          Material(
            color: Theme.of(context).colorScheme.surface,
            child: const TabBar(
              tabs: [
                Tab(text: '模型商家'),
                Tab(text: 'AI 模型配置'),
                Tab(text: '计费项与绑定'),
                Tab(text: '扣费订单'),
              ],
            ),
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : error != null
                ? _ErrorView(message: error!, onRetry: _load)
                : TabBarView(
                    children: [
                      _providersTab(),
                      _modelsTab(),
                      _billingTab(),
                      _ordersTab(),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _providersTab() {
    final providers = widget.repository.aiModelProviders;
    return _Surface(
      action: FilledButton.icon(
        onPressed: () => _editProvider(null),
        icon: const Icon(Icons.add),
        label: const Text('新增'),
      ),
      child: DataTable(
        columns: const [
          DataColumn(label: Text('Logo')),
          DataColumn(label: Text('商家编码')),
          DataColumn(label: Text('商家名称')),
          DataColumn(label: Text('状态')),
          DataColumn(label: Text('排序')),
          DataColumn(label: Text('操作')),
        ],
        rows: [
          for (final item in providers)
            DataRow(
              cells: [
                DataCell(_Logo(url: item.logoUrl)),
                DataCell(Text(item.providerCode)),
                DataCell(Text(item.providerName)),
                DataCell(Text(item.enabled ? '启用' : '停用')),
                DataCell(Text('${item.sortOrder}')),
                DataCell(
                  Wrap(
                    spacing: 8,
                    children: [
                      IconButton(
                        tooltip: '编辑',
                        onPressed: () => _editProvider(item),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: '上传 logo',
                        onPressed: () => _uploadLogo(item),
                        icon: const Icon(Icons.cloud_upload_outlined),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _modelsTab() {
    final models = widget.repository.aiModels;
    return _Surface(
      action: FilledButton.icon(
        onPressed: () => _editModel(null),
        icon: const Icon(Icons.add),
        label: const Text('新增'),
      ),
      child: DataTable(
        columns: const [
          DataColumn(label: Text('能力')),
          DataColumn(label: Text('商家')),
          DataColumn(label: Text('模型')),
          DataColumn(label: Text('计费项')),
          DataColumn(label: Text('展示价')),
          DataColumn(label: Text('默认')),
          DataColumn(label: Text('状态')),
          DataColumn(label: Text('操作')),
        ],
        rows: [
          for (final item in models)
            DataRow(
              cells: [
                DataCell(Text(item.capabilityType)),
                DataCell(
                  Text(
                    item.providerName.isEmpty
                        ? item.providerCode
                        : item.providerName,
                  ),
                ),
                DataCell(Text('${item.modelName}\n${item.modelCode}')),
                DataCell(Text(item.chargeItemCode)),
                DataCell(Text('${item.unitPoints} / ${item.unitType}')),
                DataCell(Text(item.defaultFlag ? '是' : '否')),
                DataCell(Text(item.enabled ? '启用' : '停用')),
                DataCell(
                  IconButton(
                    tooltip: '编辑',
                    onPressed: () => _editModel(item),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _billingTab() {
    final items = widget.repository.billingItems;
    final bindings = widget.repository.billingBindings;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        _SectionHeader(
          title: '计费项',
          action: FilledButton.icon(
            onPressed: () => _editBillingItem(null),
            icon: const Icon(Icons.add),
            label: const Text('新增'),
          ),
        ),
        _TableFrame(
          child: DataTable(
            columns: const [
              DataColumn(label: Text('编码')),
              DataColumn(label: Text('名称')),
              DataColumn(label: Text('单位')),
              DataColumn(label: Text('单价')),
              DataColumn(label: Text('版本')),
              DataColumn(label: Text('状态')),
              DataColumn(label: Text('操作')),
            ],
            rows: [
              for (final item in items)
                DataRow(
                  cells: [
                    DataCell(Text(item.itemCode)),
                    DataCell(Text(item.itemName)),
                    DataCell(Text(item.unitType)),
                    DataCell(Text('${item.unitPoints}')),
                    DataCell(Text('v${item.pricingVersion}')),
                    DataCell(Text(item.enabled ? '启用' : '停用')),
                    DataCell(
                      Wrap(
                        spacing: 8,
                        children: [
                          IconButton(
                            tooltip: '编辑',
                            onPressed: () => _editBillingItem(item),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            tooltip: '改价',
                            onPressed: () => _changePrice(item),
                            icon: const Icon(Icons.price_change_outlined),
                          ),
                          IconButton(
                            tooltip: item.enabled ? '停用' : '启用',
                            onPressed: () => _toggleBillingItem(item),
                            icon: Icon(
                              item.enabled
                                  ? Icons.pause_circle_outline
                                  : Icons.play_circle_outline,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _SectionHeader(
          title: '固定动作绑定',
          action: FilledButton.icon(
            onPressed: () => _editBinding(null),
            icon: const Icon(Icons.add),
            label: const Text('新增'),
          ),
        ),
        _TableFrame(
          child: DataTable(
            columns: const [
              DataColumn(label: Text('动作编码')),
              DataColumn(label: Text('动作名称')),
              DataColumn(label: Text('计费项')),
              DataColumn(label: Text('单价')),
              DataColumn(label: Text('状态')),
              DataColumn(label: Text('操作')),
            ],
            rows: [
              for (final item in bindings)
                DataRow(
                  cells: [
                    DataCell(Text(item.bindingKey)),
                    DataCell(Text(item.bindingName)),
                    DataCell(Text(item.chargeItemCode)),
                    DataCell(Text('${item.unitPoints} / ${item.unitType}')),
                    DataCell(Text(item.status == 1 ? '启用' : '停用')),
                    DataCell(
                      IconButton(
                        tooltip: '编辑',
                        onPressed: () => _editBinding(item),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _ordersTab() {
    final orders = widget.repository.chargeOrders;
    return _Surface(
      action: IconButton(
        tooltip: '刷新',
        onPressed: _load,
        icon: const Icon(Icons.refresh),
      ),
      child: DataTable(
        columns: const [
          DataColumn(label: Text('订单号')),
          DataColumn(label: Text('用户')),
          DataColumn(label: Text('场景')),
          DataColumn(label: Text('状态')),
          DataColumn(label: Text('积分')),
          DataColumn(label: Text('创建时间')),
          DataColumn(label: Text('操作')),
        ],
        rows: [
          for (final item in orders)
            DataRow(
              cells: [
                DataCell(Text(item.orderNo)),
                DataCell(Text('${item.userId}')),
                DataCell(Text(item.sceneName)),
                DataCell(Text(item.status)),
                DataCell(Text('${item.totalPoints}')),
                DataCell(
                  Text(
                    item.createdAt == null ? '-' : formatDate(item.createdAt!),
                  ),
                ),
                DataCell(
                  IconButton(
                    tooltip: '详情',
                    onPressed: () => _showOrder(item.orderNo),
                    icon: const Icon(Icons.receipt_long_outlined),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Future<void> _editProvider(AiModelProvider? item) async {
    final saved = await showDialog<AiModelProvider>(
      context: context,
      builder: (_) => _ProviderDialog(item: item),
    );
    if (saved == null) return;
    await _run(() => widget.repository.saveAiModelProvider(saved));
  }

  Future<void> _uploadLogo(AiModelProvider item) async {
    final picked = await FilePicker.pickFiles(
      type: FileType.image,
      withData: true,
    );
    final file = picked?.files.single;
    final bytes = file?.bytes;
    if (file == null || bytes == null) return;
    await _run(
      () => widget.repository.uploadAiModelProviderLogo(
        providerCode: item.providerCode,
        bytes: bytes,
        filename: file.name,
      ),
    );
  }

  Future<void> _editModel(AiModelConfig? item) async {
    final saved = await showDialog<AiModelConfig>(
      context: context,
      builder: (_) => _ModelDialog(
        item: item,
        sceneOptions: widget.repository.aiModelSceneOptions(
          current: item?.sceneCode ?? '',
        ),
      ),
    );
    if (saved == null) return;
    await _run(() => widget.repository.saveAiModel(saved));
  }

  Future<void> _editBillingItem(PointBillingItem? item) async {
    final saved = await showDialog<PointBillingItem>(
      context: context,
      builder: (_) => _BillingItemDialog(item: item),
    );
    if (saved == null) return;
    await _run(() => widget.repository.saveBillingItem(saved));
  }

  Future<void> _changePrice(PointBillingItem item) async {
    final result = await showDialog<_PriceChange>(
      context: context,
      builder: (_) => _PriceDialog(item: item),
    );
    if (result == null) return;
    await _run(
      () => widget.repository.changeBillingItemPrice(
        item: item,
        unitPoints: result.unitPoints,
        reason: result.reason,
      ),
    );
  }

  Future<void> _toggleBillingItem(PointBillingItem item) async {
    await _run(
      () => widget.repository.changeBillingItemStatus(
        item: item,
        status: item.enabled ? 0 : 1,
      ),
    );
  }

  Future<void> _editBinding(PointBillingBinding? item) async {
    final saved = await showDialog<PointBillingBinding>(
      context: context,
      builder: (_) => _BindingDialog(item: item),
    );
    if (saved == null) return;
    await _run(() => widget.repository.saveBillingBinding(saved));
  }

  Future<void> _showOrder(String orderNo) async {
    final detail = await widget.repository.chargeOrderDetail(orderNo);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(detail.orderNo),
        content: SizedBox(
          width: 720,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${detail.sceneName} · ${detail.status} · ${detail.totalPoints} 积分',
              ),
              const SizedBox(height: 16),
              for (final line in detail.lines)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text('${line.providerName} ${line.modelName}'),
                  subtitle: Text(
                    '${line.chargeItemName} v${line.pricingVersion} × ${line.quantity}',
                  ),
                  trailing: Text('${line.subtotalPoints}'),
                ),
              const Divider(),
              for (final batch in detail.batches)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(batch.batchNo),
                  subtitle: Text(batch.status),
                  trailing: Text('${batch.totalPoints}'),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }

  Future<void> _run(Future<Object?> Function() action) async {
    try {
      await action();
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('已保存')));
      }
    } catch (exception) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(readableError(exception))));
      }
    }
  }
}

class _Surface extends StatelessWidget {
  const _Surface({required this.child, required this.action});

  final Widget child;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Align(alignment: Alignment.centerRight, child: action),
        const SizedBox(height: 12),
        _TableFrame(child: child),
      ],
    );
  }
}

class _TableFrame extends StatelessWidget {
  const _TableFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(8),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: child,
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.action});

  final String title;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const Spacer(),
        action,
      ],
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) {
      return const CircleAvatar(
        radius: 16,
        child: Icon(Icons.storefront, size: 18),
      );
    }
    return ClipOval(
      child: Image.network(
        url,
        width: 32,
        height: 32,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => const CircleAvatar(
          radius: 16,
          child: Icon(Icons.storefront, size: 18),
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('重试'),
          ),
        ],
      ),
    );
  }
}

class _ProviderDialog extends StatefulWidget {
  const _ProviderDialog({required this.item});

  final AiModelProvider? item;

  @override
  State<_ProviderDialog> createState() => _ProviderDialogState();
}

class _ProviderDialogState extends State<_ProviderDialog> {
  late final TextEditingController code = TextEditingController(
    text: widget.item?.providerCode ?? '',
  );
  late final TextEditingController name = TextEditingController(
    text: widget.item?.providerName ?? '',
  );
  late final TextEditingController logo = TextEditingController(
    text: widget.item?.logoUrl ?? '',
  );
  late final TextEditingController sort = TextEditingController(
    text: '${widget.item?.sortOrder ?? 0}',
  );
  bool enabled = true;

  @override
  void initState() {
    super.initState();
    enabled = widget.item?.enabled ?? true;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.item == null ? '新增商家' : '编辑商家'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: code,
              decoration: const InputDecoration(labelText: '商家编码'),
            ),
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: '商家名称'),
            ),
            TextField(
              controller: logo,
              decoration: const InputDecoration(labelText: 'Logo URL'),
            ),
            TextField(
              controller: sort,
              decoration: const InputDecoration(labelText: '排序'),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: enabled,
              onChanged: (value) => setState(() => enabled = value),
              title: const Text('启用'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(onPressed: _submit, child: const Text('保存')),
      ],
    );
  }

  void _submit() {
    Navigator.of(context).pop(
      AiModelProvider(
        id: widget.item?.id ?? '',
        providerCode: code.text.trim(),
        providerName: name.text.trim(),
        logoUrl: logo.text.trim(),
        status: enabled ? 1 : 0,
        sortOrder: int.tryParse(sort.text.trim()) ?? 0,
        remark: widget.item?.remark ?? '',
      ),
    );
  }
}

class _ModelDialog extends StatefulWidget {
  const _ModelDialog({required this.item, required this.sceneOptions});

  final AiModelConfig? item;
  final List<AiModelSceneOption> sceneOptions;

  @override
  State<_ModelDialog> createState() => _ModelDialogState();
}

class _ModelDialogState extends State<_ModelDialog> {
  late final TextEditingController capability = TextEditingController(
    text: widget.item?.capabilityType ?? 'IMAGE',
  );
  late final TextEditingController provider = TextEditingController(
    text: widget.item?.providerCode ?? '',
  );
  late final TextEditingController model = TextEditingController(
    text: widget.item?.modelCode ?? '',
  );
  late final TextEditingController name = TextEditingController(
    text: widget.item?.modelName ?? '',
  );
  late final TextEditingController params = TextEditingController(
    text: widget.item?.paramsJson ?? '{}',
  );
  late final TextEditingController itemCode = TextEditingController(
    text: widget.item?.chargeItemCode ?? '',
  );
  late final TextEditingController sort = TextEditingController(
    text: '${widget.item?.sortOrder ?? 0}',
  );
  bool enabled = true;
  bool defaultFlag = false;
  String? sceneCode;
  String? sceneError;

  @override
  void initState() {
    super.initState();
    enabled = widget.item?.enabled ?? true;
    defaultFlag = widget.item?.defaultFlag ?? false;
    final current = widget.item?.sceneCode ?? '';
    sceneCode = current.isEmpty ? null : current;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.item == null ? '新增模型' : '编辑模型'),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              key: const ValueKey('ai-model-scene'),
              initialValue: sceneCode,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: '业务场景',
                errorText: sceneError,
                helperText: widget.sceneOptions.isEmpty
                    ? '暂无可选场景，请先在“计费项与绑定”里新增计费项'
                    : null,
              ),
              items: [
                for (final option in widget.sceneOptions)
                  DropdownMenuItem(
                    value: option.code,
                    child: Text(option.label, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) => setState(() {
                sceneCode = value;
                sceneError = null;
              }),
            ),
            TextField(
              controller: capability,
              decoration: const InputDecoration(labelText: '能力类型'),
            ),
            TextField(
              controller: provider,
              decoration: const InputDecoration(labelText: '商家编码'),
            ),
            TextField(
              controller: model,
              decoration: const InputDecoration(labelText: '模型编码'),
            ),
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: '模型名称'),
            ),
            TextField(
              controller: itemCode,
              decoration: const InputDecoration(labelText: '计费项编码'),
            ),
            TextField(
              controller: params,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(labelText: '参数 JSON'),
            ),
            TextField(
              controller: sort,
              decoration: const InputDecoration(labelText: '排序'),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: defaultFlag,
              onChanged: (value) =>
                  setState(() => defaultFlag = value ?? false),
              title: const Text('默认模型'),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: enabled,
              onChanged: (value) => setState(() => enabled = value),
              title: const Text('启用'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(onPressed: _submit, child: const Text('保存')),
      ],
    );
  }

  void _submit() {
    final scene = sceneCode?.trim() ?? '';
    if (scene.isEmpty) {
      setState(() => sceneError = '请选择业务场景');
      return;
    }
    Navigator.of(context).pop(
      AiModelConfig(
        id: widget.item?.id ?? '',
        sceneCode: scene,
        capabilityType: capability.text.trim().toUpperCase(),
        providerCode: provider.text.trim(),
        providerName: widget.item?.providerName ?? '',
        providerLogoUrl: widget.item?.providerLogoUrl ?? '',
        modelCode: model.text.trim(),
        modelName: name.text.trim(),
        paramsJson: params.text.trim().isEmpty ? '{}' : params.text.trim(),
        chargeItemCode: itemCode.text.trim(),
        chargeItemName: widget.item?.chargeItemName ?? '',
        unitType: widget.item?.unitType ?? '',
        unitPoints: widget.item?.unitPoints ?? 0,
        pricingVersion: widget.item?.pricingVersion ?? 1,
        defaultFlag: defaultFlag,
        enabled: enabled,
        sortOrder: int.tryParse(sort.text.trim()) ?? 0,
        remark: widget.item?.remark ?? '',
      ),
    );
  }
}

class _BillingItemDialog extends StatefulWidget {
  const _BillingItemDialog({required this.item});

  final PointBillingItem? item;

  @override
  State<_BillingItemDialog> createState() => _BillingItemDialogState();
}

class _BillingItemDialogState extends State<_BillingItemDialog> {
  late final TextEditingController code = TextEditingController(
    text: widget.item?.itemCode ?? '',
  );
  late final TextEditingController name = TextEditingController(
    text: widget.item?.itemName ?? '',
  );
  late final TextEditingController unit = TextEditingController(
    text: widget.item?.unitType ?? 'PER_REQUEST',
  );
  late final TextEditingController points = TextEditingController(
    text: '${widget.item?.unitPoints ?? 0}',
  );
  bool enabled = true;

  @override
  void initState() {
    super.initState();
    enabled = widget.item?.enabled ?? true;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.item == null ? '新增计费项' : '编辑计费项'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: code,
              decoration: const InputDecoration(labelText: '计费项编码'),
            ),
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: '计费项名称'),
            ),
            TextField(
              controller: unit,
              decoration: const InputDecoration(labelText: '单位类型'),
            ),
            TextField(
              controller: points,
              decoration: const InputDecoration(labelText: '单位积分'),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: enabled,
              onChanged: (value) => setState(() => enabled = value),
              title: const Text('启用'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(onPressed: _submit, child: const Text('保存')),
      ],
    );
  }

  void _submit() {
    Navigator.of(context).pop(
      PointBillingItem(
        id: widget.item?.id ?? '',
        itemCode: code.text.trim(),
        itemName: name.text.trim(),
        unitType: unit.text.trim().toUpperCase(),
        unitPoints: int.tryParse(points.text.trim()) ?? 0,
        pricingVersion: widget.item?.pricingVersion ?? 1,
        status: enabled ? 1 : 0,
        remark: widget.item?.remark ?? '',
      ),
    );
  }
}

class _PriceDialog extends StatefulWidget {
  const _PriceDialog({required this.item});

  final PointBillingItem item;

  @override
  State<_PriceDialog> createState() => _PriceDialogState();
}

class _PriceDialogState extends State<_PriceDialog> {
  late final TextEditingController points = TextEditingController(
    text: '${widget.item.unitPoints}',
  );
  late final TextEditingController reason = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('${widget.item.itemName} 改价'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: points,
              decoration: const InputDecoration(labelText: '新单位积分'),
            ),
            TextField(
              controller: reason,
              decoration: const InputDecoration(labelText: '改价原因'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(
            _PriceChange(
              unitPoints:
                  int.tryParse(points.text.trim()) ?? widget.item.unitPoints,
              reason: reason.text.trim(),
            ),
          ),
          child: const Text('保存'),
        ),
      ],
    );
  }
}

class _BindingDialog extends StatefulWidget {
  const _BindingDialog({required this.item});

  final PointBillingBinding? item;

  @override
  State<_BindingDialog> createState() => _BindingDialogState();
}

class _BindingDialogState extends State<_BindingDialog> {
  late final TextEditingController key = TextEditingController(
    text: widget.item?.bindingKey ?? '',
  );
  late final TextEditingController name = TextEditingController(
    text: widget.item?.bindingName ?? '',
  );
  late final TextEditingController itemCode = TextEditingController(
    text: widget.item?.chargeItemCode ?? '',
  );
  bool enabled = true;

  @override
  void initState() {
    super.initState();
    enabled = widget.item?.status != 0;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.item == null ? '新增绑定' : '编辑绑定'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: key,
              decoration: const InputDecoration(labelText: '动作编码'),
            ),
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: '动作名称'),
            ),
            TextField(
              controller: itemCode,
              decoration: const InputDecoration(labelText: '计费项编码'),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: enabled,
              onChanged: (value) => setState(() => enabled = value),
              title: const Text('启用'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(onPressed: _submit, child: const Text('保存')),
      ],
    );
  }

  void _submit() {
    Navigator.of(context).pop(
      PointBillingBinding(
        id: widget.item?.id ?? '',
        bindingKey: key.text.trim(),
        bindingName: name.text.trim(),
        chargeItemCode: itemCode.text.trim(),
        chargeItemName: widget.item?.chargeItemName ?? '',
        unitType: widget.item?.unitType ?? '',
        unitPoints: widget.item?.unitPoints ?? 0,
        pricingVersion: widget.item?.pricingVersion ?? 1,
        status: enabled ? 1 : 0,
        remark: widget.item?.remark ?? '',
      ),
    );
  }
}

class _PriceChange {
  const _PriceChange({required this.unitPoints, required this.reason});

  final int unitPoints;
  final String reason;
}
