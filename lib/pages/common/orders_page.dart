import 'package:flutter/material.dart';

import '../../core/admin_ui.dart';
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
  final orderNo = TextEditingController();
  final phone = TextEditingController();
  final userId = TextEditingController();
  final createdRange = TextEditingController();
  String? status;
  String? channel;
  String? productType;

  @override
  void dispose() {
    orderNo.dispose();
    phone.dispose();
    userId.dispose();
    createdRange.dispose();
    super.dispose();
  }

  List<AdminOrder> get filtered {
    return widget.repository.orders.where((order) {
      return (orderNo.text.trim().isEmpty ||
              order.orderNo.contains(orderNo.text.trim())) &&
          (phone.text.trim().isEmpty ||
              order.phone.contains(phone.text.trim())) &&
          (userId.text.trim().isEmpty ||
              order.userId.contains(userId.text.trim())) &&
          (status == null || order.status == status) &&
          (channel == null || order.channel == channel) &&
          (productType == null || order.productType == productType);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      children: [
        FilterCard(
          title: '订单筛选',
          children: [
            FilterTextField(controller: orderNo, hint: '订单号'),
            FilterTextField(controller: phone, hint: '手机号'),
            FilterTextField(controller: userId, hint: '用户ID'),
            FilterSelect<String>(
              value: status,
              hint: '订单状态',
              items: const [
                DropdownMenuItem(value: null, child: Text('全部状态')),
                DropdownMenuItem(value: '已支付', child: Text('已支付')),
                DropdownMenuItem(value: '待支付', child: Text('待支付')),
                DropdownMenuItem(value: '支付失败', child: Text('支付失败')),
              ],
              onChanged: (value) => setState(() => status = value),
            ),
            FilterSelect<String>(
              value: channel,
              hint: '支付渠道',
              items: const [
                DropdownMenuItem(value: null, child: Text('全部渠道')),
                DropdownMenuItem(value: '微信支付', child: Text('微信支付')),
                DropdownMenuItem(value: '支付宝', child: Text('支付宝')),
              ],
              onChanged: (value) => setState(() => channel = value),
            ),
            FilterSelect<String>(
              value: productType,
              hint: '商品类型',
              items: const [
                DropdownMenuItem(value: null, child: Text('全部类型')),
                DropdownMenuItem(value: '会员套餐', child: Text('会员套餐')),
                DropdownMenuItem(value: '积分商品', child: Text('积分商品')),
              ],
              onChanged: (value) => setState(() => productType = value),
            ),
            FilterTextField(controller: createdRange, hint: '创建时间范围'),
            PrimaryActionButton(
              label: '搜索',
              icon: Icons.search,
              onPressed: () => setState(() {}),
            ),
            SecondaryActionButton(
              label: '重置',
              onPressed: () {
                orderNo.clear();
                phone.clear();
                userId.clear();
                createdRange.clear();
                setState(() {
                  status = null;
                  channel = null;
                  productType = null;
                });
              },
            ),
          ],
        ),
        ShellCard(
          title: '订单列表',
          child: AdminDataTable(
            minWidth: 1520,
            columns: const [
              '订单号',
              '用户ID',
              '手机号',
              '商品名称',
              '商品类型',
              '订单金额',
              '订单状态',
              '支付渠道',
              '创建时间',
              '支付时间',
              '操作',
            ],
            rows: [
              for (final order in filtered)
                DataRow(
                  cells: [
                    DataCell(Text(order.orderNo)),
                    DataCell(Text(order.userId)),
                    DataCell(Text(maskPhone(order.phone))),
                    DataCell(Text(order.productName)),
                    DataCell(StatusTag(order.productType)),
                    DataCell(Text(moneyFromCents(order.amountCents))),
                    DataCell(StatusTag(order.status)),
                    DataCell(Text(order.channel)),
                    DataCell(Text(formatDate(order.createdAt))),
                    DataCell(Text(formatDate(order.paidAt))),
                    actionCell([
                      iconAction(
                        Icons.visibility_outlined,
                        '查看详情',
                        () => _showDetail(order),
                      ),
                    ]),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  void _showDetail(AdminOrder order) {
    final user = widget.repository.userById(order.userId);
    showRightDrawer<void>(
      context,
      width: 560,
      child: DrawerScaffold(
        title: '订单详情',
        subtitle: order.orderNo,
        children: [
          DetailSection(
            title: '订单信息',
            children: [
              DetailRow('订单号:', order.orderNo),
              DetailRow('商品名称:', order.productName),
              DetailRow('商品类型:', order.productType),
              DetailRow('订单金额:', moneyFromCents(order.amountCents)),
              DetailRow(
                '订单状态:',
                order.status,
                valueWidget: StatusTag(order.status),
              ),
            ],
          ),
          DetailSection(
            title: '用户信息',
            children: [
              DetailRow('用户ID:', order.userId),
              DetailRow('手机号:', maskPhone(order.phone)),
              DetailRow('昵称:', user?.nickname ?? '-'),
            ],
          ),
          DetailSection(
            title: '支付信息',
            children: [
              DetailRow('支付渠道:', order.channel),
              DetailRow('渠道单号:', order.providerOrderNo),
              DetailRow('支付时间:', formatDate(order.paidAt)),
            ],
          ),
          DetailSection(
            title: '状态流转',
            children: [_TimelineText(text: orderTimeLine(order))],
          ),
        ],
      ),
    );
  }
}

class _TimelineText extends StatelessWidget {
  const _TimelineText({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: lineColor),
      ),
      child: Text(text, style: const TextStyle(height: 1.7)),
    );
  }
}
