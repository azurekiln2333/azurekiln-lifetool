import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/item_repository.dart';
import 'data/workspace_repository.dart';
import 'l10n/app_localizations.dart';
import 'screens/home_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(_systemUiOverlayStyle);
  runApp(const LifeToolApp());
}

const _systemUiOverlayStyle = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  systemNavigationBarColor: Colors.transparent,
  systemStatusBarContrastEnforced: false,
  systemNavigationBarContrastEnforced: false,
  systemNavigationBarDividerColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  systemNavigationBarIconBrightness: Brightness.dark,
);

class LifeToolApp extends StatefulWidget {
  const LifeToolApp({super.key, this.repository, this.workspaceRepository});

  final ItemRepository? repository;
  final WorkspaceRepository? workspaceRepository;

  @override
  State<LifeToolApp> createState() => _LifeToolAppState();
}

class _LifeToolAppState extends State<LifeToolApp> {
  Locale _locale = const Locale('zh', 'CN');
  late final WorkspaceRepository _workspaceRepository =
      widget.workspaceRepository ?? WorkspaceRepository();
  late final ItemRepository _repository =
      widget.repository ??
      SharedPreferencesItemRepository(
        workspaceRepository: _workspaceRepository,
      );

  @override
  void initState() {
    super.initState();
    _loadLocale();
  }

  Future<void> _loadLocale() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final languageCode = preferences.getString('lifetool.locale');
      if (!mounted || languageCode == null) return;
      setState(() {
        _locale = languageCode == 'en'
            ? const Locale('en', 'US')
            : const Locale('zh', 'CN');
      });
    } on Object {
      // Chinese is the safe default when preferences are unavailable.
    }
  }

  Future<void> _changeLocale(Locale locale) async {
    setState(() => _locale = locale);
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString('lifetool.locale', locale.languageCode);
    } on Object {
      // The current session still uses the selected locale.
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF4F6357),
      brightness: Brightness.light,
    );
    return MaterialApp(
      title: AppLocalizations(_locale).appTitle,
      debugShowCheckedModeBanner: false,
      locale: _locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: colorScheme.surface,
        appBarTheme: AppBarTheme(
          backgroundColor: colorScheme.surface,
          foregroundColor: colorScheme.onSurface,
          centerTitle: false,
          systemOverlayStyle: _systemUiOverlayStyle,
        ),
        cardTheme: CardThemeData(
          margin: EdgeInsets.zero,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: colorScheme.surfaceContainerHighest.withValues(
            alpha: 0.45,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: colorScheme.primary, width: 2),
          ),
        ),
      ),
      home: HomePage(
        repository: _repository,
        workspaceRepository: _workspaceRepository,
        onLocaleChanged: _changeLocale,
      ),
    );
  }
}
