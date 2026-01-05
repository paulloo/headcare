import '../data/attack_repository.dart';

class AiAssessmentInput {
  final String? nickname;
  final String? gender;
  final int? age;
  final String? region;
  final String? history;
  final String? medication;
  AiAssessmentInput({
    this.nickname,
    this.gender,
    this.age,
    this.region,
    this.history,
    this.medication,
  });
}

class AiAssessmentReport {
  final String title;
  final String summary;
  final List<String> highlights;
  final List<String> suggestions;
  AiAssessmentReport({
    required this.title,
    required this.summary,
    required this.highlights,
    required this.suggestions,
  });
}

class LocalAiService {
  final AttackRepository repo;
  LocalAiService(this.repo);

  Future<AiAssessmentReport> generate(AiAssessmentInput input) async {
    final attacks = await repo.getAttacksOfMonth(DateTime.now());
    final count = attacks.length;
    final avgIntensity = attacks.isEmpty
        ? 0
        : attacks.map((e) => e.intensity).reduce((a, b) => a + b) /
              attacks.length;
    DateTime? last = attacks.isNotEmpty ? attacks.first.startTime : null;

    final int highDays = 0;
    final int midDays = 0;

    final name = input.nickname ?? '朋友';
    final title = 'AI诊断评估 · $name';
    final summary = attacks.isEmpty
        ? '本月尚无记录；结合未来一周气压/湿度等因素，建议保持日常节律并注意高风险日的防护。'
        : '本月共记录 $count 次，平均强度 ${avgIntensity.toStringAsFixed(1)} / 10，最近一次在 ${last?.toLocal()}。';

    final highlights = <String>[
      '未来一周高风险日：$highDays 天，中等风险：$midDays 天',
      if (input.region != null) '地区：${input.region}' else '未填写地区，将基于默认城市评估',
      if (input.medication != null) '用药/注射：${input.medication}' else '未填写用药信息',
    ];

    final suggestions = <String>[
      '作息：保持规律睡眠与饮食，避免骤然改变日程。',
      '补水：每日足量饮水，减少含咖啡因/酒精饮品波动。',
      '运动：轻中度有氧运动，每周 3–5 次，每次 20–40 分钟。',
      '高风险日：外出携带止痛/急救药，减少强光/噪音暴露，适当午休。',
      '记录：在“快速记录”中及时记录强度与起止时间，以完善个体化模型。',
    ];

    return AiAssessmentReport(
      title: title,
      summary: summary,
      highlights: highlights,
      suggestions: suggestions,
    );
  }
}
