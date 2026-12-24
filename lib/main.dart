import 'admin_home.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _supabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://bfehvjgegfomcosspueo.supabase.co',
);
const _supabaseKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
  defaultValue: 'sb_publishable_hjhicr61SMBvqKfVaB4oFg_i70pmsKS',
);
const _brand = Color(0xFF17243A);
const _accent = Color(0xFFC6A45A);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final configured = _supabaseUrl.isNotEmpty && _supabaseKey.isNotEmpty;
  if (configured) {
    await Supabase.initialize(url: _supabaseUrl, publishableKey: _supabaseKey);
  }
  runApp(RewardAdminApp(configured: configured));
}

class RewardAdminApp extends StatelessWidget {
  const RewardAdminApp({super.key, required this.configured});
  final bool configured;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Reward Admin',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: const ColorScheme(
          brightness: Brightness.dark,
          primary: Color(0xFF60A5FA),
          onPrimary: Color(0xFF081321),
          secondary: Color(0xFF34D399),
          onSecondary: Color(0xFF071A13),
          error: Color(0xFFF87171),
          onError: Color(0xFF240707),
          surface: Color(0xFF263449),
          onSurface: Color(0xFFF8FAFC),
        ),
        scaffoldBackgroundColor: const Color(0xFF111827),
        cardTheme: CardThemeData(
          color: const Color(0xFF263449),
          elevation: 0,
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(7),
            side: const BorderSide(color: Color(0xFF3B506B)),
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF17243A),
          foregroundColor: Color(0xFFF8FAFC),
          centerTitle: false,
          elevation: 0,
        ),
        drawerTheme: const DrawerThemeData(
          backgroundColor: Color(0xFF17243A),
          surfaceTintColor: Colors.transparent,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: Color(0xFF1D2A3D),
          contentPadding: EdgeInsets.symmetric(horizontal: 13, vertical: 14),
          labelStyle: TextStyle(color: Color(0xFFCBD5E1), fontSize: 13),
          hintStyle: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(5)),
            borderSide: BorderSide(color: Color(0xFF52627A)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(5)),
            borderSide: BorderSide(color: Color(0xFF52627A)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(5)),
            borderSide: BorderSide(color: Color(0xFF60A5FA), width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(5)),
            borderSide: BorderSide(color: Color(0xFFF87171)),
          ),
        ),
        dropdownMenuTheme: const DropdownMenuThemeData(
          textStyle: TextStyle(color: Color(0xFFF8FAFC), fontSize: 13),
          menuStyle: MenuStyle(
            backgroundColor: WidgetStatePropertyAll(Color(0xFF263449)),
            surfaceTintColor: WidgetStatePropertyAll(Colors.transparent),
          ),
        ),
        dialogTheme: const DialogThemeData(
          backgroundColor: Color(0xFF263449),
          surfaceTintColor: Colors.transparent,
          titleTextStyle: TextStyle(color: Color(0xFFF8FAFC), fontSize: 18, fontWeight: FontWeight.w800),
          contentTextStyle: TextStyle(color: Color(0xFFCBD5E1), fontSize: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(7))),
        ),
        snackBarTheme: const SnackBarThemeData(
          backgroundColor: Color(0xFF263449),
          contentTextStyle: TextStyle(color: Color(0xFFF8FAFC)),
          behavior: SnackBarBehavior.floating,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF3B82F6),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFFCBD5E1),
            side: const BorderSide(color: Color(0xFF52627A)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
          ),
        ),
      ),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: AdminGate(configured: configured),
      ),
    );
  }
}

class AdminGate extends StatefulWidget {
  const AdminGate({super.key, required this.configured});
  final bool configured;

  @override
  State<AdminGate> createState() => _AdminGateState();
}

class _AdminGateState extends State<AdminGate> {
  String? _verifiedRole;

  @override
  Widget build(BuildContext context) {
    if (_verifiedRole != null) {
      return AdminHome(
        role: _verifiedRole!,
        onLogout: () => setState(() => _verifiedRole = null),
      );
    }
    return LoginScreen(
      configured: widget.configured,
      onAuthorized: (role) => setState(() => _verifiedRole = role),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.configured,
    required this.onAuthorized,
  });
  final bool configured;
  final ValueChanged<String> onAuthorized;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController(text: 'Admin@rewardapp.online');
  final _password = TextEditingController();
  bool _busy = false;
  bool _hidePassword = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!widget.configured) {
      setState(() => _error = 'لم يتم إعداد اتصال Supabase بعد.');
      return;
    }
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'أدخل البريد الإلكتروني وكلمة المرور.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final client = Supabase.instance.client;
      final response = await client.auth.signInWithPassword(
        email: _email.text.trim(),
        password: _password.text,
      );
      if (response.user == null) {
        throw AuthException('تعذر التحقق من بيانات الدخول.');
      }

      // لا تفتح اللوحة إلا بعد أن يعيد الخادم دوراً إدارياً موثوقاً.
      // تتحقق الدالة على الخادم من الدور المرتبط بالمستخدم المصادق عليه.
      final dynamic result = await client.rpc('admin_get_my_role');
      final dynamic rawRole = result is Map ? result['role'] : result;
      final role = rawRole?.toString();
      const allowedRoles = {'owner', 'admin', 'finance', 'support'};
      if (role == null || !allowedRoles.contains(role)) {
        throw AuthException('هذا الحساب لا يملك صلاحية دخول لوحة الإدارة.');
      }
      if (!mounted) return;
      widget.onAuthorized(role);
    } on AuthException catch (e) {
      await Supabase.instance.client.auth.signOut();
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (widget.configured) await Supabase.instance.client.auth.signOut();
      if (mounted) {
        setState(() => _error =
            'تعذر التحقق من صلاحية المشرف. قد لا تكون خدمة التحقق الإدارية جاهزة بعد.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    height: 76,
                    width: 76,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _brand,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Icon(Icons.admin_panel_settings_rounded,
                        color: Colors.white, size: 38),
                  ),
                  const SizedBox(height: 26),
                  const Text('Reward Admin',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 29,
                          fontWeight: FontWeight.w800, color: _brand)),
                  const SizedBox(height: 8),
                  const Text('بوابة المشرفين المستقلة',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF68758A), fontSize: 15)),
                  const SizedBox(height: 34),
                  const Text('البريد الإلكتروني',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      hintText: 'admin@example.com',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text('كلمة المرور',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _password,
                    obscureText: _hidePassword,
                    onSubmitted: (_) => _signIn(),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        onPressed: () =>
                            setState(() => _hidePassword = !_hidePassword),
                        icon: Icon(_hidePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined),
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    Text(_error!,
                        style: const TextStyle(
                            color: Color(0xFFB42318), fontSize: 13)),
                  ],
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 54,
                    child: FilledButton(
                      onPressed: _busy ? null : _signIn,
                      style: FilledButton.styleFrom(
                        backgroundColor: _brand,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      child: _busy
                          ? const SizedBox(
                              height: 22, width: 22,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Text('تسجيل الدخول',
                              style: TextStyle(fontSize: 16,
                                  fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text('هذا التطبيق مخصص للمشرفين المصرّح لهم فقط.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF8490A2), fontSize: 12)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

