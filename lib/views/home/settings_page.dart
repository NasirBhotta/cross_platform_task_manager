import 'package:flutter/material.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: const [
          ListTile(title: Text('Theme'), subtitle: Text('Light/Dark/System')),
          ListTile(title: Text('Notifications'), subtitle: Text('On/Off')),
          ListTile(
            title: Text('Language'),
            subtitle: Text('English'),
          ), // i18n stub
        ],
      ),
    );
  }
}
