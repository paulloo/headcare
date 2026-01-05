import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:math';
import '../data/attack_repository.dart';
import '../models/attack.dart';
import 'quick_record_page.dart';
import 'history_page.dart';
import 'summary_page.dart';
import 'settings_page.dart';
import 'ai_assessment_page.dart';
import '../widgets/weekly_risk_row.dart';
import '../widgets/pulsing_fab.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  DateTime? _lastAttackTime;
  int _monthCount = 0;
  Attack? _ongoing;
  String? _nickname;
  DateTime? _attackFreeSince; // only used when no records

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final last = await attackRepository.getLastAttack();
    final count = await attackRepository.getMonthCount(DateTime.now());
    final ongoing = await attackRepository.getOngoingAttack();
    final prefs = await SharedPreferences.getInstance();
    final nick = prefs.getString('nickname');

    DateTime? attackFreeSince;
    if (ongoing == null) {
      if (last == null) {
        // No records at all – start timer from first run
        var firstRunMs = prefs.getInt('first_run_at');
        if (firstRunMs == null) {
          firstRunMs = DateTime.now().millisecondsSinceEpoch;
          await prefs.setInt('first_run_at', firstRunMs);
        }
        attackFreeSince = DateTime.fromMillisecondsSinceEpoch(
          firstRunMs,
        ).toLocal();
      } else {
        // Use the end time of the latest (ended) attack
        attackFreeSince = last.endTime ?? last.startTime;
      }
    }

    setState(() {
      _lastAttackTime = last?.startTime;
      _monthCount = count;
      _ongoing = ongoing;
      _nickname = nick;
      _attackFreeSince = attackFreeSince;
    });
  }

  int _daysSinceLast() {
    if (_lastAttackTime == null) return -1;
    final diff = DateTime.now().difference(_lastAttackTime!);
    return diff.inDays;
  }

  Future<void> _goQuickRecord() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const QuickRecordPage()),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final days = _daysSinceLast();
    return Scaffold(
      extendBody: true,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: _HeroHeader(
                  daysWithoutPain: _ongoing == null && days >= 0 ? days : null,
                  ongoing: _ongoing,
                  nickname: _nickname,
                  attackFreeSince: _attackFreeSince,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),
                    _SectionCard(
                      title: 'AI诊断',
                      trailing: IconButton(
                        icon: const Icon(Icons.more_horiz),
                        onPressed: () {},
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.primaryContainer,
                            child: Icon(
                              Icons.help_outline,
                              color: Theme.of(
                                context,
                              ).colorScheme.onPrimaryContainer,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '你是否接受过诊断？',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 10,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    FilledButton(
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                const AiAssessmentPage(),
                                          ),
                                        );
                                      },
                                      child: const Text('去评估'),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.secondaryContainer,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Text(
                                        'NEW',
                                        style: TextStyle(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.onSecondaryContainer,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '本月已记录 $_monthCount 次',
                                  style: TextStyle(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    _SectionCard(
                      title: '气压变化预测',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [SizedBox(height: 6), WeeklyRiskRow()],
                      ),
                    ),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: PulsingFab(onPressed: _goQuickRecord),
      bottomNavigationBar: _BottomBar(
        onTapHistory: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const HistoryPage()),
          );
        },
        onTapSummary: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SummaryPage()),
          );
        },
      ),
    );
  }
}

class _HeroHeader extends StatefulWidget {
  final int? daysWithoutPain;
  final Attack? ongoing;
  final String? nickname;
  final DateTime? attackFreeSince;
  const _HeroHeader({
    this.daysWithoutPain,
    this.ongoing,
    this.nickname,
    this.attackFreeSince,
  });

  @override
  State<_HeroHeader> createState() => _HeroHeaderState();
}

class _HeroHeaderState extends State<_HeroHeader> {
  late final Ticker _ticker;
  Duration _tick = Duration.zero;
  String? _statusPhrase;

  static const List<String> _phrases = [
    '神清气爽',
    '轻松自在',
    '一切安好',
    '状态不错',
    '风平浪静',
    '精神抖擞',
    '舒畅安稳',
  ];

  @override
  void initState() {
    super.initState();
    // simple ticker to refresh header every second
    _ticker = Ticker((_) {
      if (mounted) setState(() => _tick = _tick + const Duration(seconds: 1));
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  String _fmtElapsed(Duration d) {
    final days = d.inDays;
    final h = d.inHours % 24;
    final m = d.inMinutes % 60;
    if (days > 0) return '$days 天 $h 小时 $m 分钟';
    if (h > 0) return '$h 小时 $m 分钟';
    if (m > 0) return '$m 分钟';
    return '${d.inSeconds % 60} 秒';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bool hasOngoing = widget.ongoing != null;
    final String name =
        (widget.nickname == null || widget.nickname!.trim().isEmpty)
        ? '朋友'
        : widget.nickname!.trim();
    final String line1 = hasOngoing ? '安好，慢慢来，$name' : '你好，$name';
    String line2;
    String line3;
    if (hasOngoing) {
      line2 =
          '这次头痛已持续 ${_fmtElapsed(DateTime.now().difference(widget.ongoing!.startTime))}';
      line3 = '';
    } else if (widget.attackFreeSince != null) {
      // No ongoing attack; show live attack-free timer from last结束或首次使用
      _statusPhrase ??= _phrases[Random().nextInt(_phrases.length)];
      final elapsed = DateTime.now().difference(widget.attackFreeSince!);
      line2 = _statusPhrase!;
      line3 = '没有偏头痛 ${_fmtElapsed(elapsed)}';
    } else {
      // Fallback
      _statusPhrase ??= _phrases[Random().nextInt(_phrases.length)];
      line2 = _statusPhrase!;
      final d = widget.daysWithoutPain ?? 0;
      line3 = d > 0 ? '没有偏头痛 $d 天' : '';
    }

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF242A36), Color(0xFF1A1E27)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
          bottomLeft: Radius.elliptical(240, 60),
          bottomRight: Radius.elliptical(240, 60),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.menu),
                color: cs.onSurface,
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SettingsPage()),
                  );
                },
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.notifications_none),
                color: cs.onSurface,
                onPressed: () {},
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      line1,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(line2),
                    if (!hasOngoing && line3.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        line3,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 16),
              CircleAvatar(
                radius: 44,
                backgroundColor: cs.primaryContainer,
                child: Icon(
                  Icons.person,
                  color: cs.onPrimaryContainer,
                  size: 42,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? trailing;
  const _SectionCard({required this.title, required this.child, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  final VoidCallback? onTapHistory;
  final VoidCallback? onTapSummary;
  const _BottomBar({this.onTapHistory, this.onTapSummary});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return BottomAppBar(
      color: const Color(0xFF1A1E27),
      shape: const CircularNotchedRectangle(),
      notchMargin: 8,
      child: SizedBox(
        height: 64,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _BarItem(icon: Icons.home_outlined, onPressed: () {}),
            _BarItem(icon: Icons.chat_bubble_outline, onPressed: onTapHistory),
            const SizedBox(width: 36),
            _BarItem(icon: Icons.grid_view_rounded, onPressed: onTapSummary),
            _BarItem(icon: Icons.person_outline, onPressed: () {}),
          ],
        ),
      ),
    );
  }
}

class _BarItem extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  const _BarItem({required this.icon, this.onPressed});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return IconButton(
      icon: Icon(icon, color: cs.onSurfaceVariant),
      onPressed: onPressed ?? () {},
    );
  }
}
