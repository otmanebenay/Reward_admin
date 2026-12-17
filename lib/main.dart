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
const _accent = Color(0xFF4F7CFF);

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
        colorScheme: ColorScheme.fromSeed(seedColor: _accent),
        scaffoldBackgroundColor: const Color(0xFFF4F6FA),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE2E7EF)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE2E7EF)),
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
    if (_verifiedRole != null) return AdminHome(role: _verifiedRole!);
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
      // يجب إنشاء هذه الدالة ومراجعة صلاحياتها في Supabase قبل تفعيل الدخول.
      final dynamic result = await client.rpc('admin_get_my_role');
      final dynamic rawRole = result is Map ? result['role'] : result;
      final role = rawRole?.toString();
      const allowedRoles = {'owner', 'admin', 'finance', 'support', 'viewer'};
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

class AdminHome extends StatelessWidget {
  const AdminHome({super.key, required this.role});
  final String role;

  static const sections = [
    ('نظرة عامة', Icons.dashboard_outlined),
    ('المستخدمون', Icons.people_outline),
    ('المهام والعروض', Icons.task_alt_outlined),
    ('المحفظة والمعاملات', Icons.account_balance_wallet_outlined),
    ('طلبات الصرف', Icons.payments_outlined),
    ('الإحالات والشراكات', Icons.group_add_outlined),
    ('المالية والتقارير', Icons.query_stats_outlined),
    ('الدعم', Icons.support_agent_outlined),
    ('المشرفون والصلاحيات', Icons.admin_panel_settings_outlined),
    ('سجل التدقيق', Icons.history_outlined),
    ('الإعدادات', Icons.settings_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _brand,
        foregroundColor: Colors.white,
        title: const Text('Reward Admin',
            style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            tooltip: 'تسجيل الخروج',
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (_) => const RewardAdminApp(configured: true),
                  ),
                  (_) => false,
                );
              }
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text('مرحباً بك',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold, color: _brand)),
          const SizedBox(height: 6),
          Text('صلاحية الحساب: ' + role,
              style: const TextStyle(color: Color(0xFF68758A))),
          const SizedBox(height: 20),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Row(
                children: [
                  Icon(Icons.shield_outlined, color: _accent, size: 30),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'تم التحقق من صلاحية الدخول. ستظهر بيانات النظام بعد ربط وحدات الإدارة الآمنة.',
                      style: TextStyle(height: 1.5)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          ...sections.map((item) => Card(
                elevation: 0,
                child: ListTile(
                  leading: Icon(item.$2, color: _accent),
                  title: Text(item.$1,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('سيتم تجهيز قسم ' + item.$1 + ' لاحقاً.')),
                  ),
                ),
              )),
        ],
      ),
    );
  }
}
