import 'package:flutter/material.dart';

import 'study_screen.dart';

class AppLimitsScreen extends StatefulWidget {
  const AppLimitsScreen({super.key});

  @override
  State<AppLimitsScreen> createState() => _AppLimitsScreenState();
}

class _AppLimitsScreenState extends State<AppLimitsScreen>
    with WidgetsBindingObserver {
  List<Map<String, dynamic>> _apps = [];
  bool _usage = false;
  bool _blocking = false;
  bool _loading = true;
  bool _available = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    try {
      final data = await studyChannel.invokeMapMethod<String, dynamic>('apps');
      if (!mounted || data == null) return;
      setState(() {
        _available = true;
        _usage = data['usage'] == true;
        _blocking = data['blocking'] == true;
        _apps = (data['apps'] as List)
            .map((app) => Map<String, dynamic>.from(app as Map))
            .toList();
        _loading = false;
      });
    } on Exception {
      if (mounted) {
        setState(() {
          _available = false;
          _loading = false;
        });
      }
    }
  }

  Future<void> _call(String method, [Map<String, dynamic>? args]) async {
    try {
      await studyChannel.invokeMethod<void>(method, args);
      if (method == 'limit') await _refresh();
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not change this setting.')),
        );
      }
    }
  }

  Future<void> _edit(Map<String, dynamic> app) async {
    var daily = (app['daily'] as int);
    var temporary = 0;
    var duringStudy = app['duringStudy'] == true;
    final save = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(app['label'] as String),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Block during study'),
                  value: duringStudy,
                  onChanged: (value) => update(() => duringStudy = value),
                ),
                DropdownButtonFormField<int>(
                  initialValue: daily,
                  decoration: const InputDecoration(
                    labelText: 'Daily usage limit',
                  ),
                  items: [0, 5, 10, 15, 20, 30, 45, 60, 90, 120]
                      .map(
                        (n) => DropdownMenuItem(
                          value: n,
                          child: Text(n == 0 ? 'Off' : '$n minutes'),
                        ),
                      )
                      .toList(),
                  onChanged: _usage
                      ? (value) => update(() => daily = value ?? 0)
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: temporary,
                  decoration: const InputDecoration(labelText: 'Block now'),
                  items: [-1, 0, 5, 10, 15, 25, 50, 60]
                      .map(
                        (n) => DropdownMenuItem(
                          value: n,
                          child: Text(switch (n) {
                            -1 => 'Clear timed block',
                            0 => 'Keep current setting',
                            _ => '$n minutes',
                          }),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => update(() => temporary = value ?? 0),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (save == true) {
      await _call('limit', {
        'package': app['package'],
        'daily': daily,
        'temporary': temporary,
        'duringStudy': duringStudy,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = _apps
        .where((app) => (app['label'] as String).toLowerCase().contains(_query))
        .toList();
    final mostUsed = _apps
        .where((app) => (app['used'] as int) > 0)
        .take(3)
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('App limits')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : !_available
          ? const Center(child: Text('App limits are available on Android.'))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'You choose which apps to limit. Momentum uses app names and time spent. Your data stays on this device.',
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    _blocking ? 'App blocking is on' : 'Turn on app blocking',
                  ),
                  subtitle: const Text(
                    'Android Accessibility detects a selected app and opens a short Momentum redirect when a rule applies.',
                  ),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: () => _call('accessibility'),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    _usage ? 'Usage access is on' : 'Allow usage access',
                  ),
                  subtitle: const Text(
                    'Required for daily limits and suggestions based on today’s app use.',
                  ),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: () => _call('usage'),
                ),
                if (mostUsed.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Most used today',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final app in mostUsed)
                        ActionChip(
                          label: Text(app['label'] as String),
                          onPressed: () => _edit(app),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    labelText: 'Find installed apps',
                  ),
                  onChanged: (value) =>
                      setState(() => _query = value.toLowerCase().trim()),
                ),
                for (final app in visible)
                  ListTile(
                    title: Text(app['label'] as String),
                    subtitle: Text(
                      [
                        if (_usage) '${app['used']} min today',
                        if ((app['daily'] as int) > 0)
                          '${app['daily']} min daily limit',
                        if (app['timed'] == true) 'Timed block set',
                        if (app['duringStudy'] == true) 'Blocked during study',
                        if (!_usage &&
                            app['daily'] == 0 &&
                            app['timed'] != true &&
                            app['duringStudy'] != true)
                          'Choose a block or limit',
                      ].join(' · '),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _edit(app),
                  ),
              ],
            ),
    );
  }
}
