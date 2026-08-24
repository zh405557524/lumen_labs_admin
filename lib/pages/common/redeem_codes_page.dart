import 'package:flutter/material.dart';

import '../../core/admin_ui.dart';
import '../../core/api_client.dart';
import '../../core/formatters.dart';
import '../../data/admin_repository.dart';
import '../../models/admin_models.dart';
import '../page_helpers.dart';

class RedeemCodesPage extends StatefulWidget {
  const RedeemCodesPage({super.key, required this.repository});

  final AdminRepository repository;

  @override
  State<RedeemCodesPage> createState() => _RedeemCodesPageState();
}

class _RedeemCodesPageState extends State<RedeemCodesPage> {
  int tab = 0;
  bool loading = true;
  String? error;

  final batchName = TextEditingController();
  final codeCount = TextEditingController(text: '1');
  final codePrefix = TextEditingController(text: 'JS');
  final perUserLimit = TextEditingController(text: '1');
  final totalLimit = TextEditingController();
  final rewardPoints = TextEditingController();
  final membershipDays = TextEditingController();
  final validFrom = TextEditingController();
  final validUntil = TextEditingController();
  final remark = TextEditingController();
  String productType = 'POINTS';

  final filterUserId = TextEditingController();
  final filterCode = TextEditingController();
  String? filterBatchStatus;
  String? filterBatchProductType;
  String? filterRecordProductType;
  List<RedeemCodeBatch> batches = [];
  List<RedeemCodeRedemption> redemptions = [];

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    batchName.dispose();
    codeCount.dispose();
    codePrefix.dispose();
    perUserLimit.dispose();
    totalLimit.dispose();
    rewardPoints.dispose();
    membershipDays.dispose();
    validFrom.dispose();
    validUntil.dispose();
    remark.dispose();
    filterUserId.dispose();
    filterCode.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await Future.wait<Object>([
        widget.repository.loadRedeemCodeBatches(
          status: filterBatchStatus,
          productType: filterBatchProductType,
        ),
        widget.repository.loadRedeemCodeRedemptions(
          userId: filterUserId.text.trim(),
          code: filterCode.text.trim(),
          productType: filterRecordProductType,
        ),
      ]);
      batches = result[0] as List<RedeemCodeBatch>;
      redemptions = result[1] as List<RedeemCodeRedemption>;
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
    return PageBody(
      children: [
        SegmentedTabs(
          tabs: const ['批次管理', '兑换记录'],
          selected: tab,
          onChanged: (value) => setState(() => tab = value),
        ),
        if (error != null) ErrorBanner(message: error!),
        if (tab == 0) _batchView() else _redemptionView(),
      ],
    );
  }

  Widget _batchView() {
    return Column(
      children: [
        ShellCard(
          title: '创建兑换码批次',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  LabeledFilterTextField(
                    controller: batchName,
                    label: '批次名称',
                    helper: '后台识别这批兑换码',
                  ),
                  LabeledFilterSelect<String>(
                    value: productType,
                    label: '商品类型',
                    helper: '本批兑换码发放的商品',
                    items: enumItems(const {
                      'POINTS': '积分',
                      'MEMBERSHIP': '会员',
                    }),
                    onChanged: (value) {
                      setState(() {
                        productType = value ?? 'POINTS';
                        rewardPoints.clear();
                        membershipDays.clear();
                      });
                    },
                  ),
                  if (productType == 'POINTS')
                    LabeledFilterTextField(
                      controller: rewardPoints,
                      label: '发放积分',
                      helper: '每个兑换码可发放的积分数',
                      keyboardType: TextInputType.number,
                    )
                  else
                    LabeledFilterTextField(
                      controller: membershipDays,
                      label: '会员天数',
                      helper: '每个兑换码可发放的会员天数',
                      keyboardType: TextInputType.number,
                    ),
                  LabeledFilterTextField(
                    controller: codeCount,
                    label: '兑换码数量',
                    helper: '本批要生成多少个码',
                    keyboardType: TextInputType.number,
                  ),
                  LabeledFilterTextField(
                    controller: codePrefix,
                    label: '兑换码前缀',
                    helper: '生成码开头，例如 JS',
                  ),
                  LabeledFilterTextField(
                    controller: perUserLimit,
                    label: '每人可兑次数',
                    helper: '同一用户最多兑换几次',
                    keyboardType: TextInputType.number,
                  ),
                  LabeledFilterTextField(
                    controller: totalLimit,
                    label: '总兑换次数',
                    helper: '为空则按兑换码数量控制',
                    keyboardType: TextInputType.number,
                  ),
                  DatePickerField(
                    controller: validFrom,
                    label: '有效期开始',
                    hint: '选择开始日期',
                    helper: '当天 00:00:00 生效',
                    width: 320,
                  ),
                  DatePickerField(
                    controller: validUntil,
                    label: '有效期结束',
                    hint: '选择结束日期',
                    helper: '当天 23:59:59 失效',
                    width: 320,
                    endOfDay: true,
                  ),
                  LabeledFilterTextField(
                    controller: remark,
                    label: '备注',
                    helper: '选填，记录创建原因',
                    width: 420,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Text(
                '说明：同一批次只能发放一种商品。选择积分时只保存积分数量；选择会员时只保存会员天数。',
                style: TextStyle(
                  color: mutedText,
                  height: 1.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 22),
              Align(
                alignment: Alignment.centerLeft,
                child: PrimaryActionButton(
                  label: '创建批次',
                  icon: Icons.add_card_outlined,
                  onPressed: _createBatch,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        FilterCard(
          title: '批次筛选',
          children: [
            FilterSelect<String>(
              value: filterBatchStatus,
              hint: '批次状态',
              items: enumItems(const {
                null: '全部状态',
                'ACTIVE': '启用',
                'DISABLED': '停用',
              }),
              onChanged: (value) => setState(() => filterBatchStatus = value),
            ),
            FilterSelect<String>(
              value: filterBatchProductType,
              hint: '商品类型',
              items: enumItems(const {
                null: '全部类型',
                'POINTS': '积分',
                'MEMBERSHIP': '会员',
              }),
              onChanged: (value) =>
                  setState(() => filterBatchProductType = value),
            ),
            PrimaryActionButton(
              label: loading ? '加载中' : '搜索',
              icon: Icons.search,
              onPressed: loading ? null : _loadInitial,
            ),
            SecondaryActionButton(
              label: '重置',
              onPressed: () {
                setState(() {
                  filterBatchStatus = null;
                  filterBatchProductType = null;
                });
                _loadInitial();
              },
            ),
          ],
        ),
        const SizedBox(height: 24),
        ShellCard(
          title: '兑换码批次列表',
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : batches.isEmpty
              ? const EmptyState(label: '暂无兑换码批次')
              : AdminDataTable(
                  minWidth: 1320,
                  columns: const [
                    '批次ID',
                    '批次名称',
                    '商品类型',
                    '发放商品',
                    '数量',
                    '每人次数',
                    '总次数',
                    '已兑',
                    '状态',
                    '有效期',
                    '备注',
                    '操作',
                  ],
                  rows: [
                    for (final batch in batches)
                      DataRow(
                        cells: [
                          DataCell(SelectableText(batch.id)),
                          DataCell(Text(batch.batchName)),
                          DataCell(StatusTag(batch.productTypeLabel)),
                          DataCell(Text(batch.rewardText)),
                          DataCell(Text('${batch.codeCount}')),
                          DataCell(Text('${batch.perUserLimit}')),
                          DataCell(Text('${batch.totalLimit ?? '-'}')),
                          DataCell(Text('${batch.redeemedCount}')),
                          DataCell(StatusTag(batch.statusLabel)),
                          DataCell(
                            Text(
                              '${formatDate(batch.validFrom)}\n${formatDate(batch.validUntil)}',
                            ),
                          ),
                          DataCell(Text(batch.remark ?? '-')),
                          actionCell(_batchActions(batch)),
                        ],
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _redemptionView() {
    return Column(
      children: [
        FilterCard(
          title: '兑换记录筛选',
          children: [
            FilterTextField(controller: filterUserId, hint: '用户ID'),
            FilterTextField(controller: filterCode, hint: '兑换码'),
            FilterSelect<String>(
              value: filterRecordProductType,
              hint: '商品类型',
              items: enumItems(const {
                null: '全部类型',
                'POINTS': '积分',
                'MEMBERSHIP': '会员',
              }),
              onChanged: (value) =>
                  setState(() => filterRecordProductType = value),
            ),
            PrimaryActionButton(
              label: loading ? '加载中' : '搜索',
              icon: Icons.search,
              onPressed: loading ? null : _loadInitial,
            ),
            SecondaryActionButton(
              label: '重置',
              onPressed: () {
                filterUserId.clear();
                filterCode.clear();
                setState(() => filterRecordProductType = null);
                _loadInitial();
              },
            ),
          ],
        ),
        const SizedBox(height: 24),
        ShellCard(
          title: '兑换记录',
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : redemptions.isEmpty
              ? const EmptyState(label: '暂无兑换记录')
              : AdminDataTable(
                  minWidth: 1100,
                  columns: const [
                    '记录ID',
                    '批次ID',
                    '兑换码',
                    '用户ID',
                    '商品类型',
                    '发放商品',
                    '状态',
                    '兑换时间',
                  ],
                  rows: [
                    for (final item in redemptions)
                      DataRow(
                        cells: [
                          DataCell(SelectableText(item.id)),
                          DataCell(Text(item.batchId)),
                          DataCell(SelectableText(item.code)),
                          DataCell(Text(item.userId)),
                          DataCell(StatusTag(item.productTypeLabel)),
                          DataCell(Text(item.rewardText)),
                          DataCell(StatusTag(item.status)),
                          DataCell(Text(formatDate(item.redeemedAt))),
                        ],
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  List<Widget> _batchActions(RedeemCodeBatch batch) {
    return [
      textAction('详情', () => _showBatchDetail(batch)),
      if (batch.status == 'ACTIVE')
        textAction('停用', () => _runBatchAction(batch, 'disable'), danger: true)
      else
        textAction('启用', () => _runBatchAction(batch, 'enable')),
    ];
  }

  Future<void> _createBatch() async {
    final name = batchName.text.trim();
    if (name.isEmpty) {
      _showMessage('请填写批次名称');
      return;
    }
    final count = _int(codeCount, 1);
    final perUser = _int(perUserLimit, 1);
    final total = _intOrNull(totalLimit);
    final points = _intOrNull(rewardPoints);
    final days = _intOrNull(membershipDays);
    if (productType == 'POINTS' && (points == null || points <= 0)) {
      _showMessage('请填写发放积分');
      return;
    }
    if (productType == 'MEMBERSHIP' && (days == null || days <= 0)) {
      _showMessage('请填写会员天数');
      return;
    }
    try {
      final created = await widget.repository.createRedeemCodeBatch(
        batchName: name,
        productType: productType,
        rewardPoints: productType == 'POINTS' ? points : null,
        membershipDays: productType == 'MEMBERSHIP' ? days : null,
        codeCount: count,
        codePrefix: codePrefix.text.trim(),
        perUserLimit: perUser,
        totalLimit: total,
        validFrom: _optional(validFrom),
        validUntil: _optional(validUntil),
        remark: remark.text.trim(),
      );
      setState(() => batches = widget.repository.redeemCodeBatches);
      _clearCreateForm();
      _showMessage('兑换码批次已创建');
      _showBatchDetail(created);
    } catch (exception) {
      _showError(exception);
    }
  }

  Future<void> _runBatchAction(RedeemCodeBatch batch, String action) async {
    final disable = action == 'disable';
    final reason = await askReason(
      context,
      title: disable ? '停用兑换码批次' : '启用兑换码批次',
      message: '批次：${batch.batchName}\n商品：${batch.rewardText}',
      confirmLabel: disable ? '确认停用' : '确认启用',
      danger: disable,
    );
    if (reason == null) {
      return;
    }
    try {
      final updated = await widget.repository.updateRedeemCodeBatchStatus(
        batch: batch,
        action: action,
        remark: reason,
      );
      setState(() {
        final index = batches.indexWhere((entry) => entry.id == updated.id);
        if (index >= 0) {
          batches[index] = updated;
        }
      });
      _showMessage('批次状态已更新');
    } catch (exception) {
      _showError(exception);
    }
  }

  void _showBatchDetail(RedeemCodeBatch batch) {
    showRightDrawer<void>(
      context,
      width: 620,
      child: DrawerScaffold(
        title: '兑换码批次详情',
        subtitle: '创建后商品类型不可切换',
        children: [
          DetailSection(
            title: '基础信息',
            children: [
              DetailRow('批次ID', batch.id),
              DetailRow('批次名称', batch.batchName),
              DetailRow(
                '商品类型',
                batch.productTypeLabel,
                valueWidget: StatusTag(batch.productTypeLabel),
              ),
              DetailRow('发放商品', batch.rewardText),
              DetailRow(
                '状态',
                batch.statusLabel,
                valueWidget: StatusTag(batch.statusLabel),
              ),
            ],
          ),
          DetailSection(
            title: '规则',
            children: [
              DetailRow('兑换码数量', '${batch.codeCount}'),
              DetailRow('每人次数', '${batch.perUserLimit}'),
              DetailRow('总次数', '${batch.totalLimit ?? '-'}'),
              DetailRow('已兑换', '${batch.redeemedCount}'),
              DetailRow('有效期开始', formatDate(batch.validFrom)),
              DetailRow('有效期结束', formatDate(batch.validUntil)),
              DetailRow('备注', batch.remark ?? '-'),
            ],
          ),
          if (batch.generatedCodes.isNotEmpty)
            DetailSection(
              title: '本次生成的兑换码',
              children: [
                SelectableText(
                  batch.generatedCodes.join('\n'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
        ],
      ),
    );
  }

  void _clearCreateForm() {
    batchName.clear();
    rewardPoints.clear();
    membershipDays.clear();
    totalLimit.clear();
    remark.clear();
  }

  String? _optional(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : text;
  }

  int _int(TextEditingController controller, int fallback) {
    return int.tryParse(controller.text.trim()) ?? fallback;
  }

  int? _intOrNull(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : int.tryParse(text);
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _showError(Object exception) {
    _showMessage(readableError(exception));
  }
}
