import 'package:flutter/foundation.dart';
import '../core/presentation/content_scroll_behavior.dart';
import '../features/lan/presentation/lan_warehouse_screen.dart';
import '../features/lan/application/lan_warehouse.dart';
import '../features/lan/application/lan_transport.dart';
import '../features/cashier_lock/presentation/cashier_lock_navigator.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import 'package:kasir_app/l10n/localization.dart';
import '../features/settings/presentation/locale_provider.dart';
import 'dart:async';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/database/database_coordinator.dart';
import '../features/foundation/application/foundation_service.dart';
import '../features/foundation/presentation/foundation_controller.dart';
import '../features/foundation/presentation/cashier_shell.dart';
import '../features/cashier/presentation/cashier_screen.dart';
import 'app_services.dart';
import '../features/management/presentation/management_session_provider.dart';
import '../data/database/database_security_error.dart';
import '../features/alerts/presentation/alerts_screen.dart';
import 'm5_runtime.dart';
import 'native_licenses.dart';
import 'appearance_scope.dart';
import '../features/settings/presentation/appearance_controller.dart';
import '../features/suppliers/presentation/supplier_schedules_screen.dart';
import '../features/backup/presentation/automatic_backup_status.dart';

/// Composition root: shared services are dependencies, never shared feature
/// state. Production owns the M3 cashier flow; injected readiness retains the
/// M1 shell solely for compatibility/regression of startup boundaries.
class KasirApp extends StatelessWidget {
  const KasirApp({
    super.key,
    this.foundationService,
    this.services,
    this.servicesFactory,
  });
  final FoundationReadiness? foundationService;
  final AppServices? services;
  final AppServices Function(DatabaseCoordinator database)? servicesFactory;
  @override
  Widget build(BuildContext context) {
    final content = _KasirAppContent(
      foundationService: foundationService,
      services: services,
      servicesFactory: servicesFactory,
    );
    return context.read<AppearanceController?>() == null
        ? AppearanceScope(child: content)
        : content;
  }
}

class _KasirAppContent extends StatelessWidget {
  const _KasirAppContent({
    this.foundationService,
    this.services,
    this.servicesFactory,
  });
  final FoundationReadiness? foundationService;
  final AppServices? services;
  final AppServices Function(DatabaseCoordinator database)? servicesFactory;
  @override
  Widget build(BuildContext context) {
    registerNativeLicenses();
    return foundationService == null
        ? services == null && servicesFactory == null
              ? const _InstallationMode()
              : _ManagementApp(
                  services: services,
                  servicesFactory: servicesFactory,
                )
        : Provider<FoundationReadiness>(
            create: (_) =>
                foundationService ??
                FoundationService(openDatabase: DatabaseCoordinator.android),
            dispose: (_, service) => unawaited(service.dispose()),
            child: MaterialApp(
              scrollBehavior: const ContentScrollBehavior(),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              localeResolutionCallback: (device, _) =>
                  LocaleProvider.resolve(device ?? const Locale('en'), null),
              onGenerateTitle: (context) => tr(context, 'cashier'),
              debugShowCheckedModeBanner: false,
              theme: appearanceTheme(context, Brightness.light),
              darkTheme: appearanceTheme(context, Brightness.dark),
              themeMode: appearanceMode(context),
              themeAnimationDuration: Duration.zero,
              builder: appearanceBuilder,
              home: Builder(
                builder: (context) => ChangeNotifierProvider(
                  create: (_) =>
                      FoundationController(context.read<FoundationReadiness>())
                        ..check(),
                  child: const CashierShell(),
                ),
              ),
            ),
          );
  }
}

/// A paired Warehouse opens its private workspace before the store database.
class _InstallationMode extends StatefulWidget {
  const _InstallationMode();

  @override
  State<_InstallationMode> createState() => _InstallationModeState();
}

class _InstallationModeState extends State<_InstallationMode> {
  Future<bool> _mode = LanWarehouse.hasConfiguration(lanStorage());

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: _mode,
    builder: (context, snapshot) {
      if (snapshot.data == false) return const _ManagementApp();
      return MaterialApp(
        scrollBehavior: const ContentScrollBehavior(),
        theme: appearanceTheme(context, Brightness.light),
        darkTheme: appearanceTheme(context, Brightness.dark),
        themeMode: appearanceMode(context),
        themeAnimationDuration: Duration.zero,
        builder: appearanceBuilder,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        localeResolutionCallback: (device, _) =>
            LocaleProvider.resolve(device ?? const Locale('en'), null),
        home: snapshot.data == true
            ? LanWarehouseScreen(
                onDisconnected: () => setState(() {
                  _mode = LanWarehouse.hasConfiguration(lanStorage());
                }),
              )
            : Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: snapshot.hasError
                        ? FilledButton(
                            onPressed: () => setState(() {
                              _mode = LanWarehouse.hasConfiguration(
                                lanStorage(),
                              );
                            }),
                            child: Text(tr(context, 'tryAgain')),
                          )
                        : const CircularProgressIndicator(),
                  ),
                ),
              ),
      );
    },
  );
}

/// Startup resolves one database dependency; feature state remains lazy/scoped.
class _ManagementApp extends StatefulWidget {
  const _ManagementApp({this.services, this.servicesFactory});
  final AppServices? services;
  final AppServices Function(DatabaseCoordinator database)? servicesFactory;
  @override
  State<_ManagementApp> createState() => _ManagementAppState();
}

class _ManagementAppState extends State<_ManagementApp> {
  late Future<AppServices> _future;
  DatabaseCoordinator? _owned;
  Map<String, Object?> _preferences = {};
  bool _disposed = false;
  bool _onboardingNeeded = false, _nativeWanted = false;
  M5Runtime? _runtime;
  AppServices? _activeServices;
  StreamSubscription<DatabaseReplacement>? _replacements;
  GlobalKey<NavigatorState> _navigator = GlobalKey<NavigatorState>();
  bool _pendingAlert = false;
  bool _pendingSupplier = false;
  void _openSupplierReminders() {
    _pendingSupplier = true;
    if (mounted) setState(() {});
  }

  String? _replacementNotice;
  void _openAlerts() {
    _pendingAlert = true;
    if (mounted) setState(() {});
  }

  void _bind(AppServices services, {required bool native}) {
    _activeServices = services;
    _nativeWanted = native;
    services.productPhotos?.initialize(
      _preferences['product_photos_enabled'] == 1,
    );
    services.photoLoader?.observe();
    _replacements ??= services.database.replacements.listen((event) {
      if (_disposed) return;
      _activeServices?.management.lock();
      setState(() {
        _navigator = GlobalKey<NavigatorState>();
        _pendingAlert = false;
        _pendingSupplier = false;
        _replacementNotice = event.reason == DatabaseReplacementReason.reset
            ? (event.succeeded ? 'm53ResetComplete' : 'm53ResetOutcomeCheck')
            : event.reason == DatabaseReplacementReason.restore
            ? (event.succeeded ? 'm5RestoreComplete' : 'm5RestoreOutcomeCheck')
            : null;
        _future = _reload(services.database, native: native);
      });
    });
    if (native && !_onboardingNeeded) {
      _runtime = M5Runtime(
        services,
        _openAlerts,
        onSupplierNotification: _openSupplierReminders,
      );
      unawaited(_runtime!.start());
    }
  }

  Future<AppServices> _reload(
    DatabaseCoordinator database, {
    required bool native,
  }) async {
    final previous = _activeServices;
    previous?.photoLoader?.dispose();
    previous?.productPhotos?.dispose();
    await previous?.lanHost.close();
    await _runtime?.dispose();
    _runtime = null;
    final services =
        widget.servicesFactory?.call(database) ??
        AppServices(
          database,
          clock: previous?.management.clock,
          biometrics: previous?.management.biometrics,
          printerGate: previous?.printerGate,
          reportGate: previous?.reportGate,
          barcodeCameraFactory: previous?.barcodeCameraFactory,
          supplierReminderSink: previous?.supplierReminderSink,
          backupPlatform: previous?.backupPlatform ?? const KasirPlatform(),
          onboardingCompletion: previous?.onboardingCompletion,
        );
    _preferences = await services.settings.preferences();
    if (mounted) {
      context.read<AppearanceController?>()?.setStoreZone(
        _preferences['time_zone'] as String,
      );
    }
    await services.cashierLock.load();
    _activeServices = services;
    services.productPhotos?.initialize(
      _preferences['product_photos_enabled'] == 1,
    );
    services.photoLoader?.observe();
    _onboardingNeeded = await services.onboarding.needed;
    _nativeWanted = native;
    if (!_disposed && native && !_onboardingNeeded) {
      try {
        await services.notifications.plugin.cancelAll();
      } catch (_) {
        /* optional Android delivery must not prevent cashier startup */
      }
      _runtime = M5Runtime(
        services,
        _openAlerts,
        onSupplierNotification: _openSupplierReminders,
      );
      unawaited(_runtime!.start());
    }
    return services;
  }

  @override
  void initState() {
    super.initState();
    _future = _open();
  }

  Future<AppServices> _open() async {
    if (widget.services != null) {
      _preferences = await widget.services!.settings.preferences();
      if (mounted) {
        context.read<AppearanceController?>()?.setStoreZone(
          _preferences['time_zone'] as String,
        );
      }
      await widget.services!.cashierLock.load();
      _onboardingNeeded = await widget.services!.onboarding.needed;
      _bind(widget.services!, native: false);
      return widget.services!;
    }
    final database = await DatabaseCoordinator.android();
    try {
      await database.read((db) => db.rawQuery('PRAGMA user_version'));
      if (_disposed) {
        await database.close();
        throw StateError('Startup disposed');
      }
      _owned = database;
      final services =
          widget.servicesFactory?.call(database) ?? AppServices(database);
      _preferences = await services.settings.preferences();
      if (mounted) {
        context.read<AppearanceController?>()?.setStoreZone(
          _preferences['time_zone'] as String,
        );
      }
      await services.cashierLock.load();
      _onboardingNeeded = await services.onboarding.needed;
      _bind(services, native: true);
      return services;
    } catch (_) {
      await database.close();
      rethrow;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_replacements?.cancel() ?? Future.value());
    unawaited(_runtime?.dispose() ?? Future.value());
    _activeServices?.photoLoader?.dispose();
    _activeServices?.productPhotos?.dispose();
    unawaited(_activeServices?.lanHost.close() ?? Future.value());
    unawaited(_owned?.close() ?? Future.value());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<AppServices>(
    future: _future,
    builder: (context, snapshot) {
      final services = snapshot.data;
      if (services == null ||
          snapshot.connectionState != ConnectionState.done) {
        return MaterialApp(
          scrollBehavior: const ContentScrollBehavior(),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          localeResolutionCallback: (device, _) =>
              LocaleProvider.resolve(device ?? const Locale('en'), null),
          theme: appearanceTheme(context, Brightness.light),
          darkTheme: appearanceTheme(context, Brightness.dark),
          themeMode: appearanceMode(context),
          themeAnimationDuration: Duration.zero,
          builder: appearanceBuilder,
          home: Builder(
            builder: (context) => Scaffold(
              body: SafeArea(
                child: Center(
                  child: snapshot.hasError
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(tr(context, 'cannotOpenStorage')),
                            if (snapshot.error is DatabaseSecurityError)
                              Text(
                                tr(
                                  context,
                                  (snapshot.error as DatabaseSecurityError)
                                      .code,
                                ),
                              ),
                            FilledButton(
                              onPressed: () =>
                                  setState(() => _future = _open()),
                              child: Text(tr(context, 'tryAgain')),
                            ),
                          ],
                        )
                      : BackupStartupNotice(
                          native:
                              widget.services == null &&
                              !kIsWeb &&
                              defaultTargetPlatform == TargetPlatform.android,
                        ),
                ),
              ),
            ),
          ),
        );
      }
      if (_pendingAlert || _pendingSupplier || _replacementNotice != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _navigator.currentState == null) return;
          if (_pendingAlert) {
            _pendingAlert = false;
            _navigator.currentState!.push(
              MaterialPageRoute<void>(builder: (_) => const AlertsScreen()),
            );
          }
          if (_pendingSupplier) {
            _pendingSupplier = false;
            _navigator.currentState!.push(
              MaterialPageRoute<void>(
                builder: (_) => const SupplierSchedulesScreen(),
              ),
            );
          }
          final notice = _replacementNotice;
          if (notice != null) {
            _replacementNotice = null;
            final context = _navigator.currentContext;
            if (context != null) {
              ScaffoldMessenger.maybeOf(
                context,
              )?.showSnackBar(SnackBar(content: Text(tr(context, notice))));
            }
          }
        });
      }
      return MultiProvider(
        key: ObjectKey(services),
        providers: [
          Provider<AppServices>.value(value: services),
          if (_nativeWanted && !_onboardingNeeded)
            ChangeNotifierProvider(
              create: (_) =>
                  AutomaticBackupStatus(services.backupScheduler)..start(),
              lazy: false,
            ),
          Provider<RouteObserver<ModalRoute<dynamic>>>(
            create: (_) => RouteObserver<ModalRoute<dynamic>>(),
          ),
          ChangeNotifierProvider(
            create: (_) => LocaleProvider(services.settings, _preferences),
          ),
          ChangeNotifierProvider(
            create: (_) => ManagementSessionProvider(services.management),
            lazy: false,
          ),
          Provider<CashierLockNavigator>(
            create: (_) => CashierLockNavigator(services.cashierLock),
            dispose: (_, value) => value.dispose(),
            lazy: false,
          ),
          Provider<FoundationReadiness>(
            create: (_) =>
                FoundationService(openDatabase: () async => services.database),
          ),
        ],
        child: Consumer<LocaleProvider>(
          builder: (context, preferences, _) => MaterialApp(
            scrollBehavior: const ContentScrollBehavior(),
            navigatorKey: _navigator,
            navigatorObservers: [
              context.read<CashierLockNavigator>(),
              context.read<RouteObserver<ModalRoute<dynamic>>>(),
            ],
            locale: preferences.language == null
                ? null
                : Locale(preferences.language!),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            localeResolutionCallback: (device, _) => LocaleProvider.resolve(
              device ?? const Locale('en'),
              preferences.language,
            ),
            onGenerateTitle: (context) => tr(context, 'cashier'),
            debugShowCheckedModeBanner: false,
            theme: appearanceTheme(context, Brightness.light),
            darkTheme: appearanceTheme(context, Brightness.dark),
            themeMode: appearanceMode(context),
            themeAnimationDuration: Duration.zero,
            builder: (context, child) {
              final content = appearanceBuilder(context, child);
              if (!kIsWeb) return AutomaticBackupBanner(child: content);
              return Column(
                children: [
                  Material(
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    child: SafeArea(
                      bottom: false,
                      child: SizedBox(
                        width: double.infinity,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          child: Text(
                            tr(context, 'm56WebWorkspace'),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(child: content),
                ],
              );
            },
            home: _onboardingNeeded
                ? OnboardingScreen(
                    onCompleted: () {
                      setState(() => _onboardingNeeded = false);
                      if (_nativeWanted && _runtime == null) {
                        _runtime = M5Runtime(
                          services,
                          _openAlerts,
                          onSupplierNotification: _openSupplierReminders,
                        );
                        unawaited(_runtime!.start());
                      }
                    },
                  )
                : const CashierScreen(),
          ),
        ),
      );
    },
  );
}
