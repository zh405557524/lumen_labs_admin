import 'package:flutter/material.dart';

import '../../core/admin_ui.dart';
import '../../core/api_client.dart';
import '../../data/admin_repository.dart';
import '../../models/admin_models.dart';
import '../page_helpers.dart';

class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  PageResult<AdminProductRecord>? result;
  String? type;
  int? status;
  String? error;
  int page = 1;
  bool loading = true;
  bool submitting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({int? targetPage}) async {
    setState(() {
      loading = true;
      error = null;
      page = targetPage ?? page;
    });
    try {
      final loaded = await widget.repository.api.adminProducts(
        page: page,
        pageSize: 20,
        productType: type,
        status: status,
      );
      if (mounted) setState(() => result = loaded);
    } catch (value) {
      if (mounted) setState(() => error = readableError(value));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _edit([AdminProductRecord? original]) async {
    final product = await showDialog<AdminProductRecord>(
      context: context,
      builder: (_) => _ProductDialog(
        original: original,
        appCode: widget.repository.selectedAppCode,
      ),
    );
    if (product == null || submitting) return;
    await _submit(() async {
      await widget.repository.api.saveAdminProduct(
        product,
        creating: original == null,
      );
      await _load();
    }, original == null ? '商品已创建' : '商品已更新');
  }

  Future<void> _disable(AdminProductRecord product) async {
    final reason = await askReason(
      context,
      title: '停用商品',
      message: '商品停用后将不再对客户端售卖，但不会影响历史订单。目标：${product.productName}',
      confirmLabel: '确认停用',
      danger: true,
    );
    if (reason == null || submitting) return;
    await _submit(() async {
      await widget.repository.api.disableAdminProducts([product.id]);
      await _load();
    }, '商品已停用');
  }

  Future<void> _delete(AdminProductRecord product) async {
    if (!widget.repository.isSuperAdmin) return;
    final reason = await askReason(
      context,
      title: '物理删除商品',
      message:
          '仅允许删除未被订单引用的商品记录。目标：${product.productName}（${product.productCode}）',
      confirmLabel: '确认物理删除',
      danger: true,
    );
    if (reason == null || submitting) return;
    await _submit(() async {
      await widget.repository.api.deleteAdminProduct(product.id);
      await _load();
    }, '商品已删除');
  }

  Future<void> _submit(Future<void> Function() action, String success) async {
    setState(() => submitting = true);
    try {
      await action();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(success)));
    } catch (value) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(readableError(value))));
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      children: [
        FilterCard(
          title: '筛选商品',
          children: [
            SizedBox(
              width: 200,
              child: DropdownButtonFormField<String?>(
                initialValue: type,
                decoration: const InputDecoration(hintText: '全部商品类型'),
                items: const [
                  DropdownMenuItem(value: null, child: Text('全部商品类型')),
                  DropdownMenuItem(value: 'MEMBERSHIP', child: Text('会员')),
                  DropdownMenuItem(value: 'POINTS', child: Text('积分')),
                ],
                onChanged: (value) => setState(() => type = value),
              ),
            ),
            SizedBox(
              width: 180,
              child: DropdownButtonFormField<int?>(
                initialValue: status,
                decoration: const InputDecoration(hintText: '全部状态'),
                items: const [
                  DropdownMenuItem(value: null, child: Text('全部状态')),
                  DropdownMenuItem(value: 1, child: Text('启用')),
                  DropdownMenuItem(value: 0, child: Text('停用')),
                ],
                onChanged: (value) => setState(() => status = value),
              ),
            ),
            FilledButton.icon(
              onPressed: loading ? null : () => _load(targetPage: 1),
              icon: const Icon(Icons.search),
              label: const Text('查询'),
            ),
          ],
        ),
        if (error != null) ErrorBanner(message: error!),
        ShellCard(
          title: '商品列表（${result?.total ?? 0}）',
          trailing: FilledButton.icon(
            onPressed: submitting ? null : () => _edit(),
            icon: const Icon(Icons.add),
            label: const Text('新增商品'),
          ),
          child: (result?.items.isEmpty ?? true) && !loading
              ? const EmptyState(label: '暂无商品')
              : Column(
                  children: [
                    AdminDataTable(
                      minWidth: 1240,
                      columns: const [
                        '商品',
                        '类型',
                        '购买方式',
                        '价格',
                        '会员天数',
                        '积分数量',
                        '优先级',
                        '状态',
                        '来源',
                        '操作',
                      ],
                      rows: [
                        for (final product
                            in result?.items ?? const <AdminProductRecord>[])
                          DataRow(
                            cells: [
                              DataCell(
                                Text(
                                  '${product.productName}\n${product.productCode}',
                                ),
                              ),
                              DataCell(Text(product.productType)),
                              DataCell(Text(product.purchaseType)),
                              DataCell(
                                Text(
                                  '¥${(product.amountCents / 100).toStringAsFixed(2)}',
                                ),
                              ),
                              DataCell(Text('${product.vipDays}')),
                              DataCell(Text('${product.pointsAmount}')),
                              DataCell(Text('${product.priority}')),
                              DataCell(
                                StatusTag(product.enabled ? '启用' : '停用'),
                              ),
                              DataCell(Text(product.source)),
                              actionCell([
                                textAction(
                                  '编辑',
                                  product.editable && !submitting
                                      ? () => _edit(product)
                                      : () {},
                                ),
                                if (product.enabled)
                                  textAction(
                                    '停用',
                                    submitting
                                        ? () {}
                                        : () => _disable(product),
                                    danger: true,
                                  ),
                                if (widget.repository.isSuperAdmin)
                                  textAction(
                                    '物理删除',
                                    submitting ? () {} : () => _delete(product),
                                    danger: true,
                                  ),
                              ]),
                            ],
                          ),
                      ],
                    ),
                    _ProductPager(
                      page: page,
                      hasMore: result?.hasMore == true,
                      busy: loading,
                      onPage: (value) => _load(targetPage: value),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _ProductDialog extends StatefulWidget {
  const _ProductDialog({required this.original, required this.appCode});

  final AdminProductRecord? original;
  final String appCode;

  @override
  State<_ProductDialog> createState() => _ProductDialogState();
}

class _ProductDialogState extends State<_ProductDialog> {
  late final TextEditingController code;
  late final TextEditingController name;
  late final TextEditingController amount;
  late final TextEditingController priority;
  late final TextEditingController vipDays;
  late final TextEditingController points;
  late final TextEditingController cycleDays;
  late String productType;
  late String purchaseType;
  late bool requiresSubscription;
  late int status;

  @override
  void initState() {
    super.initState();
    final item = widget.original;
    code = TextEditingController(text: item?.productCode ?? '');
    name = TextEditingController(text: item?.productName ?? '');
    amount = TextEditingController(text: '${item?.amountCents ?? 0}');
    priority = TextEditingController(text: '${item?.priority ?? 0}');
    vipDays = TextEditingController(text: '${item?.vipDays ?? 0}');
    points = TextEditingController(text: '${item?.pointsAmount ?? 0}');
    cycleDays = TextEditingController(text: '${item?.pointsCycleDays ?? ''}');
    productType = item?.productType ?? 'MEMBERSHIP';
    purchaseType = item?.purchaseType ?? 'SUBSCRIPTION';
    requiresSubscription = item?.requiresActiveSubscription ?? false;
    status = item?.status ?? 1;
  }

  @override
  void dispose() {
    code.dispose();
    name.dispose();
    amount.dispose();
    priority.dispose();
    vipDays.dispose();
    points.dispose();
    cycleDays.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final original = widget.original;
    return AlertDialog(
      title: Text(original == null ? '新增商品' : '编辑商品'),
      content: SizedBox(
        width: 620,
        child: SingleChildScrollView(
          child: Column(
            children: [
              TextField(
                controller: code,
                enabled:
                    original == null ||
                    !original.immutableFields.contains('productCode'),
                decoration: const InputDecoration(labelText: '商品编码'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: '商品名称'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: productType,
                      decoration: const InputDecoration(labelText: '商品类型'),
                      items: const [
                        DropdownMenuItem(
                          value: 'MEMBERSHIP',
                          child: Text('会员'),
                        ),
                        DropdownMenuItem(value: 'POINTS', child: Text('积分')),
                      ],
                      onChanged: (value) => setState(() {
                        productType = value ?? productType;
                        if (productType == 'POINTS') {
                          purchaseType = 'CONSUMABLE';
                          requiresSubscription = true;
                        } else if (purchaseType == 'CONSUMABLE') {
                          purchaseType = 'SUBSCRIPTION';
                          requiresSubscription = false;
                        }
                      }),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: purchaseType,
                      decoration: const InputDecoration(labelText: '购买方式'),
                      items: const [
                        DropdownMenuItem(
                          value: 'CONSUMABLE',
                          child: Text('消耗型'),
                        ),
                        DropdownMenuItem(
                          value: 'SUBSCRIPTION',
                          child: Text('自动续订订阅'),
                        ),
                        DropdownMenuItem(
                          value: 'NON_RENEWING_SUBSCRIPTION',
                          child: Text('非自动续费会员'),
                        ),
                      ],
                      onChanged: (value) =>
                          setState(() => purchaseType = value ?? purchaseType),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _numberField(amount, '金额（分）')),
                  const SizedBox(width: 10),
                  Expanded(child: _numberField(priority, '优先级')),
                  const SizedBox(width: 10),
                  Expanded(child: _numberField(vipDays, '会员天数')),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _numberField(points, '积分数量')),
                  const SizedBox(width: 10),
                  Expanded(child: _numberField(cycleDays, '积分周期天数（可空）')),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: requiresSubscription,
                title: const Text('要求已有有效订阅'),
                onChanged: (value) =>
                    setState(() => requiresSubscription = value),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: status == 1,
                title: const Text('启用商品'),
                onChanged: (value) => setState(() => status = value ? 1 : 0),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () {
            if (code.text.trim().isEmpty || name.text.trim().isEmpty) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('请填写商品编码和名称')));
              return;
            }
            Navigator.of(context).pop(
              AdminProductRecord(
                id: original?.id ?? '',
                appCode: original?.appCode ?? widget.appCode,
                productCode: code.text.trim(),
                productName: name.text.trim(),
                productType: productType,
                purchaseType: purchaseType,
                requiresActiveSubscription: requiresSubscription,
                amountCents: int.tryParse(amount.text.trim()) ?? 0,
                priority: int.tryParse(priority.text.trim()) ?? 0,
                vipDays: int.tryParse(vipDays.text.trim()) ?? 0,
                pointsAmount: int.tryParse(points.text.trim()) ?? 0,
                pointsCycleDays: int.tryParse(cycleDays.text.trim()),
                status: status,
                source: original?.source ?? 'ADMIN',
                persisted: original?.persisted ?? false,
                editable: original?.editable ?? true,
                immutableFields: original?.immutableFields ?? const [],
                publishedAt: original?.publishedAt,
                createdAt: original?.createdAt,
                updatedAt: original?.updatedAt,
              ),
            );
          },
          child: const Text('保存'),
        ),
      ],
    );
  }

  Widget _numberField(TextEditingController controller, String label) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: label),
    );
  }
}

class _ProductPager extends StatelessWidget {
  const _ProductPager({
    required this.page,
    required this.hasMore,
    required this.busy,
    required this.onPage,
  });

  final int page;
  final bool hasMore;
  final bool busy;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          OutlinedButton(
            onPressed: busy || page <= 1 ? null : () => onPage(page - 1),
            child: const Text('上一页'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Text('第 $page 页'),
          ),
          OutlinedButton(
            onPressed: busy || !hasMore ? null : () => onPage(page + 1),
            child: const Text('下一页'),
          ),
        ],
      ),
    );
  }
}
