import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const sidebarColor = Color(0xFFFFFFFF);
const pageBackground = Color(0xFFF5F7FB);
const primaryBlue = Color(0xFF315EFB);
const inkColor = Color(0xFF0B183A);
const mutedText = Color(0xFF667494);
const lineColor = Color(0xFFE4E9F2);
const softBlue = Color(0xFFEEF2FF);

ThemeData buildAdminTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: primaryBlue,
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: pageBackground,
    visualDensity: VisualDensity.compact,
    dividerTheme: const DividerThemeData(color: lineColor, thickness: 1),
    textTheme: ThemeData.light().textTheme.apply(
      bodyColor: inkColor,
      displayColor: inkColor,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: lineColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: lineColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: primaryBlue, width: 1.2),
      ),
      hintStyle: const TextStyle(
        color: Color(0xFF8A8FA3),
        fontWeight: FontWeight.w600,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: lineColor),
      ),
    ),
    dataTableTheme: const DataTableThemeData(
      headingRowColor: WidgetStatePropertyAll(Color(0xFFF7F9FC)),
      dataRowMinHeight: 48,
      dataRowMaxHeight: 58,
      dividerThickness: 0.6,
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: inkColor,
        side: const BorderSide(color: lineColor),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      ),
    ),
  );
}

class AdminScrollBehavior extends MaterialScrollBehavior {
  const AdminScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
    PointerDeviceKind.unknown,
  };
}

Color semanticColor(String value) {
  final upper = value.toUpperCase();
  if (value.contains('失败') ||
      value.contains('异常') ||
      value.contains('不通过') ||
      value.contains('删除') ||
      value.contains('取消') ||
      upper.contains('FAILED') ||
      upper.contains('REJECTED') ||
      upper.contains('DELETED') ||
      upper.contains('CANCEL')) {
    return const Color(0xFFE11D48);
  }
  if (value.contains('隐藏') || upper.contains('HIDDEN')) {
    return const Color(0xFF9333EA);
  }
  if (value.contains('冻结') ||
      value.contains('暂停') ||
      value.contains('过期') ||
      value.contains('待支付') ||
      value.contains('待审核') ||
      upper.contains('PENDING') ||
      upper.contains('GENERATING') ||
      upper.contains('PAUSED') ||
      upper.contains('EXPIRED')) {
    return const Color(0xFFD97706);
  }
  if (value.contains('已发送') || upper.contains('SENT')) {
    return primaryBlue;
  }
  if (value.contains('正常') ||
      value.contains('生效') ||
      value.contains('会员中') ||
      value.contains('已验证') ||
      value.contains('已支付') ||
      upper.contains('ACTIVE') ||
      upper.contains('PAID') ||
      upper.contains('VERIFIED')) {
    return const Color(0xFF16A34A);
  }
  return const Color(0xFF64748B);
}

class StatusTag extends StatelessWidget {
  const StatusTag(this.label, {super.key, this.color});

  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final resolved = color ?? semanticColor(label);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: resolved.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: resolved,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class AdminPageHeader extends StatelessWidget {
  const AdminPageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.actions = const <Widget>[],
  });

  final String title;
  final String subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final heading = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: inkColor,
                fontSize: 26,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: const TextStyle(
                color: mutedText,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        );
        if (constraints.maxWidth < 760 || actions.isEmpty) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              heading,
              if (actions.isNotEmpty) ...[
                const SizedBox(height: 14),
                Wrap(spacing: 10, runSpacing: 10, children: actions),
              ],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: heading),
            Wrap(spacing: 10, runSpacing: 10, children: actions),
          ],
        );
      },
    );
  }
}

class SummaryMetricCard extends StatelessWidget {
  const SummaryMetricCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.delta,
    this.deltaLabel,
    this.accent = primaryBlue,
    this.width = 220,
  });

  final String label;
  final String value;
  final IconData icon;
  final double? delta;
  final String? deltaLabel;
  final Color accent;
  final double width;

  @override
  Widget build(BuildContext context) {
    final positive = (delta ?? 0) >= 0;
    return SizedBox(
      width: width,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(icon, color: accent, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: const TextStyle(
                            color: mutedText,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          value,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: inkColor,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (delta != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(
                      positive ? Icons.arrow_upward : Icons.arrow_downward,
                      size: 14,
                      color: positive
                          ? const Color(0xFF079455)
                          : const Color(0xFFD92D20),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '${(delta!.abs() * 100).toStringAsFixed(1)}%',
                      style: TextStyle(
                        color: positive
                            ? const Color(0xFF079455)
                            : const Color(0xFFD92D20),
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        deltaLabel ?? '',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: mutedText, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class ShellCard extends StatelessWidget {
  const ShellCard({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
    this.padding = const EdgeInsets.all(24),
  });

  final String title;
  final Widget child;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: inkColor,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 22),
            child,
          ],
        ),
      ),
    );
  }
}

class FilterCard extends StatelessWidget {
  const FilterCard({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ShellCard(
      title: title,
      child: Wrap(spacing: 14, runSpacing: 14, children: children),
    );
  }
}

class FilterTextField extends StatelessWidget {
  const FilterTextField({
    super.key,
    required this.controller,
    required this.hint,
    this.width = 240,
    this.keyboardType,
    this.inputFormatters,
  });

  final TextEditingController controller;
  final String hint;
  final double width;
  final TextInputType? keyboardType;

  /// 可选输入限制，例如只允许数字的用户号输入框。
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: 48,
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        decoration: InputDecoration(hintText: hint),
      ),
    );
  }
}

class LabeledFilterTextField extends StatelessWidget {
  const LabeledFilterTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.helper,
    this.width = 240,
    this.keyboardType,
    this.inputFormatters,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? helper;
  final double width;
  final TextInputType? keyboardType;

  /// 可选输入限制，透传给内部输入框。
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: mutedText,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
          if (helper != null) ...[
            const SizedBox(height: 4),
            Text(
              helper!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF98A2B3),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 8),
          FilterTextField(
            controller: controller,
            hint: hint ?? label,
            width: width,
            keyboardType: keyboardType,
            inputFormatters: inputFormatters,
          ),
        ],
      ),
    );
  }
}

class DatePickerField extends StatelessWidget {
  const DatePickerField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    this.helper,
    this.width = 260,
    this.endOfDay = false,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final String? helper;
  final double width;
  final bool endOfDay;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: mutedText,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
          if (helper != null) ...[
            const SizedBox(height: 4),
            Text(
              helper!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF98A2B3),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 8),
          SizedBox(
            height: 48,
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) {
                final hasValue = value.text.trim().isNotEmpty;
                return TextField(
                  controller: controller,
                  readOnly: true,
                  onTap: () => _pickDate(context),
                  decoration: InputDecoration(
                    hintText: hint,
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (hasValue)
                          IconButton(
                            tooltip: '清空日期',
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () => controller.clear(),
                          ),
                        const Icon(Icons.calendar_month_outlined),
                        const SizedBox(width: 10),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    final current = DateTime.tryParse(controller.text.trim());
    final now = DateTime.now();
    final initialDate = current ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10),
      locale: const Locale('zh', 'CN'),
    );
    if (picked == null) {
      return;
    }
    controller.text = _dateTimeValue(picked, endOfDay: endOfDay);
  }
}

class LabeledFilterSelect<T> extends StatelessWidget {
  const LabeledFilterSelect({
    super.key,
    required this.value,
    required this.label,
    required this.items,
    required this.onChanged,
    this.hint,
    this.helper,
    this.width = 220,
  });

  final T? value;
  final String label;
  final String? hint;
  final String? helper;
  final List<DropdownMenuItem<T?>> items;
  final ValueChanged<T?> onChanged;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: mutedText,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
          if (helper != null) ...[
            const SizedBox(height: 4),
            Text(
              helper!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF98A2B3),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 8),
          FilterSelect<T>(
            value: value,
            hint: hint ?? label,
            items: items,
            onChanged: onChanged,
            width: width,
          ),
        ],
      ),
    );
  }
}

String _dateTimeValue(DateTime date, {required bool endOfDay}) {
  final suffix = endOfDay ? '23:59:59' : '00:00:00';
  return '${_two(date.year, width: 4)}-${_two(date.month)}-${_two(date.day)}T$suffix';
}

String _two(int value, {int width = 2}) => value.toString().padLeft(width, '0');

class FilterSelect<T> extends StatelessWidget {
  const FilterSelect({
    super.key,
    required this.value,
    required this.hint,
    required this.items,
    required this.onChanged,
    this.width = 220,
  });

  final T? value;
  final String hint;
  final List<DropdownMenuItem<T?>> items;
  final ValueChanged<T?> onChanged;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: 48,
      child: DropdownButtonFormField<T?>(
        initialValue: value,
        decoration: InputDecoration(hintText: hint),
        items: items,
        onChanged: onChanged,
      ),
    );
  }
}

class PrimaryActionButton extends StatelessWidget {
  const PrimaryActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.danger = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: danger ? const Color(0xFFE11D48) : primaryBlue,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 18),
        ),
        onPressed: onPressed,
        icon: Icon(icon, size: 20),
        label: Text(label),
      ),
    );
  }
}

class SecondaryActionButton extends StatelessWidget {
  const SecondaryActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: icon == null ? const SizedBox.shrink() : Icon(icon, size: 20),
        label: Text(label),
      ),
    );
  }
}

class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({
    super.key,
    required this.tabs,
    required this.selected,
    required this.onChanged,
  });

  final List<String> tabs;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEDEDF1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var index = 0; index < tabs.length; index++)
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => onChanged(index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: selected == index ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  tabs[index],
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: selected == index
                        ? inkColor
                        : const Color(0xFF374151),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class AdminDataTable extends StatefulWidget {
  const AdminDataTable({
    super.key,
    required this.columns,
    required this.rows,
    this.minWidth = 1000,
  });

  final List<String> columns;
  final List<DataRow> rows;
  final double minWidth;

  @override
  State<AdminDataTable> createState() => _AdminDataTableState();
}

class _AdminDataTableState extends State<AdminDataTable> {
  late final ScrollController _horizontalController;

  @override
  void initState() {
    super.initState();
    _horizontalController = ScrollController();
  }

  @override
  void dispose() {
    _horizontalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scrollbar(
      controller: _horizontalController,
      interactive: true,
      thumbVisibility: true,
      trackVisibility: true,
      scrollbarOrientation: ScrollbarOrientation.bottom,
      child: SingleChildScrollView(
        controller: _horizontalController,
        scrollDirection: Axis.horizontal,
        primary: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: widget.minWidth),
          child: DataTable(
            headingTextStyle: const TextStyle(
              color: inkColor,
              fontWeight: FontWeight.w900,
              fontSize: 14,
            ),
            dataTextStyle: const TextStyle(
              color: inkColor,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
            columns: [
              for (final column in widget.columns)
                DataColumn(label: Text(column)),
            ],
            rows: widget.rows,
          ),
        ),
      ),
    );
  }
}

class DetailRow extends StatelessWidget {
  const DetailRow(this.label, this.value, {super.key, this.valueWidget});

  final String label;
  final String value;
  final Widget? valueWidget;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(label, style: const TextStyle(color: mutedText)),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child:
                  valueWidget ??
                  SelectableText(
                    value,
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class DetailSection extends StatelessWidget {
  const DetailSection({
    super.key,
    required this.title,
    required this.children,
    this.trailing,
  });

  final String title;
  final List<Widget> children;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class DrawerScaffold extends StatelessWidget {
  const DrawerScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    this.footer,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 24, 18, 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(subtitle, style: const TextStyle(color: mutedText)),
                  ],
                ),
              ),
              IconButton(
                tooltip: '关闭',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
            children: children,
          ),
        ),
        if (footer != null) ...[
          const Divider(height: 1),
          Padding(padding: const EdgeInsets.all(18), child: footer!),
        ],
      ],
    );
  }
}

Future<T?> showRightDrawer<T>(
  BuildContext context, {
  required Widget child,
  double width = 520,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: '关闭',
    barrierColor: Colors.black.withValues(alpha: 0.48),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (context, animation, secondaryAnimation) {
      return Align(
        alignment: Alignment.centerRight,
        child: Material(
          color: Colors.white,
          child: SizedBox(
            width: math.min(width, MediaQuery.of(context).size.width * 0.92),
            height: double.infinity,
            child: child,
          ),
        ),
      );
    },
    transitionBuilder: (context, animation, _, child) {
      return SlideTransition(
        position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
            .animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
            ),
        child: child,
      );
    },
  );
}

class ErrorBanner extends StatelessWidget {
  const ErrorBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Color(0xFFB91C1C)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Color(0xFF991B1B)),
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Center(
        child: Text(label, style: const TextStyle(color: mutedText)),
      ),
    );
  }
}

class TrendChart extends StatelessWidget {
  const TrendChart({
    super.key,
    required this.title,
    required this.labels,
    required this.values,
    required this.color,
    this.bar = false,
  });

  final String title;
  final List<String> labels;
  final List<double> values;
  final Color color;
  final bool bar;

  @override
  Widget build(BuildContext context) {
    return ShellCard(
      title: title,
      child: SizedBox(
        height: 250,
        child: CustomPaint(
          painter: _TrendChartPainter(
            labels: labels,
            values: values,
            color: color,
            bar: bar,
          ),
        ),
      ),
    );
  }
}

class _TrendChartPainter extends CustomPainter {
  const _TrendChartPainter({
    required this.labels,
    required this.values,
    required this.color,
    required this.bar,
  });

  final List<String> labels;
  final List<double> values;
  final Color color;
  final bool bar;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) {
      return;
    }
    const left = 54.0;
    const right = 18.0;
    const top = 18.0;
    const bottom = 42.0;
    final width = size.width - left - right;
    final height = size.height - top - bottom;
    final maxValue = math.max(values.reduce(math.max), 1);
    final axisPaint = Paint()
      ..color = const Color(0xFFD1D5DB)
      ..strokeWidth = 1;
    final gridPaint = Paint()
      ..color = const Color(0xFFE5E7EB)
      ..strokeWidth = 1;
    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    );

    for (var i = 0; i <= 4; i++) {
      final y = top + height - height * i / 4;
      canvas.drawLine(Offset(left, y), Offset(left + width, y), gridPaint);
      textPainter.text = TextSpan(
        text: (maxValue * i / 4).round().toString(),
        style: const TextStyle(color: Color(0xFF737373), fontSize: 12),
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(left - textPainter.width - 8, y - 8));
    }

    canvas.drawLine(Offset(left, top), Offset(left, top + height), axisPaint);
    canvas.drawLine(
      Offset(left, top + height),
      Offset(left + width, top + height),
      axisPaint,
    );

    final step = values.length == 1 ? width : width / (values.length - 1);
    final points = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = left + step * i;
      final y = top + height - (values[i] / maxValue) * height;
      points.add(Offset(x, y));
      if (i < labels.length) {
        textPainter.text = TextSpan(
          text: labels[i],
          style: const TextStyle(color: Color(0xFF737373), fontSize: 12),
        );
        textPainter.layout();
        textPainter.paint(
          canvas,
          Offset(x - textPainter.width / 2, top + height + 14),
        );
      }
    }

    if (bar) {
      final barWidth = math.max(18.0, step * 0.62);
      final paint = Paint()..color = color;
      for (final point in points) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              point.dx - barWidth / 2,
              point.dy,
              barWidth,
              top + height - point.dy,
            ),
            const Radius.circular(3),
          ),
          paint,
        );
      }
      return;
    }

    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    final fillPaint = Paint()
      ..color = color.withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    final area = Path.from(path)
      ..lineTo(points.last.dx, top + height)
      ..lineTo(points.first.dx, top + height)
      ..close();
    canvas.drawPath(area, fillPaint);
    canvas.drawPath(path, linePaint);

    final dotPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    final dotBorder = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    for (final point in points) {
      canvas.drawCircle(point, 4, dotPaint);
      canvas.drawCircle(point, 4, dotBorder);
    }
  }

  @override
  bool shouldRepaint(covariant _TrendChartPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.labels != labels ||
        oldDelegate.color != color ||
        oldDelegate.bar != bar;
  }
}
