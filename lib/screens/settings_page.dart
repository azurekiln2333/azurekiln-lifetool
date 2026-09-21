import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/life_item.dart';
import '../services/image_asset_store.dart';
import 'statistics_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({
    required this.items,
    required this.loadError,
    required this.onImport,
    required this.onExport,
    this.onLocaleChanged,
    super.key,
  });

  final List<LifeItem> items;
  final String? loadError;
  final VoidCallback onImport;
  final VoidCallback onExport;
  final ValueChanged<Locale>? onLocaleChanged;

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        if (loadError != null)
          Card(
            color: Theme.of(context).colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(loadError!),
            ),
          ),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.folder_zip_outlined),
                title: Text(text.dataSettings),
                subtitle: Text(text.dataSettingsDescription),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(
                  context,
                  DataSettingsPage(onImport: onImport, onExport: onExport),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.perm_media_outlined),
                title: Text(text.mediaSettings),
                subtitle: Text(text.mediaSettingsDescription),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(context, MediaSettingsPage(items: items)),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.language_outlined),
                title: Text(text.languageSettings),
                subtitle: Text(text.languageSettingsDescription),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(
                  context,
                  LanguageSettingsPage(onLocaleChanged: onLocaleChanged),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.query_stats_outlined),
                title: Text(text.statisticsTitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(context, StatisticsPage(items: items)),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.menu_book_outlined),
                title: Text(text.helpSettings),
                subtitle: Text(text.helpSettingsDescription),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(context, const HelpSettingsPage()),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: Text(text.aboutSettings),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(context, const AboutSettingsPage()),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class DataSettingsPage extends StatelessWidget {
  const DataSettingsPage({required this.onImport, required this.onExport, super.key});

  final VoidCallback onImport;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(text.dataSettings)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(text.backupFormatDescription),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onImport,
            icon: const Icon(Icons.file_upload_outlined),
            label: Text(text.importAction),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onExport,
            icon: const Icon(Icons.file_download_outlined),
            label: Text(text.exportAction),
          ),
        ],
      ),
    );
  }
}

class MediaSettingsPage extends StatelessWidget {
  const MediaSettingsPage({required this.items, super.key});

  final List<LifeItem> items;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final count = items.fold<int>(
      0,
      (total, item) => total +
          item.imagePaths.length +
          item.detailImagePaths.values.fold<int>(0, (sum, paths) => sum + paths.length),
    );
    return Scaffold(
      appBar: AppBar(title: Text(text.mediaSettings)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.folder_outlined),
            title: Text(text.dataDirectory),
            subtitle: FutureBuilder<String?>(
              future: imageAssetStore.applicationDirectoryPath(),
              builder: (_, snapshot) => Text(
                snapshot.data ?? text.directoryUnavailable,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.image_outlined),
            title: Text(text.imageDirectory),
            subtitle: Text(text.imageDirectoryValue),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(text.storedImageCount),
            trailing: Text('$count'),
          ),
        ],
      ),
    );
  }
}

class LanguageSettingsPage extends StatelessWidget {
  const LanguageSettingsPage({this.onLocaleChanged, super.key});

  final ValueChanged<Locale>? onLocaleChanged;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(text.languageSettings)),
      body: RadioGroup<Locale>(
        groupValue: locale.languageCode == 'en'
            ? const Locale('en', 'US')
            : const Locale('zh', 'CN'),
        onChanged: (value) {
          if (value != null) onLocaleChanged?.call(value);
        },
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            RadioListTile<Locale>(
              value: const Locale('zh', 'CN'),
              title: Text(text.languageChinese),
            ),
            RadioListTile<Locale>(
              value: const Locale('en', 'US'),
              title: Text(text.languageEnglish),
            ),
          ],
        ),
      ),
    );
  }
}

class HelpSettingsPage extends StatelessWidget {
  const HelpSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(text.helpSettings)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [Text(text.helpBody, style: Theme.of(context).textTheme.bodyLarge)],
      ),
    );
  }
}

class AboutSettingsPage extends StatelessWidget {
  const AboutSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(text.aboutSettings)),
      body: Center(child: Text('${text.appTitle}\n${text.appVersion}')),
    );
  }
}
