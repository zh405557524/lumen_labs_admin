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
  bool _demoMode = false;

  @override
  void initState() {
    super.initState();
    final baseUrl = _initialApiBaseUrl(widget.storage);
    final token = widget.storage.read('adminToken');
    _api = ApiClient(baseUrl: baseUrl, token: token);
    _restoreSession();
  }

  String _initialApiBaseUrl(BrowserStorage storage) {
    final defaultBaseUrl = AdminBuildConfig.defaultApiBaseUrl.trim();
    final savedBaseUrl = storage.read('apiBaseUrl')?.trim();
    if (savedBaseUrl == null || savedBaseUrl.isEmpty) {
      return defaultBaseUrl;
    }

    final savedUri = Uri.tryParse(savedBaseUrl);
    final defaultUri = Uri.tryParse(defaultBaseUrl);
    if (savedUri == null || defaultUri == null) {
      return savedBaseUrl;
    }

    final sameHostAsDefault =
        savedUri.host.isNotEmpty && savedUri.host == defaultUri.host;
    final savedUsesDirectBackendPort =
        savedUri.hasPort && savedUri.port == 8080;
    final defaultUsesProxyPort = defaultUri.hasPort
        ? defaultUri.port != 8080
        : true;
    if (sameHostAsDefault &&
        savedUsesDirectBackendPort &&
        defaultUsesProxyPort) {
      storage.write('apiBaseUrl', defaultBaseUrl);
      return defaultBaseUrl;
    }

    return savedBaseUrl;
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
    _api.baseUrl = baseUrl;
    final result = await _api.login(username: username, password: password);
    _api.token = result.accessToken;
    widget.storage.write('apiBaseUrl', baseUrl);
    widget.storage.write('adminToken', result.accessToken);
    setState(() {
      _admin = result.admin;
      _demoMode = false;
      _error = null;
      _stage = result.admin.forcePasswordChange
          ? SessionStage.changePassword
          : SessionStage.dashboard;
    });
  }

  void _enterDemo({required String baseUrl, required String username}) {
    _api.baseUrl = baseUrl;
    widget.storage.write('apiBaseUrl', baseUrl);
    setState(() {
      _admin = AdminInfo(
        id: 'demo',
        username: username.isEmpty ? '管理员' : username,
        status: 'ACTIVE',
        forcePasswordChange: false,
      );
      _demoMode = true;
      _error = null;
      _stage = SessionStage.dashboard;
    });
  }

  Future<void> _changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (_demoMode) {
      setState(() => _stage = SessionStage.dashboard);
      return;
    }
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
    if (!_demoMode) {
      try {
        await _api.logout();
      } catch (_) {
        // Local logout should still succeed when the server is unavailable.
      }
    }
    widget.storage.remove('adminToken');
    _api.token = null;
    setState(() {
      _admin = null;
      _demoMode = false;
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
        initialError: _error,
        onLogin: _login,
        onDemo: _enterDemo,
      ),
      SessionStage.changePassword => ChangePasswordScreen(
        admin: _admin,
        onSubmit: _changePassword,
        onLogout: _logout,
      ),
      SessionStage.dashboard => ShellPage(
        api: _api,
        admin: _admin ?? AdminInfo.demo,
        demoMode: _demoMode,
        environmentOverride: AdminBuildConfig.environment,
        onLogout: _logout,
        onChangePassword: () {
          setState(() => _stage = SessionStage.changePassword);
        },
      ),
    };
  }
}
