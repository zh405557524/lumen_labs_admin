import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/admin_ui.dart';
import 'core/api_client.dart';
import 'core/app_config.dart';
import 'core/storage.dart';
import 'models/admin_models.dart';
import 'pages/auth_pages.dart';
import 'pages/shell_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(AdminApp(storage: BrowserStorage()));
}

class AdminApp extends StatelessWidget {
  const AdminApp({super.key, required this.storage});

  final BrowserStorage storage;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lumen Labs Admin',
      debugShowCheckedModeBanner: false,
      theme: buildAdminTheme(),
      locale: const Locale('zh', 'CN'),
      supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      scrollBehavior: const AdminScrollBehavior(),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.noScaling),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: AdminRoot(storage: storage),
    );
  }
}

enum SessionStage { booting, login, changePassword, dashboard }

class AdminRoot extends StatefulWidget {
  const AdminRoot({super.key, required this.storage});

  final BrowserStorage storage;

  @override
  State<AdminRoot> createState() => _AdminRootState();
}

class _AdminRootState extends State<AdminRoot> {
  late final ApiClient _api;
  SessionStage _stage = SessionStage.booting;
  AdminInfo? _admin;
  String? _error;

  @override
  void initState() {
    super.initState();
    final baseUrl = _initialApiBaseUrl(widget.storage);
    final token = widget.storage.read('adminToken');
    _api = ApiClient(baseUrl: baseUrl, token: token)
      ..onUnauthorized = _handleUnauthorized;
    _restoreSession();
  }

  String _initialApiBaseUrl(BrowserStorage storage) {
    final defaultBaseUrl = AdminBuildConfig.defaultApiBaseUrl.trim();
    final savedBaseUrl = storage.read('apiBaseUrl')?.trim();
    final resolved = resolveInitialAdminApiBaseUrl(
      defaultBaseUrl: defaultBaseUrl,
      savedBaseUrl: savedBaseUrl,
      lockToDefault: AdminBuildConfig.locksApiBaseUrl,
    );
    if (savedBaseUrl != null && savedBaseUrl != resolved) {
      storage.write('apiBaseUrl', resolved);
    }
    return resolved;
  }

  Future<void> _restoreSession() async {
    if (_api.token == null || _api.token!.isEmpty) {
      setState(() => _stage = SessionStage.login);
      return;
    }
    try {
      final admin = await _api.me();
      setState(() {
        _admin = admin;
        _stage = admin.forcePasswordChange
            ? SessionStage.changePassword
            : SessionStage.dashboard;
      });
    } catch (error) {
      widget.storage.remove('adminToken');
      _api.token = null;
      setState(() {
        _error = readableError(error);
        _stage = SessionStage.login;
      });
    }
  }

  Future<void> _login({
    required String baseUrl,
    required String username,
    required String password,
  }) async {
    late final String normalizedBaseUrl;
    try {
      normalizedBaseUrl = normalizeAdminApiBaseUrl(baseUrl);
    } on FormatException catch (error) {
      throw ApiException(error.message.toString());
    }
    _api.baseUrl = normalizedBaseUrl;
    final result = await _api.login(username: username, password: password);
    _api.token = result.accessToken;
    widget.storage.write('apiBaseUrl', normalizedBaseUrl);
    widget.storage.write('adminToken', result.accessToken);
    setState(() {
      _admin = result.admin;
      _error = null;
      _stage = result.admin.forcePasswordChange
          ? SessionStage.changePassword
          : SessionStage.dashboard;
    });
  }

  Future<void> _changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final admin = await _api.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    setState(() {
      _admin = admin;
      _stage = SessionStage.dashboard;
    });
  }

  Future<void> _logout() async {
    try {
      await _api.logout();
    } catch (_) {
      // Local logout should still succeed when the server is unavailable.
    }
    widget.storage.remove('adminToken');
    _api.token = null;
    setState(() {
      _admin = null;
      _stage = SessionStage.login;
    });
  }

  void _handleUnauthorized() {
    widget.storage.remove('adminToken');
    _api.token = null;
    if (!mounted || _stage == SessionStage.login) {
      return;
    }
    setState(() {
      _admin = null;
      _error = '登录已过期，请重新登录';
      _stage = SessionStage.login;
    });
  }

  @override
  Widget build(BuildContext context) {
    return switch (_stage) {
      SessionStage.booting => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      SessionStage.login => LoginScreen(
        initialBaseUrl: _api.baseUrl,
        apiBaseUrlLocked: AdminBuildConfig.locksApiBaseUrl,
        initialError: _error,
        onLogin: _login,
      ),
      SessionStage.changePassword => ChangePasswordScreen(
        admin: _admin,
        onSubmit: _changePassword,
        onLogout: _logout,
      ),
      SessionStage.dashboard => ShellPage(
        api: _api,
        admin: _admin!,
        environmentOverride: AdminBuildConfig.environment,
        onLogout: _logout,
        onChangePassword: () {
          setState(() => _stage = SessionStage.changePassword);
        },
      ),
    };
  }
}
