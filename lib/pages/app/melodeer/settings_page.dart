import 'package:flutter/material.dart';

import '../../../core/admin_ui.dart';
import '../../../core/api_client.dart';
import '../../../data/admin_repository.dart';
import '../../../models/melodeer_models.dart';
import '../../page_helpers.dart';

/// 小鹿写歌参数设置页：最长等待、同时生成上限、帮写次数、作品上限、保留和清理天数、预警收件人和阈值。
/// 保存前校验取值范围（以后端校验为准），保存后提示已生效。
class MelodeerSettingsPage extends StatefulWidget {
  const MelodeerSettingsPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<MelodeerSettingsPage> createState() => _MelodeerSettingsPageState();
}

/// 一个整数字段：key、标题、说明、取值范围。
class _IntField {
  const _IntField(this.key, this.label, this.helper, this.min, this.max);

  final String key;
  final String label;
  final String helper;
  final int min;
  final int max;
}

const _generationFields = [
  _IntField('timeoutMinutes', '最长等待（分钟）', '超过判超时并退回积分', 5, 240),
  _IntField('maxRunning', '同时生成上限', '每个用户同时进行的任务数', 1, 100),
  _IntField('lyricDailyLimit', '帮写歌词每天次数', '每人每天（UTC 日）', 1, 1000),
  _IntField(
    'maxWorksPerUser',
    '每个账号最多保留几个作品',
    '没删、没过期的都算，生成中的也算；到了上限写歌、改编、导入都会提示删掉一些',
    1,
    100000,
  ),
  _IntField('retainDays', '作品保留天数', '成功后用户能看到多少天', 1, 3650),
  _IntField('purgeAfterDays', '保留期后清文件天数', '过保留期再过多少天删文件', 1, 3650),
];

const _alertFields = [
  _IntField('stuckGraceMinutes', '卡住宽限（分钟）', '超过最长等待再过多少分钟算卡住', 1, 1440),
  _IntField('failureRatePercent', '失败比例（%）', '最近 30 分钟失败比例超过多少', 1, 100),
  _IntField('failureMinCount', '最少失败数', '最近 30 分钟至少失败多少个', 1, 1000),
];

class _MelodeerSettingsPageState extends State<MelodeerSettingsPage> {
  final controllers = <String, TextEditingController>{
    for (final field in [..._generationFields, ..._alertFields])
      field.key: TextEditingController(),
  };
  final receiversController = TextEditingController();
  String? error;
  bool loading = true;
  bool saving = false;
  bool loaded = false;
  bool lyricTimelineEnabled = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final controller in controllers.values) {
      controller.dispose();
    }
    receiversController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      _fill(await widget.repository.api.melodeerSettings());
      if (mounted) setState(() => loaded = true);
    } catch (value) {
      if (mounted) {
        setState(() {
          loaded = false;
          error = readableError(value);
        });
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _fill(MelodeerSettings settings) {
    final values = {
      'timeoutMinutes': settings.timeoutMinutes,
      'maxRunning': settings.maxRunning,
      'lyricDailyLimit': settings.lyricDailyLimit,
      'maxWorksPerUser': settings.maxWorksPerUser,
      'retainDays': settings.retainDays,
      'purgeAfterDays': settings.purgeAfterDays,
      'stuckGraceMinutes': settings.stuckGraceMinutes,
      'failureRatePercent': settings.failureRatePercent,
      'failureMinCount': settings.failureMinCount,
    };
    values.forEach((key, value) => controllers[key]!.text = '$value');
    receiversController.text = settings.alertReceivers.join('\n');
    lyricTimelineEnabled = settings.lyricTimelineEnabled;
  }

  /// 前端基本校验，返回错误文案；通过返回 null。
  String? _validate(Map<String, int> values, List<String> receivers) {
    for (final field in [..._generationFields, ..._alertFields]) {
      final value = values[field.key];
      if (value == null || value < field.min || value > field.max) {
        return '${field.label}要填 ${field.min}～${field.max} 的整数';
      }
    }
    if (receivers.length > 20) return '预警收件人最多 20 个';
    final email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    for (final receiver in receivers) {
      if (!email.hasMatch(receiver)) return '收件人邮箱格式不对：$receiver';
    }
    return null;
  }

  Future<void> _save() async {
    final values = {
      for (final entry in controllers.entries)
        entry.key: int.tryParse(entry.value.text.trim()) ?? -1,
    };
    final receivers = receiversController.text
        .split(RegExp(r'[\s,，;；]+'))
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
    final invalid = _validate(values, receivers);
    if (invalid != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(invalid)));
      return;
    }
    setState(() => saving = true);
    try {
      final saved = await widget.repository.api.saveMelodeerSettings(
        MelodeerSettings(
          timeoutMinutes: values['timeoutMinutes']!,
          maxRunning: values['maxRunning']!,
          lyricDailyLimit: values['lyricDailyLimit']!,
          maxWorksPerUser: values['maxWorksPerUser']!,
          retainDays: values['retainDays']!,
          purgeAfterDays: values['purgeAfterDays']!,
          alertReceivers: receivers,
          stuckGraceMinutes: values['stuckGraceMinutes']!,
          failureRatePercent: values['failureRatePercent']!,
          failureMinCount: values['failureMinCount']!,
          lyricTimelineEnabled: lyricTimelineEnabled,
        ),
      );
      if (!mounted) return;
      setState(() => _fill(saved));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已保存，立即生效（等待时间、保留期对之后的新任务生效）')),
      );
    } catch (value) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('保存失败：${readableError(value)}')));
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading && !loaded) {
      return const PageBody(
        children: [
          SizedBox(
            height: 160,
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      );
    }
    if (!loaded) {
      return PageBody(
        children: [
          ErrorBanner(message: error ?? '加载失败'),
          Align(
            alignment: Alignment.centerLeft,
            child: SecondaryActionButton(
              label: '重新加载',
              icon: Icons.refresh,
              onPressed: _load,
            ),
          ),
        ],
      );
    }
    return PageBody(
      children: [
        ShellCard(
          title: '生成与作品',
          trailing: SecondaryActionButton(
            label: '重新加载',
            icon: Icons.refresh,
            onPressed: loading || saving ? null : _load,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 18,
                runSpacing: 18,
                children: [
                  for (final field in _generationFields) _field(field),
                ],
              ),
              const SizedBox(height: 18),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: lyricTimelineEnabled,
                onChanged: saving
                    ? null
                    : (value) => setState(() => lyricTimelineEnabled = value),
                title: const Text(
                  '生成后取逐句歌词时间轴',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
                subtitle: const Text(
                  '关掉后新作品不再取，已有的照常显示',
                  style: TextStyle(color: mutedText),
                ),
              ),
            ],
          ),
        ),
        ShellCard(
          title: '预警邮件',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                '每 5 分钟检查一次：任务卡住、最近 30 分钟大量失败、渠道余额不足或密钥失效；同一种 1 小时内只发一次。',
                style: TextStyle(color: mutedText, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 18,
                runSpacing: 18,
                children: [for (final field in _alertFields) _field(field)],
              ),
              const SizedBox(height: 18),
              const Text(
                '收件人（每行一个邮箱，最多 20 个）',
                style: TextStyle(
                  color: mutedText,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: 520,
                child: TextField(
                  controller: receiversController,
                  minLines: 3,
                  maxLines: 8,
                  decoration: const InputDecoration(
                    hintText: 'ops@example.com',
                  ),
                ),
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: PrimaryActionButton(
            label: saving ? '保存中…' : '保存',
            icon: Icons.save_outlined,
            onPressed: saving ? null : _save,
          ),
        ),
      ],
    );
  }

  Widget _field(_IntField field) {
    return LabeledFilterTextField(
      controller: controllers[field.key]!,
      label: field.label,
      helper: '${field.helper}（${field.min}～${field.max}）',
      width: field.key == 'maxWorksPerUser' ? 350 : 220,
      keyboardType: TextInputType.number,
    );
  }
}
