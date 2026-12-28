import 'dart:convert';

import 'admin_models.dart';
import 'melodeer_models.dart';

/// MV 出图、出视频的业务场景和能力（同后端 MvConstants）。
enum MvModelSlot {
  image('melodeer.mv.image', 'IMAGE', '出图'),
  video('melodeer.mv.video', 'VIDEO', '出视频');

  const MvModelSlot(this.sceneCode, this.capabilityType, this.label);

  final String sceneCode;
  final String capabilityType;
  final String label;
}

/// 隐私说明和 App 弹窗里，MV 画面只写了这一家。
const mvPrivacyProvider = 'kie';

/// 选了别家时的提示，说法和隐私说明一致（“Kie.ai（生成歌曲和 MV 画面）”）。
const mvPrivacyHint = '隐私说明里，MV 画面只写了 Kie.ai。换成别家，要先改隐私说明和 App 弹窗。';

/// 内置推荐项：后台还没配置过也能选，切换时自动新建。参数以苹果审核总计划第 1 节第 3 条为准。
class MvModelPreset {
  const MvModelPreset({
    required this.slot,
    required this.providerCode,
    required this.providerName,
    required this.modelCode,
    required this.modelName,
    required this.paramsJson,
    this.videoRow,
  });

  final MvModelSlot slot;
  final String providerCode;
  final String providerName;
  final String modelCode;
  final String modelName;
  final String paramsJson;

  /// 出视频模型在 MV 配置里的一行参数；出图模型没有。
  final Map<String, Object?>? videoRow;
}

const mvModelPresets = [
  MvModelPreset(
    slot: MvModelSlot.image,
    providerCode: 'kie',
    providerName: 'Kie.ai',
    modelCode: 'gpt-image-2-text-to-image',
    modelName: 'Kie GPT Image',
    paramsJson: '{"aspect_ratio":"9:16","resolution":"1K"}',
  ),
  MvModelPreset(
    slot: MvModelSlot.video,
    providerCode: 'kie',
    providerName: 'Kie.ai',
    modelCode: 'minimax-h3/reference-to-video',
    modelName: 'MiniMax H3',
    paramsJson: '{}',
    videoRow: {
      'provider': 'kie',
      'model': 'minimax-h3/reference-to-video',
      'durations': '4-15',
      'maxCells': 6,
      'tiers': [
        {
          'tier': 'HD',
          'resolution': '768P',
          'chargeItemCode': 'melodeer.mv.hd',
        },
      ],
    },
  ),
];

/// 渠道不分大小写、模型区分（同后端 VideoModelSpec.matches）。
String mvSwitchKey(String provider, String model) =>
    '${provider.trim().toLowerCase()}|${model.trim()}';

/// 下拉里的一项：后台已配置的模型，或还没配置过的推荐项。
class MvModelOption {
  const MvModelOption({
    required this.providerCode,
    required this.providerName,
    required this.modelCode,
    required this.modelName,
    required this.inUse,
    this.config,
    this.preset,
  });

  final String providerCode;
  final String providerName;
  final String modelCode;
  final String modelName;

  /// 新建的 MV 现在用的就是它。
  final bool inUse;

  /// 后台已有的配置；没配置过为空。
  final AiModelConfig? config;
  final MvModelPreset? preset;

  String get key => mvSwitchKey(providerCode, modelCode);

  /// 渠道名 + 模型名。
  String get name => '$providerName · $modelName';

  String get label {
    if (inUse) return '$name（现在用的）';
    if (config == null) return '$name（推荐，切换时自动配好）';
    return config!.enabled ? name : '$name（已停用，切换时自动启用）';
  }
}

List<AiModelConfig> _sceneModels(MvModelSlot slot, List<AiModelConfig> models) {
  return models
      .where(
        (model) =>
            model.sceneCode == slot.sceneCode &&
            model.capabilityType.toUpperCase() == slot.capabilityType,
      )
      .toList();
}

/// 新建 MV 现在会用哪个，选法同后端 chooseEnabledModel：启用的里默认优先，再按排序、编号。
AiModelConfig? mvModelInUse(MvModelSlot slot, List<AiModelConfig> models) {
  final enabled = _sceneModels(slot, models).where((m) => m.enabled).toList()
    ..sort((a, b) {
      if (a.defaultFlag != b.defaultFlag) return a.defaultFlag ? -1 : 1;
      final order = a.sortOrder.compareTo(b.sortOrder);
      if (order != 0) return order;
      return (int.tryParse(a.id) ?? 0).compareTo(int.tryParse(b.id) ?? 0);
    });
  return enabled.isEmpty ? null : enabled.first;
}

/// 下拉内容：该场景已配置的（含停用的），加上还没配置过的推荐项。
List<MvModelOption> mvModelOptions(
  MvModelSlot slot,
  List<AiModelConfig> models,
  List<AiModelProvider> providers,
) {
  final configured = _sceneModels(slot, models);
  final inUse = mvModelInUse(slot, models);
  final presets = {
    for (final preset in mvModelPresets)
      if (preset.slot == slot)
        mvSwitchKey(preset.providerCode, preset.modelCode): preset,
  };
  String providerName(String code, String fallback) {
    final name = _provider(providers, code)?.providerName.trim() ?? '';
    if (name.isNotEmpty) return name;
    return fallback.trim().isEmpty ? code : fallback;
  }

  final keys = {
    for (final m in configured) mvSwitchKey(m.providerCode, m.modelCode),
  };
  return [
    for (final model in configured)
      MvModelOption(
        providerCode: model.providerCode,
        providerName: providerName(model.providerCode, model.providerName),
        modelCode: model.modelCode,
        modelName: model.modelName.isEmpty ? model.modelCode : model.modelName,
        inUse: model.id == inUse?.id,
        config: model,
        preset: presets[mvSwitchKey(model.providerCode, model.modelCode)],
      ),
    for (final entry in presets.entries)
      if (!keys.contains(entry.key))
        MvModelOption(
          providerCode: entry.value.providerCode,
          providerName: providerName(
            entry.value.providerCode,
            entry.value.providerName,
          ),
          modelCode: entry.value.modelCode,
          modelName: entry.value.modelName,
          inUse: false,
          preset: entry.value,
        ),
  ];
}

AiModelProvider? _provider(List<AiModelProvider> providers, String code) {
  for (final item in providers) {
    if (item.providerCode.toLowerCase() == code.trim().toLowerCase()) {
      return item;
    }
  }
  return null;
}

/// 一次切换要做的事；算不出来时 [problem] 说明原因，什么都不改。
class MvSwitchPlan {
  const MvSwitchPlan({
    this.problem,
    this.lines = const [],
    this.settings,
    this.models = const {},
  });

  final String? problem;

  /// 确认框里逐条列出的话。
  final List<String> lines;

  /// 要先保存的整份 MV 参数；不用改时为空。
  final Map<String, dynamic>? settings;

  /// 要设成默认的模型（id 为空的是新建），先出图后出视频。
  final Map<MvModelSlot, AiModelConfig> models;

  bool get isEmpty => models.isEmpty;

  /// 两次算出来是不是同一件事：确认前后后台被别人改过就不一样。
  String get signature => jsonEncode({
    'lines': lines,
    'settings': settings,
    'models': [
      for (final model in models.values) {'id': model.id, ...model.toPayload()},
    ],
  });
}

/// 按后台最新数据算出切换要做的事。[picked] 是两个下拉选中的键；和现在用的一样的那个不动。
MvSwitchPlan buildMvSwitchPlan({
  required MelodeerMvSettingsValue value,
  required List<AiModelConfig> models,
  required List<AiModelProvider> providers,
  required Map<MvModelSlot, String?> picked,
}) {
  final lines = <String>[];
  final targets = <MvModelSlot, AiModelConfig>{};
  final oldNames = <String>[];
  Map<String, dynamic>? settings;

  for (final slot in MvModelSlot.values) {
    final options = mvModelOptions(slot, models, providers);
    final target = options.where((o) => o.key == picked[slot]).firstOrNull;
    if (target == null) {
      if (picked[slot] == null) continue;
      return MvSwitchPlan(problem: '选的${slot.label}模型后台已经没有了，请重新选一个。');
    }
    if (target.inUse) continue;

    final provider = _provider(providers, target.providerCode);
    if (provider == null || !provider.enabled) {
      return MvSwitchPlan(
        problem:
            '渠道“${target.providerName}”在后台${provider == null ? '还没有添加' : '是停用的'}，现在切不过去。'
            '先到“AI 模型配置”里的“模型商家”，${provider == null ? '新增' : '启用'}编码为 ${target.providerCode} 的商家，再回来切换。',
      );
    }

    final old = options.where((o) => o.inUse).firstOrNull;
    if (old != null) oldNames.add(old.name);
    lines.add('${slot.label}：从 ${old?.name ?? '（没有）'} 换成 ${target.name}');

    if (slot == MvModelSlot.video) {
      final video = _videoSettings(value, target);
      if (video.problem != null) return MvSwitchPlan(problem: video.problem);
      settings = video.settings;
      lines.addAll(video.lines);
    }

    final config = target.config;
    final preset = target.preset;
    targets[slot] = AiModelConfig(
      id: config?.id ?? '',
      sceneCode: slot.sceneCode,
      capabilityType: slot.capabilityType,
      providerCode: config?.providerCode ?? preset!.providerCode,
      providerName: target.providerName,
      providerLogoUrl: '',
      modelCode: config?.modelCode ?? preset!.modelCode,
      modelName: config?.modelName ?? preset!.modelName,
      paramsJson: config?.paramsJson ?? preset!.paramsJson,
      // 新建的跟同场景现在用的绑同一个计费项；场景是空的就用后端给的 MV 计费项。
      chargeItemCode:
          config?.chargeItemCode ??
          old?.config?.chargeItemCode ??
          value.chargeItemCode,
      chargeItemName: '',
      unitType: '',
      unitPoints: 0,
      pricingVersion: 1,
      defaultFlag: true,
      enabled: true,
      sortOrder: config?.sortOrder ?? 0,
      remark: config?.remark ?? '',
    );
  }
  if (targets.isEmpty) return const MvSwitchPlan();

  if (!targets.containsKey(MvModelSlot.video)) lines.add('清晰度和价格不变');
  lines.add('只影响之后新建的 MV，已经在做的照旧用原来的模型');
  if (targets.containsKey(MvModelSlot.video)) {
    lines.add(
      '例外：在做的 MV 如果要重做片段，会用新的出视频模型。新模型没有那档清晰度、或一次出不了那么长，就重做不了；视频还没做齐的会自动结束，积分全额退回',
    );
  }
  if (oldNames.isNotEmpty) {
    lines.add(
      '${oldNames.join('、')} 不会停用，留给做到一半的 MV 用。等那些都做完了，可以到“AI 模型配置”页停用',
    );
  }
  return MvSwitchPlan(lines: lines, settings: settings, models: targets);
}

class _VideoSettings {
  const _VideoSettings({this.problem, this.settings, this.lines = const []});

  final String? problem;
  final Map<String, dynamic>? settings;
  final List<String> lines;
}

/// 出视频模型要的 MV 参数：缺行按推荐值补，默认清晰度没有时改成有的那档；都不缺就不用存。
_VideoSettings _videoSettings(
  MelodeerMvSettingsValue value,
  MvModelOption target,
) {
  final next =
      jsonDecode(jsonEncode(value.rawSettings)) as Map<String, dynamic>;
  final rows = [...asList(next['videoModels'])];
  var changed = false;
  var row = rows
      .whereType<Map>()
      .map(asMap)
      .where(
        (r) => mvSwitchKey('${r['provider']}', '${r['model']}') == target.key,
      )
      .firstOrNull;
  if (row == null) {
    final preset = target.preset?.videoRow;
    if (preset == null) {
      return _VideoSettings(
        problem:
            '${target.name} 还没有视频模型参数，系统也没有它的推荐值。先在下面“视频模型参数”里加一行并保存，再回来切换。',
      );
    }
    row = jsonDecode(jsonEncode(preset)) as Map<String, dynamic>;
    rows.add(row);
    next['videoModels'] = rows;
    changed = true;
  }

  final prices = <String, int?>{};
  final broken = <String>[];
  for (final tier in melodeerMvQualityTiers.entries) {
    final param = asList(row['tiers'])
        .whereType<Map>()
        .map(asMap)
        .where((t) => t['tier'] == tier.key)
        .firstOrNull;
    if (param == null) continue;
    final code = '${param['chargeItemCode'] ?? ''}'.trim();
    final price = value.chargeItemPrices[code];
    if (price != null && price.enabled) {
      prices[tier.key] = price.points;
    } else {
      broken.add('${tier.value}的计费项 $code ${price == null ? '不存在' : '是停用的'}');
    }
  }
  if (prices.isEmpty) {
    return _VideoSettings(
      problem:
          '换成 ${target.name} 后没有一档清晰度报得出价，MV 会停掉，所以没有切换。${broken.join('，')}。先到“积分计费”页处理好再切换。',
    );
  }

  final current = '${next['defaultQualityTier'] ?? 'HD'}';
  final chosen = prices.containsKey(current)
      ? current
      : prices.containsKey('HD')
      ? 'HD'
      : prices.keys.first;
  if (chosen != current) {
    next['defaultQualityTier'] = chosen;
    changed = true;
  }
  final fee = value.settings.numbers['storyboardFeePoints'] ?? 0;
  final price = prices[chosen];
  if (price != null && fee > price) {
    return _VideoSettings(
      problem: '分镜费 $fee 积分比换完后的价格 $price 积分还高。先在下面把分镜费调低并保存，再切换。',
    );
  }
  final missing = [
    for (final tier in melodeerMvQualityTiers.entries)
      if (!prices.containsKey(tier.key)) tier.value,
  ];
  return _VideoSettings(
    settings: changed ? next : null,
    lines: [
      '换完有：${[for (final e in prices.entries) '${melodeerMvQualityTiers[e.key]} ${e.value ?? '-'} 积分'].join('、')}'
          '${missing.isEmpty ? '' : '；没有${missing.join('、')}'}',
      if (chosen != current)
        '默认清晰度从${melodeerMvQualityTiers[current] ?? current}改成${melodeerMvQualityTiers[chosen]}',
    ],
  );
}
