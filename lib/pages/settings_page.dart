import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import '../data/attack_repository.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final List<String> _cities = const [
    'Beijing',
    'Shanghai',
    'Suzhou',
    'Shenzhen',
    'Guangzhou',
    'Chengdu',
    'Hangzhou',
    'Nanjing',
  ];
  String _selectedCity = 'Suzhou';
  final TextEditingController _nicknameCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadCity();
    _loadProfile();
  }

  @override
  void dispose() {
    _nicknameCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCity() async {
    final prefs = await SharedPreferences.getInstance();
    final city = prefs.getString('city') ?? 'Suzhou';
    setState(() => _selectedCity = _cities.contains(city) ? city : 'Suzhou');
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    _nicknameCtrl.text = prefs.getString('nickname') ?? '';
    setState(() {});
  }

  Future<void> _saveCity() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('city', _selectedCity);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('已保存城市：$_selectedCity')));
  }

  Future<void> _useLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('定位服务未开启')));
        return;
      }
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('定位权限被拒绝')));
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      final placemarks = await placemarkFromCoordinates(
        pos.latitude,
        pos.longitude,
      );
      final city = placemarks.isNotEmpty
          ? (placemarks.first.locality ??
                placemarks.first.administrativeArea ??
                'Suzhou')
          : 'Suzhou';
      setState(() => _selectedCity = city);
      await _saveCity();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('定位失败: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('我的')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const _SectionHeader('资料'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _nicknameCtrl,
                    decoration: const InputDecoration(
                      labelText: '昵称',
                      hintText: '如：小王',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton(
                      onPressed: () async {
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.setString(
                          'nickname',
                          _nicknameCtrl.text.trim(),
                        );
                        if (!mounted) return;
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(const SnackBar(content: Text('已保存昵称')));
                      },
                      child: const Text('保存昵称'),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 24),
            const _SectionHeader('天气'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedCity,
                      items: _cities
                          .map(
                            (c) => DropdownMenuItem(value: c, child: Text(c)),
                          )
                          .toList(),
                      onChanged: (v) =>
                          setState(() => _selectedCity = v ?? _selectedCity),
                      decoration: const InputDecoration(labelText: '城市'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(onPressed: _saveCity, child: const Text('保存')),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    onPressed: _useLocation,
                    child: const Text('定位'),
                  ),
                ],
              ),
            ),
            const Divider(height: 24),
            const _SectionHeader('数据'),
            ListTile(
              leading: const Icon(
                Icons.delete_forever,
                color: Colors.redAccent,
              ),
              title: const Text('清除所有数据'),
              subtitle: const Text('删除本地数据库中所有记录'),
              onTap: () => _confirmAndClear(context),
            ),
            const Divider(height: 0),
            const _SectionHeader('其他'),
            const ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('关于'),
              subtitle: Text('One Company MVP'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmAndClear(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('清除所有数据'),
          content: const Text('此操作不可恢复，确定要删除所有记录吗？'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('清除'),
            ),
          ],
        );
      },
    );
    if (confirmed == true) {
      await attackRepository.clearAll();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('first_run_at', DateTime.now().millisecondsSinceEpoch);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('已清除所有数据')));
      }
    }
  }
}

class _SectionHeader extends StatelessWidget {
  final String text;
  const _SectionHeader(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}
