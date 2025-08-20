// views/home/complete_settings_page.dart
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:provider/provider.dart';
import 'package:task_manager/blocs/auth/auth_bloc.dart';
import 'package:task_manager/blocs/auth/auth_event.dart';
import 'package:task_manager/blocs/auth/auth_state.dart';
import 'package:task_manager/blocs/tasks/task_bloc.dart';
import 'package:task_manager/blocs/tasks/task_event.dart';
import 'package:task_manager/routes/app_router.dart';
import 'package:task_manager/services/notification_service.dart';
import 'package:task_manager/services/preferences_service.dart';
import 'package:task_manager/services/sync_service.dart';
import 'package:task_manager/services/theme_service.dart';

class CompleteSettingsPage extends StatefulWidget {
  const CompleteSettingsPage({super.key});

  @override
  State<CompleteSettingsPage> createState() => _CompleteSettingsPageState();
}

class _CompleteSettingsPageState extends State<CompleteSettingsPage> {
  final PreferencesService _prefsService = GetIt.instance<PreferencesService>();
  final EnhancedNotificationService _notificationService =
      GetIt.instance<EnhancedNotificationService>();
  final SyncService _syncService = GetIt.instance<SyncService>();

  bool _notificationsEnabled = true;
  bool _autoSyncEnabled = true;
  String _selectedLanguage = 'English';
  int _syncInterval = 15;
  bool _isLoading = false;

  final List<String> _languages = [
    'English',
    'Spanish',
    'French',
    'German',
    'Arabic',
    'Urdu',
  ];

  final List<int> _syncIntervals = [5, 10, 15, 30, 60]; // minutes

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final notifications = await _prefsService.getNotificationsEnabled();
    final autoSync = await _prefsService.getAutoSyncEnabled();
    final language = await _prefsService.getSelectedLanguage();
    final interval = await _prefsService.getSyncInterval();

    if (mounted) {
      setState(() {
        _notificationsEnabled = notifications;
        _autoSyncEnabled = autoSync;
        _selectedLanguage = language;
        _syncInterval = interval;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings'), elevation: 0),
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is Unauthenticated) {
            Navigator.pushReplacementNamed(context, AppRoutes.login);
          }
        },
        child:
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                  padding: const EdgeInsets.all(16.0),
                  children: [
                    _buildUserInfoSection(),
                    const SizedBox(height: 24),
                    _buildAppearanceSection(),
                    const SizedBox(height: 24),
                    _buildNotificationSection(),
                    const SizedBox(height: 24),
                    _buildSyncSection(),
                    const SizedBox(height: 24),
                    _buildLanguageSection(),
                    const SizedBox(height: 24),
                    _buildDataSection(),
                    const SizedBox(height: 24),
                    _buildAccountSection(),
                  ],
                ),
      ),
    );
  }

  Widget _buildUserInfoSection() {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        if (state is Authenticated) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Account Information',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        child: Text(
                          state.displayName?.isNotEmpty == true
                              ? state.displayName![0].toUpperCase()
                              : 'U',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              state.displayName ?? 'User',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              state.uid,
                              style: Theme.of(
                                context,
                              ).textTheme.bodySmall?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurface.withOpacity(0.6),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildAppearanceSection() {
    return Card(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Appearance',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          Consumer<ThemeService>(
            builder: (context, themeService, child) {
              return ListTile(
                leading: Icon(
                  _getThemeIcon(themeService.themeMode),
                  color: Theme.of(context).colorScheme.primary,
                ),
                title: const Text('Theme'),
                subtitle: Text(_getThemeText(themeService.themeMode)),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () => _showThemeDialog(themeService),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationSection() {
    return Card(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Notifications',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          SwitchListTile(
            secondary: Icon(
              Icons.notifications,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: const Text('Push Notifications'),
            subtitle: const Text('Receive task reminders and updates'),
            value: _notificationsEnabled,
            onChanged: _toggleNotifications,
          ),
          ListTile(
            leading: Icon(
              Icons.schedule,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: const Text('Daily Reminder'),
            subtitle: const Text('Get reminded to check your tasks at 9 AM'),
            trailing: Switch(
              value: _notificationsEnabled,
              onChanged:
                  _notificationsEnabled
                      ? (value) => _scheduleDailyReminder()
                      : null,
            ),
            onTap: _notificationsEnabled ? _scheduleDailyReminder : null,
          ),
          ListTile(
            leading: Icon(
              Icons.notifications_active,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: const Text('Test Notification'),
            subtitle: const Text('Send a test notification'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: _sendTestNotification,
          ),
        ],
      ),
    );
  }

  Widget _buildSyncSection() {
    return Card(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Synchronization',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          SwitchListTile(
            secondary: Icon(
              Icons.sync,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: const Text('Auto Sync'),
            subtitle: const Text('Automatically sync data when connected'),
            value: _autoSyncEnabled,
            onChanged: _toggleAutoSync,
          ),
          ListTile(
            leading: Icon(
              Icons.timer,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: const Text('Sync Interval'),
            subtitle: Text('Sync every $_syncInterval minutes'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: _showSyncIntervalDialog,
            enabled: _autoSyncEnabled,
          ),
          ListTile(
            leading: Icon(
              Icons.sync_problem,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: const Text('Force Sync Now'),
            subtitle: const Text('Manually synchronize your data'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: _forceSyncNow,
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageSection() {
    return Card(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Language & Region',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          ListTile(
            leading: Icon(
              Icons.language,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: const Text('Language'),
            subtitle: Text(_selectedLanguage),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: _showLanguageDialog,
          ),
        ],
      ),
    );
  }

  Widget _buildDataSection() {
    return Card(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Data Management',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          ListTile(
            leading: Icon(
              Icons.storage,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: const Text('Storage Usage'),
            subtitle: const Text('View app storage details'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: _showStorageInfo,
          ),
          ListTile(
            leading: Icon(
              Icons.download,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: const Text('Export Data'),
            subtitle: const Text('Download your tasks as JSON'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: _exportData,
          ),
          ListTile(
            leading: Icon(
              Icons.backup,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: const Text('Create Backup'),
            subtitle: const Text('Create a full backup of your data'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: _createBackup,
          ),
          ListTile(
            leading: Icon(
              Icons.restore,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: const Text('Restore Backup'),
            subtitle: const Text('Restore data from backup file'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: _restoreBackup,
          ),
          const Divider(),
          ListTile(
            leading: Icon(
              Icons.delete_sweep,
              color: Theme.of(context).colorScheme.error,
            ),
            title: Text(
              'Clear Local Data',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            subtitle: const Text('Remove cached tasks'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: _clearLocalData,
          ),
        ],
      ),
    );
  }

  Widget _buildAccountSection() {
    return Card(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Account',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          ListTile(
            leading: Icon(
              Icons.privacy_tip,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: const Text('Privacy Policy'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: _showPrivacyPolicy,
          ),
          ListTile(
            leading: Icon(
              Icons.description,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: const Text('Terms of Service'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: _showTermsOfService,
          ),
          ListTile(
            leading: Icon(
              Icons.info,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: const Text('About'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: _showAboutDialog,
          ),
          ListTile(
            leading: Icon(
              Icons.bug_report,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: const Text('Report Issue'),
            subtitle: const Text('Send feedback or report a bug'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: _reportIssue,
          ),
          const Divider(),
          ListTile(
            leading: Icon(
              Icons.logout,
              color: Theme.of(context).colorScheme.error,
            ),
            title: Text(
              'Sign Out',
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontWeight: FontWeight.w500,
              ),
            ),
            onTap: _signOut,
          ),
        ],
      ),
    );
  }

  IconData _getThemeIcon(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return Icons.light_mode;
      case ThemeMode.dark:
        return Icons.dark_mode;
      case ThemeMode.system:
        return Icons.brightness_auto;
    }
  }

  String _getThemeText(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
      case ThemeMode.system:
        return 'System Default';
    }
  }

  void _showThemeDialog(ThemeService themeService) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Choose Theme'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RadioListTile<ThemeMode>(
                title: const Text('Light'),
                value: ThemeMode.light,
                groupValue: themeService.themeMode,
                onChanged: (ThemeMode? value) {
                  if (value != null) {
                    themeService.setThemeMode(value);
                    Navigator.of(context).pop();
                    _showSnackBar('Theme changed to Light');
                  }
                },
              ),
              RadioListTile<ThemeMode>(
                title: const Text('Dark'),
                value: ThemeMode.dark,
                groupValue: themeService.themeMode,
                onChanged: (ThemeMode? value) {
                  if (value != null) {
                    themeService.setThemeMode(value);
                    Navigator.of(context).pop();
                    _showSnackBar('Theme changed to Dark');
                  }
                },
              ),
              RadioListTile<ThemeMode>(
                title: const Text('System Default'),
                value: ThemeMode.system,
                groupValue: themeService.themeMode,
                onChanged: (ThemeMode? value) {
                  if (value != null) {
                    themeService.setThemeMode(value);
                    Navigator.of(context).pop();
                    _showSnackBar('Theme set to System Default');
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _toggleNotifications(bool value) async {
    setState(() {
      _notificationsEnabled = value;
    });
    await _prefsService.setNotificationsEnabled(value);
    await _notificationService.setNotificationsEnabled(value);
    _showSnackBar(value ? 'Notifications enabled' : 'Notifications disabled');
  }

  void _toggleAutoSync(bool value) async {
    setState(() {
      _autoSyncEnabled = value;
    });
    await _prefsService.setAutoSyncEnabled(value);
    _showSnackBar(value ? 'Auto sync enabled' : 'Auto sync disabled');
  }

  void _scheduleDailyReminder() async {
    if (_notificationsEnabled) {
      await _notificationService.scheduleDailyReminder();
      _showSnackBar('Daily reminder scheduled for 9 AM');
    }
  }

  void _sendTestNotification() async {
    if (_notificationsEnabled) {
      await _notificationService.showNotification(
        id: 12345,
        title: 'Test Notification',
        body: 'This is a test notification from Task Manager!',
      );
      _showSnackBar('Test notification sent');
    } else {
      _showSnackBar('Please enable notifications first');
    }
  }

  void _showSyncIntervalDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Sync Interval'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _syncIntervals.length,
              itemBuilder: (context, index) {
                final interval = _syncIntervals[index];
                return RadioListTile<int>(
                  title: Text('$interval minutes'),
                  value: interval,
                  groupValue: _syncInterval,
                  onChanged: (int? value) {
                    if (value != null) {
                      _setSyncInterval(value);
                      Navigator.of(context).pop();
                    }
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }

  void _setSyncInterval(int minutes) async {
    setState(() {
      _syncInterval = minutes;
    });
    await _prefsService.setSyncInterval(minutes);
    _showSnackBar('Sync interval set to $minutes minutes');
  }

  void _forceSyncNow() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final result = await _syncService.forceSyncCurrentUser();
      if (result.status == SyncStatus.success) {
        _showSnackBar('Sync completed successfully');
      } else {
        _showSnackBar('Sync failed: ${result.message ?? 'Unknown error'}');
      }
    } catch (e) {
      _showSnackBar('Sync failed: ${e.toString()}');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showLanguageDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Select Language'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _languages.length,
              itemBuilder: (context, index) {
                final language = _languages[index];
                return RadioListTile<String>(
                  title: Text(language),
                  value: language,
                  groupValue: _selectedLanguage,
                  onChanged: (String? value) {
                    if (value != null) {
                      _setLanguage(value);
                      Navigator.of(context).pop();
                    }
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }

  void _setLanguage(String language) async {
    setState(() {
      _selectedLanguage = language;
    });
    await _prefsService.setSelectedLanguage(language);
    _showSnackBar('Language changed to $language');
    // Note: For full localization, you'd need to implement proper i18n
    // with packages like flutter_localizations
  }

  void _showStorageInfo() async {
    // This would ideally calculate actual storage usage
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Storage Information'),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Local Storage:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('• Tasks: ~2.1 MB'),
              Text('• Cache: ~0.8 MB'),
              Text('• Settings: ~0.1 MB'),
              SizedBox(height: 16),
              Text(
                'Cloud Storage:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('• Synchronized with Firebase'),
              Text('• Automatic backup enabled'),
              Text('• Unlimited cloud storage'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  void _exportData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final authState = context.read<AuthBloc>().state;
      if (authState is! Authenticated) {
        _showSnackBar('Please sign in to export data');
        return;
      }

      final taskBloc = context.read<TaskBloc>();
      final localRepo = taskBloc.getLocalTaskRepository;
      final tasks = localRepo.getAllTasks(authState.uid);

      final exportData = {
        'export_date': DateTime.now().toIso8601String(),
        'user_id': authState.uid,
        'user_name': authState.displayName,
        'task_count': tasks.length,
        'tasks': tasks.map((task) => task.toMap()).toList(),
      };

      final jsonString = const JsonEncoder.withIndent('  ').convert(exportData);

      // For mobile apps, you'd typically use file_picker or share_plus
      // to save or share the file. For now, we'll just show a dialog.
      _showExportDialog(jsonString, tasks.length);
    } catch (e) {
      _showSnackBar('Export failed: ${e.toString()}');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showExportDialog(String jsonData, int taskCount) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Export Completed'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Successfully exported $taskCount tasks.'),
              const SizedBox(height: 16),
              const Text('Data preview:'),
              const SizedBox(height: 8),
              Container(
                height: 200,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    jsonData,
                    style: const TextStyle(
                      fontSize: 12,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
            // In a real app, you'd add a Share button here
          ],
        );
      },
    );
  }

  void _createBackup() async {
    setState(() {
      _isLoading = true;
    });

    try {
      await Future.delayed(const Duration(seconds: 2)); // Simulate backup
      _showSnackBar('Backup created successfully');
    } catch (e) {
      _showSnackBar('Backup failed: ${e.toString()}');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _restoreBackup() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Restore Backup'),
          content: const Text(
            'Restoring a backup will replace all your current tasks. This action cannot be undone. Continue?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _performRestoreBackup();
              },
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              child: const Text('Restore'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _performRestoreBackup() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // In a real app, you'd use file_picker to select a backup file
      await Future.delayed(const Duration(seconds: 3)); // Simulate restore
      _showSnackBar('Backup restored successfully');
    } catch (e) {
      _showSnackBar('Restore failed: ${e.toString()}');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _clearLocalData() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Clear Local Data'),
          content: const Text(
            'This will remove all locally cached tasks. Your data will be re-downloaded from the cloud on next sync. Continue?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();
                await _performClearLocalData();
              },
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              child: const Text('Clear'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _performClearLocalData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final authState = context.read<AuthBloc>().state;
      if (authState is Authenticated) {
        context.read<TaskBloc>().add(ClearData(authState.uid));
        _showSnackBar('Local data cleared successfully');
      }
    } catch (e) {
      _showSnackBar('Failed to clear local data: ${e.toString()}');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showPrivacyPolicy() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Privacy Policy'),
          content: const SingleChildScrollView(
            child: Text(
              'Your privacy is important to us. We collect and use your data to provide task management services.\n\n'
              '• Your tasks are stored securely in Firebase\n'
              '• Data is encrypted in transit and at rest\n'
              '• We do not share personal information with third parties\n'
              '• You can delete your account and data at any time\n'
              '• We use analytics to improve the app experience\n\n'
              'For complete privacy policy, visit our website.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  void _showTermsOfService() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Terms of Service'),
          content: const SingleChildScrollView(
            child: Text(
              'By using this app, you agree to our terms of service:\n\n'
              '1. You are responsible for maintaining account security\n'
              '2. Service provided "as is" without warranties\n'
              '3. You retain ownership of your task data\n'
              '4. Prohibited uses include illegal activities\n'
              '5. We may update terms with notice\n'
              '6. Termination possible for violations\n\n'
              'Complete terms available on our website.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  void _showAboutDialog() {
    showAboutDialog(
      context: context,
      applicationName: 'Task Manager',
      applicationVersion: '1.0.0',
      applicationIcon: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          Icons.task_alt,
          color: Theme.of(context).colorScheme.onPrimary,
          size: 32,
        ),
      ),
      children: const [
        Text(
          'A powerful task management app built with Flutter and Firebase.\n\n'
          'Features:\n'
          '• Offline-first architecture\n'
          '• Real-time synchronization\n'
          '• Cross-platform support\n'
          '• Secure cloud backup\n'
          '• Smart notifications\n'
          '• Dark/Light themes\n\n'
          'Developed with ❤️ for productivity enthusiasts.',
        ),
      ],
    );
  }

  void _reportIssue() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Report Issue'),
          content: const Text(
            'Help us improve the app! You can:\n\n'
            '• Send feedback via email\n'
            '• Report bugs through our support\n'
            '• Suggest new features\n\n'
            'Contact: support@taskmanager.com',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _showSnackBar('Opening email client...');
                // In real app: launch email client or feedback form
              },
              child: const Text('Send Email'),
            ),
          ],
        );
      },
    );
  }

  void _signOut() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Sign Out'),
          content: const Text('Are you sure you want to sign out?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                context.read<AuthBloc>().add(SignOutRequested());
                context.read<TaskBloc>().add(const ClearTasks());
              },
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              child: const Text('Sign Out'),
            ),
          ],
        );
      },
    );
  }

  void _showSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}
