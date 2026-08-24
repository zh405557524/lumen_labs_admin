import 'package:flutter/material.dart';

import '../../core/admin_ui.dart';
import '../../core/api_client.dart';
import '../../core/formatters.dart';
import '../../data/admin_repository.dart';
import '../page_helpers.dart';

class SystemPage extends StatefulWidget {
  const SystemPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<SystemPage> createState() => _SystemPageState();
}

class _SystemPageState extends State<SystemPage> {
  int tab = 0;
  final operator = TextEditingController();
  final module = TextEditingController();
  final object = TextEditingController();
  final ip = TextEditingController();
  bool _voiceLoaded = false;
  bool _voiceRefreshRunning = false;

  @override
  void dispose() {
    operator.dispose();
    module.dispose();
    object.dispose();
    ip.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      children: [
        SegmentedTabs(
          tabs: const ['管理员账号', '角色权限', '操作日志', '百度 VOD 音色'],
          selected: tab,
          onChanged: _selectTab,
        ),
        if (tab == 0)
          _admins()
        else if (tab == 1)
          _roles()
        else if (tab == 2)
          _logs()
        else
          _baiduVodVoices(),
      ],
    );
  }

  /// 切换系统管理页签。
  ///
  /// 首次进入“百度 VOD 音色”时自动读取数据库缓存，避免用户看到空白页。
  void _selectTab(int value) {
    setState(() => tab = value);
    if (value == 3) {
      _loadBaiduVodVoices();
    }
  }

  Widget _admins() {
    return ShellCard(
      title: '管理员列表',
      trailing: PrimaryActionButton(
        label: '新增管理员',
        icon: Icons.add,
        onPressed: () {},
      ),
      child: AdminDataTable(
        minWidth: 1060,
        columns: const ['管理员ID', '用户名', '姓名', '角色', '状态', '最后登录时间', '操作'],
        rows: [
          for (final admin in widget.repository.adminAccounts)
            DataRow(
              cells: [
                DataCell(Text(admin.id)),
                DataCell(Text(admin.username)),
                DataCell(Text(admin.name)),
                DataCell(StatusTag(admin.role)),
                DataCell(StatusTag(admin.status)),
                DataCell(Text(formatDate(admin.lastLoginAt))),
                actionCell([
                  textAction('编辑', () {}),
                  textAction('重置密码', () {}),
                ]),
              ],
            ),
        ],
      ),
    );
  }

  Widget _roles() {
    return ShellCard(
      title: '角色列表',
      trailing: PrimaryActionButton(
        label: '新增角色',
        icon: Icons.add,
        onPressed: () {},
      ),
      child: AdminDataTable(
        minWidth: 980,
        columns: const ['角色ID', '角色名称', '描述', '权限范围', '操作'],
        rows: [
          for (final role in widget.repository.roles)
            DataRow(
              cells: [
                DataCell(Text(role.id)),
                DataCell(Text(role.name)),
                DataCell(Text(role.description)),
                DataCell(
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final scope in role.scopes) StatusTag(scope),
                    ],
                  ),
                ),
                actionCell([textAction('编辑', () {})]),
              ],
            ),
        ],
      ),
    );
  }

  Widget _logs() {
    final logs = widget.repository.logs.where((log) {
      return (operator.text.trim().isEmpty ||
              log.operator.contains(operator.text.trim())) &&
          (module.text.trim().isEmpty ||
              log.module.contains(module.text.trim())) &&
          (object.text.trim().isEmpty ||
              log.object.contains(object.text.trim())) &&
          (ip.text.trim().isEmpty || log.ip.contains(ip.text.trim()));
    }).toList();
    return Column(
      children: [
        FilterCard(
          title: '日志筛选',
          children: [
            FilterTextField(controller: operator, hint: '操作人'),
            FilterTextField(controller: module, hint: '操作模块'),
            FilterTextField(controller: object, hint: '操作对象'),
            FilterTextField(controller: ip, hint: 'IP地址'),
            PrimaryActionButton(
              label: '搜索',
              icon: Icons.search,
              onPressed: () => setState(() {}),
            ),
            SecondaryActionButton(
              label: '重置',
              onPressed: () {
                operator.clear();
                module.clear();
                object.clear();
                ip.clear();
                setState(() {});
              },
            ),
          ],
        ),
        const SizedBox(height: 24),
        ShellCard(
          title: '操作日志',
          child: AdminDataTable(
            minWidth: 1450,
            columns: const [
              '操作时间',
              '操作人',
              '操作模块',
              '操作类型',
              '操作对象',
              '操作前',
              '操作后',
              '操作原因',
              'IP地址',
            ],
            rows: [
              for (final log in logs)
                DataRow(
                  cells: [
                    DataCell(Text(formatDate(log.time))),
                    DataCell(Text(log.operator)),
                    DataCell(StatusTag(log.module)),
                    DataCell(StatusTag(log.type)),
                    DataCell(Text(log.object)),
                    DataCell(Text(log.before)),
                    DataCell(Text(log.after)),
                    DataCell(Text(log.reason)),
                    DataCell(Text(log.ip)),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _baiduVodVoices() {
    final repository = widget.repository;
    final voices = repository.baiduVodVoices;
    return ShellCard(
      title: '百度 VOD 音色',
      trailing: PrimaryActionButton(
        label: _voiceRefreshRunning ? '获取中' : '从百度获取音色',
        icon: Icons.cloud_sync_outlined,
        onPressed: _voiceRefreshRunning ? null : _refreshBaiduVodVoices,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              StatusTag('当前 ${voices.length} 个'),
              StatusTag(
                '更新时间 ${formatDate(repository.baiduVodVoiceUpdatedAt)}',
              ),
            ],
          ),
          if (repository.baiduVodVoiceLoading || _voiceRefreshRunning) ...[
            const SizedBox(height: 16),
            const LinearProgressIndicator(minHeight: 3),
          ],
          if (repository.baiduVodVoiceError != null) ...[
            const SizedBox(height: 16),
            Text(
              repository.baiduVodVoiceError!,
              style: const TextStyle(
                color: Color(0xFFE11D48),
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
          const SizedBox(height: 18),
          AdminDataTable(
            minWidth: 1520,
            columns: const [
              '音色ID',
              '名称',
              '性别',
              '语言',
              '描述',
              '推荐',
              '新音色',
              '试听地址',
            ],
            rows: [
              for (final voice in voices)
                DataRow(
                  cells: [
                    DataCell(SelectableText(voice.code)),
                    DataCell(Text(voice.name.isEmpty ? '-' : voice.name)),
                    DataCell(Text(voice.gender.isEmpty ? '-' : voice.gender)),
                    DataCell(_tableText(voice.language)),
                    DataCell(_tableText(voice.description)),
                    DataCell(StatusTag(voice.recommend ? '是' : '否')),
                    DataCell(StatusTag(voice.newVoice ? '是' : '否')),
                    DataCell(_tableText(voice.auditionUrl, width: 320)),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tableText(String value, {double width = 220}) {
    return SizedBox(
      width: width,
      child: Text(
        value.isEmpty ? '-' : value,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  /// 读取后台当前保存的百度 VOD 音色列表。
  Future<void> _loadBaiduVodVoices() async {
    if (_voiceLoaded || widget.repository.baiduVodVoiceLoading) {
      return;
    }
    _voiceLoaded = true;
    await widget.repository.loadBaiduVodVoices();
    if (mounted) {
      setState(() {});
    }
  }

  /// 调用后台刷新接口，从百度获取最新音色并写入数据库。
  Future<void> _refreshBaiduVodVoices() async {
    setState(() => _voiceRefreshRunning = true);
    try {
      final summary = await widget.repository.refreshBaiduVodVoices();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('已从百度获取 ${summary.count} 个音色')));
      setState(() {});
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(readableError(error))));
    } finally {
      if (mounted) {
        setState(() => _voiceRefreshRunning = false);
      }
    }
  }
}
