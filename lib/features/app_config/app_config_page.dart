import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database_service.dart';
import '../../core/models.dart';

class AppConfigPage extends ConsumerStatefulWidget {
  const AppConfigPage({super.key});
  @override
  ConsumerState<AppConfigPage> createState() => _AppConfigPageState();
}

class _AppConfigPageState extends ConsumerState<AppConfigPage> {
  final _formKey = GlobalKey<FormState>();
  final _appVersion = TextEditingController();
  final _adDuration = TextEditingController();
  final _updateUrl = TextEditingController();
  bool _isAllAdEnable = true;
  bool _updateCompulsory = false;
  String? _docId;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final service = ref.read(databaseServiceProvider);
    try {
      final config = await service.getAppConfig();
      if (config != null) {
        setState(() {
          _docId = config.id;
          _appVersion.text = config.appVersion.toString();
          _adDuration.text = config.adDurationMs.toString();
          _updateUrl.text = config.updateUrl;
          _isAllAdEnable = config.isAllAdEnable;
          _updateCompulsory = config.updateCompulsory;
        });
      }
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final service = ref.read(databaseServiceProvider);
    final model = AppConfigModel(
      id: _docId ?? '',
      appVersion: int.parse(_appVersion.text),
      adDurationMs: int.parse(_adDuration.text),
      isAllAdEnable: _isAllAdEnable,
      updateCompulsory: _updateCompulsory,
      updateUrl: _updateUrl.text.trim(),
    );
    try {
      await service.upsertAppConfig(model, id: _docId);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Saved')));
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Save failed')));
    }
  }

  @override
  void dispose() {
    _appVersion.dispose();
    _adDuration.dispose();
    _updateUrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: _appVersion,
                      decoration:
                          const InputDecoration(labelText: 'App Version'),
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        final n = int.tryParse(v ?? '');
                        if (n == null || n < 1) return 'Min 1';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _adDuration,
                      decoration:
                          const InputDecoration(labelText: 'Ad Duration (ms)'),
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        final n = int.tryParse(v ?? '');
                        if (n == null || n < 0) return 'Invalid';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                        value: _isAllAdEnable,
                        onChanged: (v) => setState(() => _isAllAdEnable = v),
                        title: const Text('All Ads Enable')),
                    SwitchListTile(
                        value: _updateCompulsory,
                        onChanged: (v) => setState(() => _updateCompulsory = v),
                        title: const Text('Update Compulsory')),
                    TextFormField(
                      controller: _updateUrl,
                      decoration:
                          const InputDecoration(labelText: 'Update URL'),
                      validator: (v) =>
                          v != null && v.isNotEmpty ? null : 'Required',
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                            onPressed: _save, child: const Text('Save'))),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
