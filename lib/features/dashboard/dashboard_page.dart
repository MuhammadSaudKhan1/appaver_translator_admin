import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database_service.dart';
import '../../core/models.dart';

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  bool _loading = true;
  int _adsCount = 0;
  int _dictionaryCount = 0;
  AppConfigModel? _appConfig;
  DatabaseVersionModel? _dbVersion;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final db = ref.read(databaseServiceProvider);
      
      final results = await Future.wait([
        db.listAds(limit: 1),
        db.listDictionary(limit: 1),
        db.getAppConfig(),
        db.getDatabaseVersion(),
      ]);

      if (mounted) {
        setState(() {
          _adsCount = (results[0] as PaginatedResponse<AdsConfiguration>).total;
          _dictionaryCount = (results[1] as PaginatedResponse<DictionaryWord>).total;
          _appConfig = results[2] as AppConfigModel?;
          _dbVersion = results[3] as DatabaseVersionModel?;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Error: $_error', style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _loadData, child: const Text('Retry')),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Dashboard Overview',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
          ),
          const SizedBox(height: 24),
          LayoutBuilder(
            builder: (context, constraints) {
              final crossAxisCount = constraints.maxWidth > 1200
                  ? 4
                  : constraints.maxWidth > 800
                      ? 3
                      : 2;
              return GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: 20,
                mainAxisSpacing: 20,
                childAspectRatio: 1.5,
                children: [
                  _SummaryCard(
                    title: 'Total Ads Config',
                    value: _adsCount.toString(),
                    icon: Icons.ads_click,
                    color: Colors.blue,
                  ),
                  _SummaryCard(
                    title: 'Dictionary Words',
                    value: _dictionaryCount.toString(),
                    icon: Icons.book,
                    color: Colors.green,
                  ),
                  _SummaryCard(
                    title: 'App Version',
                    value: _appConfig?.appVersion.toString() ?? 'N/A',
                    icon: Icons.android,
                    color: Colors.purple,
                  ),
                  _SummaryCard(
                    title: 'DB Version',
                    value: _dbVersion?.version.toString() ?? 'N/A',
                    icon: Icons.storage,
                    color: Colors.orange,
                  ),
                  _SummaryCard(
                    title: 'Global Ads Status',
                    value: (_appConfig?.isAllAdEnable ?? false) ? 'ENABLED' : 'DISABLED',
                    icon: Icons.settings_power,
                    color: (_appConfig?.isAllAdEnable ?? false) ? Colors.teal : Colors.redAccent,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(0.8), color],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: Colors.white, size: 32),
              const Icon(Icons.trending_up, color: Colors.white24, size: 24),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
