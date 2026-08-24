import 'package:flutter/material.dart';

import '../core/admin_ui.dart';
import '../core/formatters.dart';
import '../models/admin_models.dart';

class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: pageBackground,
      child: ListView(
        padding: const EdgeInsets.all(28),
        children: [
          for (var index = 0; index < children.length; index++) ...[
            if (index > 0) const SizedBox(height: 24),
            children[index],
          ],
        ],
      ),
    );
  }
}

Future<String?> askReason(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool danger = false,
}) {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(message, style: const TextStyle(color: mutedText)),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                maxLines: 3,
                decoration: const InputDecoration(hintText: '请输入操作原因'),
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
            style: danger
                ? FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFE11D48),
                  )
                : null,
            onPressed: () {
              final reason = controller.text.trim();
              if (reason.isEmpty) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('请填写操作原因')));
                return;
              }
              Navigator.of(context).pop(reason);
            },
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  ).whenComplete(controller.dispose);
}

DataCell tagCell(String label) => DataCell(StatusTag(label));

DataCell actionCell(List<Widget> children) {
  return DataCell(
    Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: children,
    ),
  );
}

Widget textAction(String label, VoidCallback onPressed, {bool danger = false}) {
  return TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      foregroundColor: danger ? const Color(0xFFE11D48) : primaryBlue,
      padding: const EdgeInsets.symmetric(horizontal: 8),
    ),
    child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
  );
}

Widget iconAction(
  IconData icon,
  String tooltip,
  VoidCallback onPressed, {
  bool danger = false,
}) {
  return IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    color: danger ? const Color(0xFFE11D48) : inkColor,
    icon: Icon(icon, size: 20),
  );
}

List<DropdownMenuItem<T?>> enumItems<T>(Map<T?, String> labels) {
  return [
    for (final entry in labels.entries)
      DropdownMenuItem<T?>(value: entry.key, child: Text(entry.value)),
  ];
}

String orderTimeLine(AdminOrder order) {
  final paid = order.paidAt == null ? '未支付' : formatDate(order.paidAt);
  return '创建：${formatDate(order.createdAt)}\n支付：$paid\n当前状态：${order.status}';
}
