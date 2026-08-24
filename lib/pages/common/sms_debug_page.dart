import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/admin_ui.dart';
import '../../core/formatters.dart';
import '../../data/admin_repository.dart';
import '../../models/admin_models.dart';
import '../page_helpers.dart';

class SmsDebugPage extends StatefulWidget {
  const SmsDebugPage({
    super.key,
    required this.repository,
    required this.environment,
  });

  final AdminRepository repository;
  final EnvironmentType environment;

  @override
  State<SmsDebugPage> createState() => _SmsDebugPageState();
}

class _SmsDebugPageState extends State<SmsDebugPage> {
  final phone = TextEditingController(text: '13812345678');
  String scene = '登录';
  SmsRecord? result;
  bool loading = true;
  List<SmsRecord> records = [];

  @override
  void initState() {
    super.initState();
    _loadRecords();
  }

  @override
  void dispose() {
    phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            border: Border.all(color: const Color(0xFFBFDBFE)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline, color: Color(0xFF1D4ED8)),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  '仅后台创建的测试用户会通过本地验证码通道发送，并在这里展示明文；普通用户或第三方短信记录会继续隐藏验证码。',
                  style: TextStyle(
                    color: Color(0xFF1E40AF),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
        ShellCard(
          title: '手机号验证码查询',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  FilterTextField(
                    controller: phone,
                    hint: '请输入手机号',
                    width: 320,
                  ),
                  FilterSelect<String>(
                    value: scene,
                    hint: '验证码场景',
                    items: const [
                      DropdownMenuItem(value: '登录', child: Text('登录')),
                    ],
                    onChanged: (value) =>
                        setState(() => scene = value ?? scene),
                    width: 320,
                  ),
                  PrimaryActionButton(
                    label: '查询最新验证码',
                    icon: Icons.search,
                    onPressed: _query,
                  ),
                  SecondaryActionButton(
                    label: '重新加载',
                    icon: Icons.refresh,
                    onPressed: loading ? null : _loadRecords,
                  ),
                ],
              ),
              if (result != null) ...[
                const SizedBox(height: 24),
                _ResultCard(record: result!, hideCode: !result!.codeVisible),
              ],
            ],
          ),
        ),
        ShellCard(
          title: '验证码发送记录',
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : widget.repository.smsDataError != null
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ErrorBanner(message: widget.repository.smsDataError!),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: SecondaryActionButton(
                        label: '重新加载',
                        onPressed: _loadRecords,
                      ),
                    ),
                  ],
                )
              : records.isEmpty
              ? const EmptyState(label: '暂无验证码发送记录')
              : AdminDataTable(
                  minWidth: 1540,
                  columns: const [
                    '记录ID',
                    '手机号',
                    '验证码',
                    '场景',
                    '发送渠道',
                    '状态',
                    '过期时间',
                    '验证时间',
                    '请求IP',
                    '设备ID',
                    '创建时间',
                    '操作',
                  ],
                  rows: [
                    for (final record in records)
                      DataRow(
                        cells: [
                          DataCell(Text(record.id)),
                          DataCell(SelectableText(record.phone)),
                          DataCell(_codeDisplay(record)),
                          DataCell(StatusTag(record.scene)),
                          DataCell(StatusTag(record.channel)),
                          DataCell(StatusTag(record.status)),
                          DataCell(Text(formatDate(record.expiresAt))),
                          DataCell(Text(formatDate(record.verifiedAt))),
                          DataCell(Text(record.requestIp)),
                          DataCell(Text(record.deviceId)),
                          DataCell(Text(formatDate(record.createdAt))),
                          actionCell([
                            textAction('查看详情', () => _showDetail(record)),
                          ]),
                        ],
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  Future<void> _loadRecords() async {
    setState(() => loading = true);
    final loaded = await widget.repository.loadSmsRecords();
    if (!mounted) {
      return;
    }
    setState(() {
      records = loaded;
      loading = false;
    });
  }

  Future<void> _query() async {
    final normalized = phone.text.trim();
    setState(() => loading = true);
    final loaded = await widget.repository.loadSmsRecords(phone: normalized);
    if (!mounted) {
      return;
    }
    final latest = widget.repository.latestSms(normalized, scene);
    setState(() {
      records = loaded;
      result = latest;
      loading = false;
    });
    if (latest == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('未查询到该手机号的登录验证码')));
    }
  }

  Widget _codeDisplay(SmsRecord record) {
    final textColor = record.codeVisible ? primaryBlue : mutedText;
    return Row(
      children: [
        Text(
          record.codeVisible ? record.code : '******',
          style: TextStyle(color: textColor, fontWeight: FontWeight.w900),
        ),
        if (record.codeVisible)
          IconButton(
            tooltip: '复制验证码',
            onPressed: () => _copy(record.code),
            icon: const Icon(Icons.copy, size: 16),
          ),
      ],
    );
  }

  Future<void> _copy(String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('已复制')));
    }
  }

  void _showDetail(SmsRecord record) {
    showRightDrawer<void>(
      context,
      width: 560,
      child: DrawerScaffold(
        title: '验证码详情',
        subtitle: record.id,
        footer: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: record.codeVisible ? () => _copy(record.code) : null,
                child: const Text('复制验证码'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                onPressed: () => _copy(record.phone),
                child: const Text('复制手机号'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('关闭'),
              ),
            ),
          ],
        ),
        children: [
          DetailSection(
            title: '基础信息',
            children: [
              DetailRow('记录ID:', record.id),
              DetailRow('手机号:', record.phone),
              DetailRow('验证码:', record.codeVisible ? record.code : '******'),
              DetailRow('场景:', record.scene),
              DetailRow(
                '状态:',
                record.status,
                valueWidget: StatusTag(record.status),
              ),
            ],
          ),
          DetailSection(
            title: '时间信息',
            children: [
              DetailRow('创建时间:', formatDate(record.createdAt)),
              DetailRow('过期时间:', formatDate(record.expiresAt)),
              DetailRow('验证时间:', formatDate(record.verifiedAt)),
            ],
          ),
          DetailSection(
            title: '请求信息',
            children: [
              DetailRow('请求IP:', record.requestIp),
              DetailRow('设备ID:', record.deviceId),
              DetailRow('发送渠道:', record.channel),
            ],
          ),
          DetailSection(
            title: '调试信息',
            children: [
              DetailRow('失败原因:', record.failureReason ?? '-'),
              DetailRow('剩余有效时间:', _remaining(record)),
            ],
          ),
        ],
      ),
    );
  }

  String _remaining(SmsRecord record) {
    if (record.expiresAt == null) {
      return '-';
    }
    final seconds = record.expiresAt!.difference(DateTime.now()).inSeconds;
    if (seconds <= 0) {
      return '已过期';
    }
    return '${seconds ~/ 60}分${seconds % 60}秒';
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.record, required this.hideCode});

  final SmsRecord record;
  final bool hideCode;

  @override
  Widget build(BuildContext context) {
    final seconds = record.expiresAt?.difference(DateTime.now()).inSeconds ?? 0;
    final remaining = seconds <= 0
        ? '已过期'
        : '${seconds ~/ 60}分${seconds % 60}秒';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: lineColor),
      ),
      child: Wrap(
        spacing: 28,
        runSpacing: 18,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _Field('手机号', record.phone),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              hideCode ? '******' : record.code,
              style: const TextStyle(
                color: primaryBlue,
                fontSize: 28,
                fontWeight: FontWeight.w900,
                letterSpacing: 0,
              ),
            ),
          ),
          _Field('状态', record.status),
          _Field('剩余有效时间', remaining),
          _Field('发送渠道', record.channel),
          _Field('创建时间', formatDate(record.createdAt)),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(color: mutedText)),
        const SizedBox(height: 6),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w900)),
      ],
    );
  }
}
