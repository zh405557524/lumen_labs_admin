import 'package:flutter/material.dart';

import '../../core/admin_ui.dart';
import '../../core/api_client.dart';
import '../../core/formatters.dart';
import '../../data/admin_repository.dart';
import '../../models/admin_models.dart';
import '../page_helpers.dart';

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  final keywordController = TextEditingController();
  final userController = TextEditingController();
  final fromController = TextEditingController();
  final toController = TextEditingController();
  PageResult<AdminPaymentOrderRecord>? result;
  String? status;
  String? productType;
  String? channel;
  String? error;
  int page = 1;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    keywordController.dispose();
    userController.dispose();
    fromController.dispose();
    toController.dispose();
    super.dispose();
  }

  Future<void> _load({int? targetPage}) async {
    setState(() {
      loading = true;
      error = null;
      page = targetPage ?? page;
    });
    try {
      final loaded = await widget.repository.api.adminOrders(
        page: page,
        pageSize: 20,
        keyword: keywordController.text.trim(),
        userId: userController.text.trim(),
        status: status,
        productType: productType,
        channel: channel,
        createdFrom: DateTime.tryParse(fromController.text.trim()),
        createdTo: DateTime.tryParse(toController.text.trim()),
      );
      if (mounted) setState(() => result = loaded);
    } catch (value) {
      if (mounted) setState(() => error = readableError(value));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _showDetail(AdminPaymentOrderRecord item) async {
    try {
      final detail = await widget.repository.api.adminOrderDetail(item.orderNo);
      if (!mounted) return;
      await showRightDrawer<void>(
        context,
        width: 620,
        child: DrawerScaffold(
          title: '订单详情',
          subtitle: detail.orderNo,
          children: [
            DetailSection(
              title: '商品快照',
              children: [
                DetailRow('商品:', detail.productName),
                DetailRow('商品编码:', detail.productCode),
                DetailRow('商品类型:', detail.productType),
                DetailRow(
                  '金额:',
                  widget.repository.selectedAppCode == 'melodeer'
                      ? formatStorePrice(detail.storePrice)
                      : '${detail.currency} ${(detail.amountCents / 100).toStringAsFixed(2)}',
                ),
              ],
            ),
            DetailSection(
              title: '支付信息',
              children: [
                DetailRow('渠道:', detail.channel),
                DetailRow('状态:', detail.status),
                DetailRow('渠道订单:', detail.providerOrderNo),
                DetailRow('创建时间:', formatDate(detail.createdAt)),
                DetailRow('支付时间:', formatDate(detail.paidAt)),
                DetailRow('到期时间:', formatDate(detail.expiresAt)),
              ],
            ),
            DetailSection(
              title: '用户信息',
              children: [
                DetailRow('用户 ID:', detail.userId),
                DetailRow('手机号:', detail.userPhoneMasked),
                DetailRow('用户状态:', detail.userStatus),
                DetailRow('用户侧隐藏:', detail.hiddenFromUser ? '是' : '否'),
              ],
            ),
          ],
        ),
      );
    } catch (value) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(readableError(value))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      children: [
        FilterCard(
          title: '筛选订单',
          children: [
            FilterTextField(controller: keywordController, hint: '订单号 / 渠道订单号'),
            FilterTextField(controller: userController, hint: '用户 ID'),
            _select(
              value: status,
              hint: '全部状态',
              options: const [
                'PENDING',
                'PAID',
                'FAILED',
                'CANCELLED',
                'CLOSED',
                'EXPIRED',
              ],
              onChanged: (value) => setState(() => status = value),
            ),
            _select(
              value: productType,
              hint: '全部商品类型',
              options: const ['MEMBERSHIP', 'POINTS'],
              onChanged: (value) => setState(() => productType = value),
            ),
            _select(
              value: channel,
              hint: '全部渠道',
              options: const ['IOS', 'GOOGLE_PLAY', 'WX', 'ZFB', 'ZFB_WEB'],
              onChanged: (value) => setState(() => channel = value),
            ),
            FilterTextField(
              controller: fromController,
              hint: '开始时间 ISO-8601',
              width: 220,
            ),
            FilterTextField(
              controller: toController,
              hint: '结束时间 ISO-8601',
              width: 220,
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
          title: '订单列表（${result?.total ?? 0}）',
          trailing: loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
          child: (result?.items.isEmpty ?? true) && !loading
              ? const EmptyState(label: '暂无订单')
              : Column(
                  children: [
                    AdminDataTable(
                      minWidth: 1280,
                      columns: const [
                        '订单号',
                        '用户',
                        '商品',
                        '金额',
                        '渠道',
                        '状态',
                        '用户侧隐藏',
                        '创建时间',
                        '操作',
                      ],
                      rows: [
                        for (final order
                            in result?.items ??
                                const <AdminPaymentOrderRecord>[])
                          DataRow(
                            cells: [
                              DataCell(SelectableText(order.orderNo)),
                              DataCell(
                                Text(
                                  '${order.userPhoneMasked}\n${order.userId}',
                                ),
                              ),
                              DataCell(
                                Text(
                                  '${order.productName}\n${order.productType}',
                                ),
                              ),
                              DataCell(
                                Text(
                                  widget.repository.selectedAppCode ==
                                          'melodeer'
                                      ? formatStorePrice(order.storePrice)
                                      : '${order.currency} ${(order.amountCents / 100).toStringAsFixed(2)}',
                                ),
                              ),
                              DataCell(Text(order.channel)),
                              DataCell(StatusTag(order.status)),
                              DataCell(Text(order.hiddenFromUser ? '是' : '否')),
                              DataCell(Text(formatDate(order.createdAt))),
                              actionCell([
                                textAction('详情', () => _showDetail(order)),
                              ]),
                            ],
                          ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton(
                            onPressed: loading || page <= 1
                                ? null
                                : () => _load(targetPage: page - 1),
                            child: const Text('上一页'),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Text('第 $page 页'),
                          ),
                          OutlinedButton(
                            onPressed: loading || result?.hasMore != true
                                ? null
                                : () => _load(targetPage: page + 1),
                            child: const Text('下一页'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _select({
    required String? value,
    required String hint,
    required List<String> options,
    required ValueChanged<String?> onChanged,
  }) {
    return SizedBox(
      width: 180,
      child: DropdownButtonFormField<String?>(
        initialValue: value,
        decoration: InputDecoration(hintText: hint),
        items: [
          DropdownMenuItem(value: null, child: Text(hint)),
          for (final option in options)
            DropdownMenuItem(value: option, child: Text(option)),
        ],
        onChanged: onChanged,
      ),
    );
  }
}
