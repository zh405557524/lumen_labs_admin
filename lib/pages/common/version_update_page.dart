import 'package:flutter/material.dart';

import '../../core/admin_ui.dart';
import '../../core/api_client.dart';
import '../../data/admin_repository.dart';
import '../../models/admin_models.dart';
import '../page_helpers.dart';

/// 后台版本更新配置页。
class VersionUpdatePage extends StatefulWidget {
  const VersionUpdatePage({super.key, required this.repository});

  /// 后台数据仓库，负责读取与保存 app.version_policy。
  final AdminRepository repository;

  @override
  State<VersionUpdatePage> createState() => _VersionUpdatePageState();
}

class _VersionUpdatePageState extends State<VersionUpdatePage> {
  bool loading = true;
  bool saving = false;
  String? error;
  bool enabled = false;
  int selected = 0;
  VersionUpdatePolicy policy = VersionUpdatePolicy.defaults;
  String actionType = 'DOWNLOAD_APK';
  bool forceUpdate = false;

  final latestVersionName = TextEditingController();
  final latestVersionCode = TextEditingController();
  final minSupportedVersionCode = TextEditingController();
  final downloadUrl = TextEditingController();
  final storeUrl = TextEditingController();
  final title = TextEditingController();
  final message = TextEditingController();
  final releaseNotes = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadPolicy();
  }

  @override
  void dispose() {
    latestVersionName.dispose();
    latestVersionCode.dispose();
    minSupportedVersionCode.dispose();
    downloadUrl.dispose();
    storeUrl.dispose();
    title.dispose();
    message.dispose();
    releaseNotes.dispose();
    super.dispose();
  }

  Future<void> _loadPolicy() async {
    setState(() {
      loading = true;
      error = null;
    });
    String? nextError;
    try {
      final loaded = await widget.repository.loadVersionUpdatePolicy();
      policy = loaded;
      enabled = loaded.enabled;
      selected = 0;
      _fillChannel(loaded.androidOffice);
    } catch (exception) {
      nextError = readableError(exception);
    } finally {
      if (mounted) {
        setState(() {
          error = nextError;
          loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      children: [
        if (error != null) ErrorBanner(message: error!),
        ShellCard(
          title: '版本更新配置',
          trailing: SecondaryActionButton(
            label: '重新加载',
            icon: Icons.refresh,
            onPressed: loading || saving ? null : _loadPolicy,
          ),
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        '启用版本更新检查',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                      subtitle: const Text(
                        '关闭后 App 手动检查和登录检查都会返回无更新。',
                        style: TextStyle(
                          color: mutedText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      value: enabled,
                      onChanged: saving
                          ? null
                          : (value) => setState(() => enabled = value),
                    ),
                    const SizedBox(height: 18),
                    SegmentedTabs(
                      tabs: const ['Android 官方', 'Android 应用商店', 'iOS'],
                      selected: selected,
                      onChanged: saving ? (_) {} : _selectTab,
                    ),
                    const SizedBox(height: 20),
                    _channelForm(),
                    const SizedBox(height: 22),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: PrimaryActionButton(
                        label: saving ? '保存中' : '保存配置',
                        icon: Icons.save_outlined,
                        onPressed: saving ? null : _savePolicy,
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _channelForm() {
    final ios = selected == 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            LabeledFilterTextField(
              controller: latestVersionName,
              label: '最新版本号',
              hint: '例如 1.2.0',
              width: 180,
            ),
            LabeledFilterTextField(
              controller: latestVersionCode,
              label: '最新 versionCode',
              hint: '例如 120',
              width: 180,
              keyboardType: TextInputType.number,
            ),
            LabeledFilterTextField(
              controller: minSupportedVersionCode,
              label: '最低可用 versionCode',
              hint: '低于该值强更',
              width: 210,
              keyboardType: TextInputType.number,
            ),
            _actionSelect(disabled: ios),
            _forceSwitch(),
          ],
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            LabeledFilterTextField(
              controller: downloadUrl,
              label: 'APK 下载地址',
              hint: '官方渠道下载安装时必填',
              helper: ios ? 'iOS 不使用' : null,
              width: 420,
            ),
            LabeledFilterTextField(
              controller: storeUrl,
              label: ios ? 'App Store 地址' : '应用商店地址',
              hint: ios ? 'https://apps.apple.com/...' : 'market:// 或 https://',
              width: 420,
            ),
          ],
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            LabeledFilterTextField(
              controller: title,
              label: '弹框标题',
              width: 260,
            ),
            LabeledFilterTextField(
              controller: message,
              label: '弹框内容',
              width: 560,
            ),
            _notesField(),
          ],
        ),
      ],
    );
  }

  Widget _actionSelect({required bool disabled}) {
    return SizedBox(
      width: 210,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '升级方式',
            style: TextStyle(
              color: mutedText,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: disabled ? 'APP_STORE' : actionType,
            items: const [
              DropdownMenuItem(value: 'DOWNLOAD_APK', child: Text('下载 APK')),
              DropdownMenuItem(value: 'APP_STORE', child: Text('跳应用商店')),
            ],
            onChanged: disabled || saving
                ? null
                : (value) {
                    if (value == null) {
                      return;
                    }
                    setState(() => actionType = value);
                  },
          ),
        ],
      ),
    );
  }

  Widget _forceSwitch() {
    return SizedBox(
      width: 180,
      height: 78,
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text(
          '强制更新',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        value: forceUpdate,
        onChanged: saving
            ? null
            : (value) => setState(() => forceUpdate = value),
      ),
    );
  }

  Widget _notesField() {
    return SizedBox(
      width: 560,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '更新说明',
            style: TextStyle(
              color: mutedText,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: releaseNotes,
            maxLines: 5,
            decoration: const InputDecoration(
              hintText: '每行一条，例如：\n修复生成失败问题\n优化作品列表',
            ),
          ),
        ],
      ),
    );
  }

  void _selectTab(int value) {
    if (value == selected) {
      return;
    }
    final current = _channelFromFields(showMessage: false);
    if (current != null) {
      policy = _policyWithChannel(policy, selected, current);
    }
    setState(() {
      selected = value;
      _fillChannel(_channelFor(policy, selected));
    });
  }

  Future<void> _savePolicy() async {
    final current = _channelFromFields(showMessage: true);
    if (current == null) {
      return;
    }
    final nextPolicy = _policyWithChannel(
      policy.copyWith(enabled: enabled),
      selected,
      current,
    );
    setState(() => saving = true);
    try {
      final saved = await widget.repository.saveVersionUpdatePolicy(nextPolicy);
      policy = saved;
      enabled = saved.enabled;
      _fillChannel(_channelFor(saved, selected));
      _showMessage('版本更新配置已保存');
    } catch (exception) {
      _showMessage(readableError(exception));
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  VersionChannelPolicy? _channelFromFields({required bool showMessage}) {
    final latestCode = int.tryParse(latestVersionCode.text.trim());
    final minCode = int.tryParse(minSupportedVersionCode.text.trim());
    if (latestCode == null || latestCode < 0) {
      if (showMessage) _showMessage('最新 versionCode 必须大于等于 0');
      return null;
    }
    if (minCode == null || minCode < 0) {
      if (showMessage) _showMessage('最低可用 versionCode 必须大于等于 0');
      return null;
    }
    final versionName = latestVersionName.text.trim();
    final resolvedAction = selected == 2 ? 'APP_STORE' : actionType;
    if (latestCode > 0 && versionName.isEmpty) {
      if (showMessage) _showMessage('配置新版本时必须填写最新版本号');
      return null;
    }
    if (latestCode > 0 &&
        resolvedAction == 'DOWNLOAD_APK' &&
        downloadUrl.text.trim().isEmpty) {
      if (showMessage) _showMessage('下载 APK 模式必须填写 APK 下载地址');
      return null;
    }
    if (latestCode > 0 &&
        resolvedAction == 'APP_STORE' &&
        storeUrl.text.trim().isEmpty) {
      if (showMessage) _showMessage('跳应用商店模式必须填写应用商店地址');
      return null;
    }

    return VersionChannelPolicy(
      latestVersionName: versionName,
      latestVersionCode: latestCode,
      minSupportedVersionCode: minCode,
      forceUpdate: forceUpdate,
      actionType: resolvedAction,
      downloadUrl: downloadUrl.text.trim(),
      storeUrl: storeUrl.text.trim(),
      title: title.text.trim().isEmpty ? '发现新版本' : title.text.trim(),
      message: message.text.trim().isEmpty ? '请升级到最新版本' : message.text.trim(),
      releaseNotes: releaseNotes.text
          .split('\n')
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList(),
    );
  }

  void _fillChannel(VersionChannelPolicy channel) {
    latestVersionName.text = channel.latestVersionName;
    latestVersionCode.text = '${channel.latestVersionCode}';
    minSupportedVersionCode.text = '${channel.minSupportedVersionCode}';
    forceUpdate = channel.forceUpdate;
    actionType = selected == 2 ? 'APP_STORE' : channel.actionType;
    downloadUrl.text = channel.downloadUrl;
    storeUrl.text = channel.storeUrl;
    title.text = channel.title;
    message.text = channel.message;
    releaseNotes.text = channel.releaseNotes.join('\n');
  }

  VersionChannelPolicy _channelFor(VersionUpdatePolicy policy, int tab) {
    return switch (tab) {
      0 => policy.androidOffice,
      1 => policy.androidStore,
      _ => policy.iosDefault,
    };
  }

  VersionUpdatePolicy _policyWithChannel(
    VersionUpdatePolicy policy,
    int tab,
    VersionChannelPolicy channel,
  ) {
    return switch (tab) {
      0 => policy.copyWith(androidOffice: channel),
      1 => policy.copyWith(androidStore: channel),
      _ => policy.copyWith(
        iosDefault: channel.copyWith(actionType: 'APP_STORE'),
      ),
    };
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
