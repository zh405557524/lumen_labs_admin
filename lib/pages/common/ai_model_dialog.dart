import 'package:flutter/material.dart';

import '../../core/admin_ui.dart';
import '../../models/admin_models.dart';
import '../../models/melodeer_mv_switch.dart';

/// 后端 AiModelKind 支持的能力。
const aiModelKinds = <String, String>{
  'TEXT': '文本模型',
  'IMAGE': '图片模型',
  'VIDEO': '视频模型',
  'MUSIC': '音乐模型',
};

String aiModelKindLabel(String code) =>
    aiModelKinds[code] == null ? code : '${aiModelKinds[code]}（$code）';

/// 模型下拉最后一项“手动填写”的值，不会和真编码重复。
const aiModelManualValue = '__manual__';

const _warningStyle = TextStyle(
  color: Color(0xFFB45309),
  fontWeight: FontWeight.w700,
);

/// 新增、编辑 AI 模型。所有 App 共用；推荐项和 MV 提示只在小鹿写歌（[melodeer]）出现。
class AiModelDialog extends StatefulWidget {
  const AiModelDialog({
    super.key,
    required this.item,
    required this.sceneOptions,
    required this.models,
    required this.providers,
    required this.billingItems,
    required this.melodeer,
    this.draft,
  });

  /// 正在编辑的配置；新增为空。
  final AiModelConfig? item;

  /// 上一次填了没存成的内容，重新打开时接着填。
  final AiModelConfig? draft;
  final List<AiModelSceneOption> sceneOptions;
  final List<AiModelConfig> models;
  final List<AiModelProvider> providers;
  final List<PointBillingItem> billingItems;
  final bool melodeer;

  @override
  State<AiModelDialog> createState() => _AiModelDialogState();
}

class _AiModelDialogState extends State<AiModelDialog> {
  late final AiModelConfig? initial = widget.draft ?? widget.item;
  late final model = TextEditingController(text: initial?.modelCode ?? '');
  late final name = TextEditingController(text: initial?.modelName ?? '');
  late final params = TextEditingController(text: initial?.paramsJson ?? '{}');
  late final sort = TextEditingController(text: '${initial?.sortOrder ?? 0}');
  late String capability = (initial?.capabilityType ?? 'IMAGE')
      .trim()
      .toUpperCase();
  late String provider = initial?.providerCode.trim() ?? '';
  late String chargeItem = initial?.chargeItemCode.trim() ?? '';
  late bool enabled = initial?.enabled ?? true;
  late bool defaultFlag = initial?.defaultFlag ?? false;
  late String? sceneCode = (initial?.sceneCode ?? '').isEmpty
      ? null
      : initial!.sceneCode;
  bool manual = false;
  String? sceneError;
  String? enabledError;

  @override
  void dispose() {
    for (final controller in [model, name, params, sort]) {
      controller.dispose();
    }
    super.dispose();
  }

  String get _modelCode => model.text.trim();
  bool _sameCode(String a, String b) =>
      a.trim().toLowerCase() == b.trim().toLowerCase();

  /// 小鹿 MV 的场景；其他 App、其他场景都为空。
  MvModelSlot? get _slot => widget.melodeer
      ? MvModelSlot.of(sceneCode?.trim() ?? '', capability)
      : null;

  /// 这个场景、能力、商家下已经配置过的。
  List<AiModelConfig> get _configured => widget.models
      .where(
        (m) =>
            m.sceneCode == sceneCode &&
            m.capabilityType.toUpperCase() == capability &&
            _sameCode(m.providerCode, provider),
      )
      .toList();

  /// 编辑小鹿 MV 的模型时换成了另一个：另存一条，原来那条留给做到一半的 MV。
  bool get _savesAsNew {
    final item = widget.item;
    if (item == null ||
        !widget.melodeer ||
        MvModelSlot.of(item.sceneCode, item.capabilityType) == null) {
      return false;
    }
    return !_isOriginal(_modelCode);
  }

  /// 选的是不是正在编辑的这条原来的模型。
  bool _isOriginal(String code) {
    final item = widget.item;
    return item != null &&
        item.sceneCode == sceneCode &&
        item.capabilityType.trim().toUpperCase() == capability &&
        _sameCode(item.providerCode, provider) &&
        item.modelCode.trim() == code;
  }

  String get _saveId => _savesAsNew ? '' : widget.item?.id ?? '';

  /// 同一场景、能力、商家、模型只能有一条，后端会拒绝，这里先说清楚。
  bool get _duplicated =>
      _modelCode.isNotEmpty &&
      _configured.any(
        (m) => m.id != _saveId && m.modelCode.trim() == _modelCode,
      );

  Map<String, String> get _modelOptions {
    final slot = _slot;
    final options = <String, String>{
      for (final m in _configured)
        if (m.modelCode.trim().isNotEmpty)
          m.modelCode.trim(): _named(m.modelName, m.modelCode.trim()),
    };
    if (slot != null) {
      for (final preset in mvModelPresets) {
        if (preset.slot == slot && _sameCode(preset.providerCode, provider)) {
          options.putIfAbsent(
            preset.modelCode,
            () => '推荐：${_named(preset.modelName, preset.modelCode)}',
          );
        }
      }
    }
    return options;
  }

  String _named(String name, String code) =>
      name.trim().isEmpty || name.trim() == code ? code : '$name（$code）';

  void _clearModel() {
    model.clear();
    name.clear();
    params.text = '{}';
    manual = false;
  }

  void _changeScene(String? value) => setState(() {
    sceneCode = value;
    sceneError = null;
    if (widget.melodeer) {
      for (final slot in MvModelSlot.values) {
        if (slot.sceneCode == value) capability = slot.capabilityType;
      }
    }
    _dropOtherSlotPreset();
  });

  void _changeCapability(String? value) => setState(() {
    capability = value ?? capability;
    _dropOtherSlotPreset();
  });

  /// 从出图换到出视频（或反过来）时，另一边的推荐模型不能留着。
  void _dropOtherSlotPreset() {
    final slot = _slot;
    if (slot == null) return;
    final other = mvModelPresets.any(
      (p) =>
          p.slot != slot &&
          mvSwitchKey(p.providerCode, p.modelCode) ==
              mvSwitchKey(provider, _modelCode),
    );
    if (other) _clearModel();
  }

  void _changeProvider(String? value) {
    if (value == null || value == provider) return;
    setState(() {
      provider = value;
      // 模型是跟着商家的：不属于新商家的清掉，免得存出错配。
      final code = _modelCode;
      if (_modelOptions.containsKey(code)) {
        manual = false;
        _fill(code);
      } else {
        _clearModel();
      }
    });
  }

  void _changeModel(String? value) {
    if (value == null) return;
    setState(() {
      if (value == aiModelManualValue) {
        manual = true;
        return;
      }
      manual = false;
      if (value == _modelCode) return;
      model.text = value;
      _fill(value);
    });
  }

  /// 选回原来的模型就还原它的内容；选推荐模型就填好名称、参数和计费项。
  void _fill(String code) {
    if (_isOriginal(code)) {
      final item = widget.item!;
      name.text = item.modelName;
      params.text = item.paramsJson;
      chargeItem = item.chargeItemCode.trim();
      return;
    }
    final slot = _slot;
    final preset = slot == null ? null : mvModelPreset(slot, provider, code);
    if (preset == null) return;
    name.text = preset.modelName;
    params.text = preset.paramsJson;
    // 计费项跟同场景现在用的一样；场景是空的就用 MV 的计费项。
    final inUse = aiModelInUse(
      slot!.sceneCode,
      slot.capabilityType,
      widget.models,
    );
    for (final code in [inUse?.chargeItemCode ?? '', 'melodeer.mv']) {
      if (widget.billingItems.any((i) => i.itemCode == code && i.enabled)) {
        chargeItem = code;
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final otherProvider =
        _slot != null &&
        provider.isNotEmpty &&
        !_sameCode(provider, mvPrivacyProvider);
    return AlertDialog(
      title: Text(widget.item == null ? '新增模型' : '编辑模型'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              DropdownButtonFormField<String>(
                key: const ValueKey('ai-model-scene'),
                initialValue: sceneCode,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: '业务场景',
                  errorText: sceneError,
                  helperText: widget.sceneOptions.isEmpty
                      ? '暂无可选场景，请先在“计费项与绑定”里新增计费项'
                      : null,
                ),
                items: [
                  for (final option in widget.sceneOptions)
                    DropdownMenuItem(
                      value: option.code,
                      child: Text(
                        option.label,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: _changeScene,
              ),
              _dropdown(
                id: 'capability',
                label: '能力类型',
                value: capability,
                options: [
                  for (final code in aiModelKinds.keys)
                    (code, aiModelKindLabel(code), true),
                ],
                onChanged: _changeCapability,
              ),
              _dropdown(
                id: 'provider',
                label: '商家',
                value: provider,
                options: [
                  for (final item in widget.providers)
                    if (item.providerCode == provider ||
                        !_sameCode(item.providerCode, provider))
                      (
                        item.providerCode,
                        '${_named(item.providerName, item.providerCode)}${item.enabled ? '' : '（已停用）'}',
                        item.enabled,
                      ),
                ],
                original: widget.item?.providerCode.trim(),
                onChanged: _changeProvider,
              ),
              if (otherProvider)
                const Text(mvPrivacyHint, style: _warningStyle),
              _dropdown(
                id: 'model',
                label: '模型',
                value: manual ? aiModelManualValue : _modelCode,
                options: [
                  for (final entry in _modelOptions.entries)
                    (entry.key, entry.value, true),
                  if (!manual &&
                      _modelCode.isNotEmpty &&
                      !_modelOptions.containsKey(_modelCode))
                    (_modelCode, _modelCode, true),
                  (aiModelManualValue, '手动填写（列表里没有的模型）', true),
                ],
                helper: provider.isEmpty
                    ? '先选商家'
                    : _savesAsNew && _modelCode.isNotEmpty
                    ? '换了模型会另存成一条新配置，原来那条保留，给做到一半的 MV 用'
                    : null,
                error: _duplicated && !manual ? _duplicatedText : null,
                onChanged: _changeModel,
              ),
              if (manual)
                TextField(
                  key: const ValueKey('ai-model-manual-code'),
                  controller: model,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: '模型编码',
                    errorText: _duplicated ? _duplicatedText : null,
                    errorMaxLines: 2,
                  ),
                ),
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: '模型名称'),
              ),
              _dropdown(
                id: 'charge',
                label: '计费项',
                value: chargeItem,
                options: [
                  for (final item in widget.billingItems)
                    (
                      item.itemCode,
                      '${_named(item.itemName, item.itemCode)} · ${item.unitPoints} 积分${item.enabled ? '' : '（已停用）'}',
                      item.enabled,
                    ),
                ],
                original: widget.item?.chargeItemCode.trim(),
                onChanged: (value) =>
                    setState(() => chargeItem = value ?? chargeItem),
              ),
              TextField(
                controller: params,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(labelText: '参数 JSON'),
              ),
              TextField(
                controller: sort,
                decoration: const InputDecoration(labelText: '排序'),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: defaultFlag,
                onChanged: (value) => setState(() {
                  defaultFlag = value ?? false;
                  enabledError = null;
                }),
                title: const Text('默认模型'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: enabled,
                onChanged: (value) => setState(() {
                  enabled = value;
                  enabledError = null;
                }),
                title: const Text('启用'),
                subtitle: enabledError == null
                    ? null
                    : Text(enabledError!, style: _warningStyle),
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
        FilledButton(onPressed: _submit, child: const Text('保存')),
      ],
    );
  }

  static const _duplicatedText = '这个模型已经配置过了。关掉这里，在列表里点它的“设为默认”或“编辑”';

  /// [options] 每项是（值，显示文字，能不能新选）。当前值不在列表里也照样显示，不丢。
  Widget _dropdown({
    required String id,
    required String label,
    required String value,
    required List<(String, String, bool)> options,
    required ValueChanged<String?> onChanged,
    String? original,
    String? helper,
    String? error,
  }) {
    final items = {for (final option in options) option.$1: option};
    if (value.isNotEmpty) {
      items.putIfAbsent(value, () => (value, '$value（列表里没有）', true));
    }
    return DropdownButtonFormField<String>(
      // 选中项由外面定，换了就重建，免得还显示旧的。
      key: ValueKey('ai-model-$id-$value'),
      initialValue: value.isEmpty ? null : value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        helperMaxLines: 3,
        errorText: error,
        errorMaxLines: 3,
      ),
      items: [
        for (final (code, text, selectable) in items.values)
          DropdownMenuItem(
            value: code,
            enabled: selectable || code == original,
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: selectable ? null : const TextStyle(color: mutedText),
            ),
          ),
      ],
      onChanged: onChanged,
    );
  }

  void _submit() {
    final scene = sceneCode?.trim() ?? '';
    if (scene.isEmpty) {
      setState(() => sceneError = '请选择业务场景');
      return;
    }
    if (_duplicated) return;
    if (_slot != null && defaultFlag && !enabled) {
      setState(() => enabledError = '设成默认就要启用；不想用它，就去掉上面的“默认模型”');
      return;
    }
    Navigator.of(context).pop(
      AiModelConfig(
        id: _saveId,
        sceneCode: scene,
        capabilityType: capability,
        providerCode: provider,
        providerName: '',
        providerLogoUrl: '',
        modelCode: _modelCode,
        modelName: name.text.trim(),
        paramsJson: params.text.trim().isEmpty ? '{}' : params.text.trim(),
        chargeItemCode: chargeItem,
        chargeItemName: '',
        unitType: '',
        unitPoints: 0,
        pricingVersion: 1,
        defaultFlag: defaultFlag,
        enabled: enabled,
        sortOrder: int.tryParse(sort.text.trim()) ?? 0,
        remark: _savesAsNew ? '' : widget.item?.remark ?? '',
      ),
    );
  }
}
