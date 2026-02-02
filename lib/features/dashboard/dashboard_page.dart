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
  List<AdsConfiguration> _recentAds = [];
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
        db.listAds(limit: 5, orderByUpdated: true),
      ]);

      if (mounted) {
        setState(() {
          _adsCount = (results[0] as PaginatedResponse<AdsConfiguration>).total;
          _dictionaryCount = (results[1] as PaginatedResponse<DictionaryWord>).total;
          _appConfig = results[2] as AppConfigModel?;
          _dbVersion = results[3] as DatabaseVersionModel?;
          _recentAds = (results[4] as PaginatedResponse<AdsConfiguration>).items;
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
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
          const SizedBox(height: 40),
          Row(
            children: [
              const Icon(Icons.history, size: 28),
              const SizedBox(width: 8),
              Text(
                'Recent Ads Changes',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            clipBehavior: Clip.antiAlias,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.grey.withOpacity(0.2)),
            ),
            child: DataTable(
              headingRowColor: WidgetStateProperty.all(Colors.grey.withOpacity(0.05)),
              columns: const [
                DataColumn(label: Text('Name')),
                DataColumn(label: Text('Format')),
                DataColumn(label: Text('Updated At')),
                DataColumn(label: Text('Status')),
              ],
              rows: _recentAds.map((ad) {
                return DataRow(cells: [
                  DataCell(Text(ad.name, style: const TextStyle(fontWeight: FontWeight.w500))),
                  DataCell(Text(ad.adFormat)),
                  DataCell(Text(_formatDate(ad.updatedAt))),
                  DataCell(_StatusBadge(enabled: ad.isEnable)),
                ]);
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String isoString) {
    try {
      final date = DateTime.parse(isoString).toLocal();
      return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return isoString;
    }
  }
}

class _StatusBadge extends StatelessWidget {
  final bool enabled;
  const _StatusBadge({required this.enabled});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: (enabled ? Colors.green : Colors.red).withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: (enabled ? Colors.green : Colors.red).withOpacity(0.3)),
      ),
      child: Text(
        enabled ? 'ACTIVE' : 'INACTIVE',
        style: TextStyle(
          color: enabled ? Colors.green.shade700 : Colors.red.shade700,
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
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
