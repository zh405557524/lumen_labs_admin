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

  /// 这个场景加能力是不是 MV 的；不是返回空。
  static MvModelSlot? of(String sceneCode, String capabilityType) {
    for (final slot in values) {
      if (slot.sceneCode == sceneCode.trim() &&
          slot.capabilityType == capabilityType.trim().toUpperCase()) {
        return slot;
      }
    }
    return null;
  }
}

/// 隐私说明和 App 弹窗里，MV 画面只写了这一家。
const mvPrivacyProvider = 'kie';

/// 选了别家时的提示，说法和隐私说明一致（“Kie.ai（生成歌曲和 MV 画面）”）。
const mvPrivacyHint = '隐私说明里，MV 画面只写了 Kie.ai。换成别家，要先改隐私说明和 App 弹窗。';

/// 内置推荐项：后台还没配置过也能在“模型配置”弹窗里选。参数以苹果审核总计划第 1 节第 3 条为准。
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

MvModelPreset? mvModelPreset(MvModelSlot slot, String provider, String model) {
  for (final preset in mvModelPresets) {
    if (preset.slot == slot &&
        mvSwitchKey(preset.providerCode, preset.modelCode) ==
            mvSwitchKey(provider, model)) {
      return preset;
    }
  }
  return null;
}

/// 某个场景、能力现在会用哪个，选法同后端 chooseEnabledModel：启用的里默认优先，再按排序、编号。
AiModelConfig? aiModelInUse(
  String sceneCode,
  String capabilityType,
  List<AiModelConfig> models,
) {
  final enabled =
      models
          .where(
            (m) =>
                m.enabled &&
                m.sceneCode == sceneCode &&
                m.capabilityType.toUpperCase() == capabilityType.toUpperCase(),
          )
          .toList()
        ..sort((a, b) {
          if (a.defaultFlag != b.defaultFlag) return a.defaultFlag ? -1 : 1;
          final order = a.sortOrder.compareTo(b.sortOrder);
          if (order != 0) return order;
          return (int.tryParse(a.id) ?? 0).compareTo(int.tryParse(b.id) ?? 0);
        });
  return enabled.firstOrNull;
}

AiModelProvider? _provider(List<AiModelProvider> providers, String code) {
  for (final item in providers) {
    if (item.providerCode.toLowerCase() == code.trim().toLowerCase()) {
      return item;
    }
  }
  return null;
}

/// 商家名 + 模型名。
String aiModelDisplayName(
  AiModelConfig model, [
  List<AiModelProvider> providers = const [],
]) {
  final provider = [
    _provider(providers, model.providerCode)?.providerName.trim() ?? '',
    model.providerName.trim(),
    model.providerCode,
  ].firstWhere((name) => name.isNotEmpty, orElse: () => '-');
  final name = model.modelName.isEmpty ? model.modelCode : model.modelName;
  return '$provider · $name';
}

/// 把一个模型设成 MV 默认要做的事；不能做时 [problem] 说明原因，什么都不改。
class MvDefaultPlan {
  const MvDefaultPlan({
    required this.model,
    required this.sameModel,
    this.problem,
    this.lines = const [],
    this.settings,
  });

  /// 要保存成默认的模型（id 为空是新建）。
  final AiModelConfig model;

  /// 现在用的就是它，只是改别的字段。
  final bool sameModel;
  final String? problem;

  /// 确认框里逐条列出的话。
  final List<String> lines;

  /// 要先保存的整份 MV 参数；不用改时为空。
  final Map<String, dynamic>? settings;

  /// 两次算出来是不是同一件事：确认前后后台被别人改过就不一样。
  String get signature => jsonEncode({
    'problem': problem,
    'lines': lines,
    'settings': settings,
    'model': {'id': model.id, ...model.toPayload()},
  });
}

/// 按后台最新数据算出把 [target] 设成默认要做的事。
MvDefaultPlan buildMvDefaultPlan({
  required MvModelSlot slot,
  required AiModelConfig target,
  required MelodeerMvSettingsValue value,
  required List<AiModelConfig> models,
  required List<AiModelProvider> providers,
}) {
  final model = target.copyWith(defaultFlag: true, enabled: true);
  final key = mvSwitchKey(model.providerCode, model.modelCode);
  final name = aiModelDisplayName(model, providers);
  final old = aiModelInUse(slot.sceneCode, slot.capabilityType, models);
  final sameModel =
      old != null && mvSwitchKey(old.providerCode, old.modelCode) == key;
  MvDefaultPlan stop(String problem) =>
      MvDefaultPlan(model: model, sameModel: sameModel, problem: problem);

  final provider = _provider(providers, model.providerCode);
  if (provider == null || !provider.enabled) {
    final missing = provider == null;
    return stop(
      '商家“${provider?.providerName ?? model.providerCode}”${missing ? '还没有添加' : '是停用的'}，现在切不过去。'
      '先到“模型商家”里${missing ? '新增' : '启用'}编码为 ${model.providerCode} 的商家，再回来切换。',
    );
  }

  final lines = <String>[
    sameModel
        ? '${slot.label}：继续用 $name'
        : '${slot.label}：从 ${old == null ? '（没有）' : aiModelDisplayName(old, providers)} 换成 $name',
  ];
  final existing = models.where((m) => m.id == model.id).firstOrNull;
  if (existing != null && !existing.enabled) {
    lines.add('$name 现在是停用的，会同时启用');
  }
  Map<String, dynamic>? settings;
  if (slot == MvModelSlot.video) {
    final video = _videoSettings(
      value,
      key,
      name,
      mvModelPreset(slot, model.providerCode, model.modelCode),
    );
    if (video.problem != null) return stop(video.problem!);
    settings = video.settings;
    lines.addAll(video.lines);
  } else {
    lines.add('清晰度和价格不变');
  }
  if (model.providerCode.trim().toLowerCase() != mvPrivacyProvider) {
    lines.add(mvPrivacyHint);
  }
  lines.add('只影响之后新建的 MV，已经在做的照旧用原来的模型');
  if (slot == MvModelSlot.video) {
    lines.add(
      '例外：在做的 MV 如果要重做片段，会用新的出视频模型。新模型没有那档清晰度、或一次出不了那么长，就重做不了；视频还没做齐的会自动结束，积分全额退回',
    );
  }
  if (old != null && !sameModel) {
    lines.add(
      '${aiModelDisplayName(old, providers)} 不会停用，留给做到一半的 MV 用。等那些都做完了，可以在这里编辑它、关掉“启用”',
    );
  }
  return MvDefaultPlan(
    model: model,
    sameModel: sameModel,
    lines: lines,
    settings: settings,
  );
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
  String key,
  String name,
  MvModelPreset? recommended,
) {
  final next =
      jsonDecode(jsonEncode(value.rawSettings)) as Map<String, dynamic>;
  final rows = [...asList(next['videoModels'])];
  var changed = false;
  var row = rows
      .whereType<Map>()
      .map(asMap)
      .where((r) => mvSwitchKey('${r['provider']}', '${r['model']}') == key)
      .firstOrNull;
  if (row == null) {
    final preset = recommended?.videoRow;
    if (preset == null) {
      return _VideoSettings(
        problem:
            '$name 还没有视频模型参数，系统也没有它的推荐值。先不设默认、只把它存进来，再到“MV 配置”页的“视频模型参数”里给它加一行并保存，最后回这里点“设为默认”。',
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
          '换成 $name 后没有一档清晰度报得出价，MV 会停掉，所以没有切换。${broken.join('，')}。先到“积分计费”页处理好再切换。',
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
      problem: '分镜费 $fee 积分比换完后的价格 $price 积分还高。先到“MV 配置”页把分镜费调低并保存，再切换。',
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
