import 'dart:async';
import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const adminSections = <AdminSection>[
  AdminSection('نظرة عامة', Icons.dashboard_outlined, null),
  AdminSection('المستخدمون', Icons.people_outline, 'profiles'),
  AdminSection('مركز المخاطر', Icons.shield_outlined, null),
  AdminSection('المهام والعروض', Icons.task_alt_outlined, 'tasks'),
  AdminSection('إنجازات المهام', Icons.fact_check_outlined, 'task_completions'),
  AdminSection('المحافظ', Icons.account_balance_wallet_outlined, 'wallets'),
  AdminSection('المعاملات', Icons.receipt_long_outlined, 'wallet_transactions'),
  AdminSection('طلبات الشحن', Icons.payments_outlined, 'topup_requests'),
  AdminSection('الإحالات', Icons.group_add_outlined, 'referrals'),
  AdminSection('الدعم', Icons.support_agent_outlined, null),
  AdminSection('متجر النقاط', Icons.storefront_outlined, null),
  AdminSection('إشعارات التطبيق', Icons.notifications_outlined, null),
  AdminSection('Offerwall', Icons.campaign_outlined, null),
  AdminSection('TPlayAd', Icons.ads_click_outlined, null),
  AdminSection('التحكم ببطاقات العروض', Icons.visibility_outlined, null),
  AdminSection('المشرفون والصلاحيات', Icons.admin_panel_settings_outlined, null),
  AdminSection('مركز الإحصائيات', Icons.insights_outlined, null),
  AdminSection('المالية والتقارير', Icons.query_stats_outlined, 'wallet_transactions'),
  AdminSection('سجل التدقيق', Icons.history_outlined, null),
  AdminSection('الإعدادات', Icons.settings_outlined, null),
];

class AdminSection {
  final String title;
  final IconData icon;
  final String? table;
  const AdminSection(this.title, this.icon, this.table);
}

class AdminHome extends StatefulWidget {
  const AdminHome({super.key, required this.role, required this.onLogout});
  final String role;
  final VoidCallback onLogout;
  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  int index = 0;
  bool showPlatformManagement = false;
  int refreshVersion = 0;
  Timer? _heartbeatTimer;
  Timer? _autoRefreshTimer;

  @override
  void initState() {
    super.initState();
    _sendPresenceHeartbeat();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 30), (_) => _sendPresenceHeartbeat());
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (mounted) setState(() => refreshVersion++);
    });
  }

  @override
  void dispose() {
    _heartbeatTimer?.cancel();
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _sendPresenceHeartbeat() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    try {
      await Supabase.instance.client.from('admin_presence').upsert({
        'user_id': user.id,
        'last_seen_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'user_id');
    } catch (_) {
      // Presence is informational; do not interrupt admin workflows if unavailable.
    }
  }
  List<AdminSection> get sections {
    if (widget.role == 'support') return [adminSections[0], adminSections[9]];
    if (widget.role == 'finance') {
      return adminSections.where((s) => !{
        'الدعم','متجر النقاط','إشعارات التطبيق','التحكم ببطاقات العروض','المشرفون والصلاحيات','الإعدادات','مركز المخاطر'
      }.contains(s.title)).toList();
    }
    return adminSections;
  }

  Widget page(AdminSection s) {
    final key = ValueKey('${s.title}-${refreshVersion}');
    switch (s.title) {
      case 'نظرة عامة': return const SizedBox.shrink();
      case 'الدعم': return SupportTicketsPage(key: key);
      case 'مركز المخاطر': return RiskCenterPage(key: key);
      case 'متجر النقاط': return RewardCatalogAdminPage(key: key);
      case 'إشعارات التطبيق': return NotificationsPage(key: key);
      case 'Offerwall': return ProviderEventsPage(key: key, provider: 'offerwall');
      case 'TPlayAd': return ProviderEventsPage(key: key, provider: 'tplayad');
      case 'التحكم ببطاقات العروض': return OfferProviderSettingsPage(key: key, role: widget.role);
      case 'المشرفون والصلاحيات': return StaffRolesPage(key: key);
      case 'سجل التدقيق': return AuditLogsPage(key: key);
      case 'مركز الإحصائيات': return AnalyticsCenterPage(key: key);
      case 'المالية والتقارير': return FinanceReportPage(key: key);
      case 'الإعدادات': return StaticAdminPage(section: s, role: widget.role);
      default: return DataAdminPage(key: key, section: s, role: widget.role);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = sections;
    if (index >= items.length) index = 0;
    final s = items[index];
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF17243A),
        foregroundColor: Colors.white,
        title: showPlatformManagement ? const Text('إدارة المنصة') : index == 0 ? const Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [Text('Reward Admin', style: TextStyle(fontWeight: FontWeight.w800)), Text('لوحة إدارة التطبيق', style: TextStyle(fontSize: 11, color: Colors.white70))]) : Text(s.title),
        actions: [
          IconButton(onPressed: () async {
            await Supabase.instance.client.auth.signOut();
            if (context.mounted) widget.onLogout();
          }, icon: const Icon(Icons.logout), tooltip: 'تسجيل الخروج'),
        ],
      ),
      drawer: Drawer(child: SafeArea(child: Column(children: [
        Container(width: double.infinity, padding: const EdgeInsets.all(20),
          color: const Color(0xFF17243A), child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.admin_panel_settings, color: Colors.white, size: 38),
              SizedBox(height: 10),
              Text('Reward Admin', style: TextStyle(color: Colors.white,
                fontSize: 20, fontWeight: FontWeight.bold)),
              Text('بوابة الإدارة', style: TextStyle(color: Colors.white70)),
            ])),
        ListTile(leading: const Icon(Icons.verified_user_outlined),
          title: Text('الصلاحية: ${widget.role}')),
        const Divider(height: 1),
        Expanded(child: ListView.builder(itemCount: items.length,
          itemBuilder: (context, i) => ListTile(
            selected: i == index, leading: Icon(items[i].icon),
            title: Text(items[i].title),
            onTap: () { setState(() { index = i; showPlatformManagement = false; }); Navigator.pop(context); }))),
      ]))),
      body: showPlatformManagement
          ? PlatformManagementPage(sections: items, onSelect: (section) => setState(() { index = items.indexOf(section); showPlatformManagement = false; }))
          : index == 0
              ? OverviewPage(role: widget.role, sections: items, onSelect: (section) => setState(() => index = items.indexOf(section)), onOpenPlatform: () => setState(() => showPlatformManagement = true))
              : page(s),
      bottomNavigationBar: widget.role == 'support' ? null : NavigationBar(
        selectedIndex: index < 3 ? index : 0,
        onDestinationSelected: (i) => setState(() { index = i; showPlatformManagement = false; }),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.people_outline), label: 'المستخدمون'),
          NavigationDestination(icon: Icon(Icons.task_alt_outlined), label: 'المهام'),
        ]),
    );
  }
}

class OverviewPage extends StatelessWidget {
  const OverviewPage({
    super.key,
    required this.role,
    required this.sections,
    required this.onSelect,
    required this.onOpenPlatform,
  });
  final String role;
  final List<AdminSection> sections;
  final ValueChanged<AdminSection> onSelect;
  final VoidCallback onOpenPlatform;

  static const _bg = Color(0xFF111827);
  static const _panel = Color(0xFF263449);
  static const _muted = Color(0xFFCBD5E1);
  static const _blue = Color(0xFF60A5FA);

  Widget _metric(String title, String table, IconData icon, Color accent) {
    return Container(
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFF34445B)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: accent, size: 21),
            const SizedBox(height: 8),
            FutureBuilder<int>(
              future: table == 'support_tickets'
                  ? Supabase.instance.client.rpc('admin_list_support_tickets', params: {}).then((v) => (v as List).length)
                  : table == 'user_risk_signals'
                      ? Supabase.instance.client.rpc('admin_risk_signals').then((v) => (v as Map)['total'] as int? ?? 0)
                      : Supabase.instance.client.from(table).count(CountOption.exact),
              builder: (context, snapshot) => Text(
                snapshot.hasError ? '—' : snapshot.hasData ? snapshot.data.toString() : '…',
                style: const TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 3),
            Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _muted, fontSize: 11, height: 1.25)),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard(BuildContext context, AdminSection section, int index) {
    const accents = [Color(0xFF60A5FA), Color(0xFF34D399), Color(0xFFFBBF24), Color(0xFFC084FC)];
    final color = accents[index % accents.length];
    return Material(
      color: _panel,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () => onSelect(section),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xFF34445B)),
          ),
          child: Row(children: [
            Container(
              width: 39, height: 39,
              decoration: BoxDecoration(color: color.withOpacity(.13), borderRadius: BorderRadius.circular(12)),
              child: Icon(section.icon, color: color, size: 21),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(section.title, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12))),
            const Icon(Icons.chevron_left, color: _muted, size: 19),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final destinations = sections.where((s) => s.title != 'نظرة عامة').toList();
    return Container(
      color: _bg,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 26),
        children: [
          const Text('لوحة إدارة التطبيق',
            style: TextStyle(color: _muted, fontSize: 12)),
          const SizedBox(height: 16),
          const Text('المتابعة اليومية',
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: _metric('طلبات الشحن', 'topup_requests', Icons.account_balance_wallet_outlined, _blue)),
            const SizedBox(width: 8),
            Expanded(child: _metric('تذاكر الدعم', 'support_tickets', Icons.forum_outlined, const Color(0xFF34D399))),
            const SizedBox(width: 8),
            Expanded(child: _metric('تنبيهات المخاطر', 'user_risk_signals', Icons.shield_outlined, const Color(0xFFFBBF24))),
          ]),
          const SizedBox(height: 14),
          Material(
            color: _panel,
            borderRadius: BorderRadius.circular(15),
            child: InkWell(
              borderRadius: BorderRadius.circular(15),
              onTap: onOpenPlatform,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: const Color(0xFF34445B)),
                ),
                child: const Row(children: [
                  Icon(Icons.settings_outlined, color: _blue, size: 23),
                  SizedBox(width: 11),
                  Expanded(child: Text('إعدادات وإدارة التطبيق',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
                  Icon(Icons.chevron_left, color: _muted),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text('نظرة عامة',
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 9,
            mainAxisSpacing: 9,
            childAspectRatio: 1.42,
            children: [
              _metric('إجمالي المستخدمين', 'profiles', Icons.people_outline, _blue),
              _metric('المهام', 'tasks', Icons.task_alt_outlined, const Color(0xFF34D399)),
              _metric('المعاملات', 'wallet_transactions', Icons.receipt_long_outlined, const Color(0xFFC084FC)),
              _metric('الإحالات', 'referrals', Icons.group_add_outlined, const Color(0xFFFBBF24)),
              _metric('طلبات المتجر', 'reward_redemptions', Icons.redeem_outlined, _blue),
              _metric('إنجازات المهام', 'task_completions', Icons.fact_check_outlined, const Color(0xFF34D399)),
            ],
          ),
          const SizedBox(height: 12),
          const Text('الأرقام تُحمّل مباشرة من قاعدة البيانات. افتح المالية والتقارير لمراجعة تفاصيل الإيرادات.',
            style: TextStyle(color: _muted, fontSize: 11, height: 1.5)),
        ],
      ),
    );
  }
}

class PlatformManagementPage extends StatelessWidget {
  const PlatformManagementPage({super.key, required this.sections, required this.onSelect});
  final List<AdminSection> sections;
  final ValueChanged<AdminSection> onSelect;
  static const _bg = Color(0xFF111827);
  static const _panel = Color(0xFF263449);
  static const _muted = Color(0xFFCBD5E1);

  @override
  Widget build(BuildContext context) {
    final destinations = sections.where((s) => s.title != 'نظرة عامة').toList();
    const accents = [Color(0xFF60A5FA), Color(0xFF34D399), Color(0xFFFBBF24), Color(0xFFC084FC)];
    return Container(
      color: _bg,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 28),
        children: [
          const Text('جميع أدوات التحكم والإعدادات في مكان واحد', style: TextStyle(color: _muted, fontSize: 12)),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: destinations.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 2.15,
            ),
            itemBuilder: (context, index) {
              final section = destinations[index];
              final color = accents[index % accents.length];
              return Material(
                color: _panel,
                borderRadius: BorderRadius.circular(15),
                child: InkWell(
                  borderRadius: BorderRadius.circular(15),
                  onTap: () => onSelect(section),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(15), border: Border.all(color: const Color(0xFF34445B))),
                    child: Row(children: [
                      Container(width: 38, height: 38, decoration: BoxDecoration(color: color.withOpacity(.13), borderRadius: BorderRadius.circular(11)), child: Icon(section.icon, color: color, size: 21)),
                      const SizedBox(width: 9),
                      Expanded(child: Text(section.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12))),
                      const Icon(Icons.chevron_left, color: _muted, size: 18),
                    ]),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class CountCard extends StatelessWidget {
  const CountCard({super.key, required this.title, required this.table, required this.icon});
  final String title, table;
  final IconData icon;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: (MediaQuery.sizeOf(context).width - 72) / 2,
    child: Card(elevation: 0, child: Padding(padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: const Color(0xFFC6A45A)), const SizedBox(height: 8),
        Text(title, style: const TextStyle(color: Colors.black54)),
        FutureBuilder<int>(future: Supabase.instance.client.from(table).count(CountOption.exact),
          builder: (context, s) => Text(s.hasError ? 'غير متاح' : s.hasData ? s.data.toString() : '…',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
      ]))),
  );
}

class DataAdminPage extends StatefulWidget {
  const DataAdminPage({super.key, required this.section, required this.role});
  final AdminSection section;
  final String role;
  @override
  State<DataAdminPage> createState() => _DataAdminPageState();
}

class _DataAdminPageState extends State<DataAdminPage> {
  final search = TextEditingController();
  late Future<List<Map<String,dynamic>>> future;
  @override
  void initState() { super.initState(); load(); }
  @override
  void dispose() { search.dispose(); super.dispose(); }

  void load() {
    final table = widget.section.table!;
    if (table == 'topup_requests') {
      future = Supabase.instance.client.rpc('admin_list_topup_requests')
        .then((v) => List<Map<String,dynamic>>.from(v as List));
    } else {
      final order = table == 'wallets' ? 'updated_at'
          : table == 'task_completions' ? 'completed_at' : 'created_at';
      final cols = table == 'profiles'
          ? 'id,username,public_id,display_name,first_name,last_name,phone,city,postal_code,preferred_language,referral_code,created_at' : '*';
      future = Supabase.instance.client.from(table).select(cols)
        .order(order, ascending: false).limit(100)
        .then((v) => List<Map<String,dynamic>>.from(v));
    }
  }

  void toast(String s) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  }

  Future<void> saveTask([Map<String,dynamic>? row]) async {
    final ar = TextEditingController(text: row?['title_ar']?.toString());
    final fr = TextEditingController(text: row?['title_fr']?.toString());
    final dar = TextEditingController(text: row?['description_ar']?.toString());
    final dfr = TextEditingController(text: row?['description_fr']?.toString());
    final points = TextEditingController(text: row?['reward_points']?.toString() ?? '10');
    final limit = TextEditingController(text: row?['daily_limit']?.toString() ?? '');
    final maxParticipants = TextEditingController(text: row?['max_participants']?.toString() ?? '');
    final config = Map<String, dynamic>.from(row?['task_config'] is Map ? row!['task_config'] as Map : const {});
    final threshold = TextEditingController(text: config['threshold']?.toString() ?? '20');
    final friendCount = TextEditingController(text: config['friend_count']?.toString() ?? '1');
    final proofInstructions = TextEditingController(text: config['proof_instructions']?.toString() ?? '');
    final tiers = TextEditingController(
      text: ((row?['reward_tiers'] as List?) ?? const []).map((e) => '${e['threshold']}:${e['points']}').join('\n'),
    );
    String condition = config['condition_type']?.toString() ?? (row == null ? 'tasks' : 'manual');
    String taskType = row?['task_type']?.toString() ?? 'challenge';
    String proof = config['proof_method']?.toString() ?? 'admin_review';
    String recurrence = config['recurrence']?.toString() ?? 'once';
    String conditionLogic = config['condition_logic']?.toString() ?? 'all';
    final extraConditions = <Map<String, dynamic>>[
      for (final item in (config['conditions'] is List ? config['conditions'] as List : const []).skip(1))
        if (item is Map) {
          'type': item['type']?.toString() ?? 'tasks',
          'value': TextEditingController(text: item['value']?.toString() ?? '1'),
          'friends': TextEditingController(text: item['friend_count']?.toString() ?? '1'),
        },
    ];
    bool active = row?['is_active'] == true;
    DateTime? startsAt = DateTime.tryParse(row?['starts_at']?.toString() ?? '')?.toLocal();
    DateTime? endsAt = DateTime.tryParse(row?['ends_at']?.toString() ?? '')?.toLocal();

    Future<DateTime?> chooseDate(DateTime? current) async {
      final picked = await showDatePicker(
        context: context,
        initialDate: current ?? DateTime.now(),
        firstDate: DateTime(2024),
        lastDate: DateTime(2035),
      );
      return picked;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) {
          final isManual = condition == 'manual';
          return AlertDialog(
            title: Text(row == null ? 'إنشاء مهمة جديدة' : 'تعديل المهمة'),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(controller: ar, onChanged: (_) => setDialog(() {}), decoration: const InputDecoration(labelText: 'اسم المهمة بالعربية')),
                    const SizedBox(height: 8),
                    TextField(controller: fr, decoration: const InputDecoration(labelText: 'اسم المهمة بالفرنسية')),
                    const SizedBox(height: 8),
                    TextField(controller: dar, maxLines: 2, onChanged: (_) => setDialog(() {}), decoration: const InputDecoration(labelText: 'وصف المهمة بالعربية')),
                    const SizedBox(height: 8),
                    TextField(controller: dfr, maxLines: 2, decoration: const InputDecoration(labelText: 'وصف المهمة بالفرنسية')),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: taskType,
                      decoration: const InputDecoration(labelText: 'تصنيف المهمة في التطبيق'),
                      items: const [
                        DropdownMenuItem(value: 'daily', child: Text('يومية')),
                        DropdownMenuItem(value: 'video', child: Text('فيديو')),
                        DropdownMenuItem(value: 'survey', child: Text('استبيان')),
                        DropdownMenuItem(value: 'offer', child: Text('عرض')),
                        DropdownMenuItem(value: 'challenge', child: Text('تحدٍ')),
                      ],
                      onChanged: (v) => setDialog(() => taskType = v ?? 'challenge'),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: condition,
                      decoration: const InputDecoration(labelText: 'شرط إتمام المهمة'),
                      items: const [
                        DropdownMenuItem(value: 'tasks', child: Text('إكمال عدد من المهام')),
                        DropdownMenuItem(value: 'referrals', child: Text('إحالة عدد من الأصدقاء')),
                        DropdownMenuItem(value: 'friend_tasks', child: Text('إكمال الصديق عدداً من المهام')),
                        DropdownMenuItem(value: 'daily', child: Text('مهمة يومية أو أسبوعية')),
                        DropdownMenuItem(value: 'manual', child: Text('مهمة يدوية مع إثبات')),
                      ],
                      onChanged: (v) => setDialog(() => condition = v ?? 'tasks'),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: conditionLogic,
                      decoration: const InputDecoration(labelText: 'طريقة تجميع الشروط'),
                      items: const [
                        DropdownMenuItem(value: 'all', child: Text('جميع الشروط (AND)')),
                        DropdownMenuItem(value: 'any', child: Text('أحد الشروط (OR)')),
                      ],
                      onChanged: (v) => setDialog(() => conditionLogic = v ?? 'all'),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: OutlinedButton.icon(
                        onPressed: () => setDialog(() => extraConditions.add({
                          'type': 'tasks',
                          'value': TextEditingController(text: '1'),
                          'friends': TextEditingController(text: '1'),
                        })),
                        icon: const Icon(Icons.add_circle_outline),
                        label: const Text('إضافة شرط إضافي'),
                      ),
                    ),
                    if (extraConditions.isNotEmpty) ...[
                      const Text('الشروط الإضافية', style: TextStyle(fontWeight: FontWeight.w800)),
                      ...List.generate(extraConditions.length, (i) {
                        final item = extraConditions[i];
                        return Card(
                          margin: const EdgeInsets.only(top: 8),
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(children: [
                              Row(children: [
                                Expanded(child: DropdownButtonFormField<String>(
                                  value: item['type'] as String,
                                  decoration: const InputDecoration(labelText: 'نوع الشرط'),
                                  items: const [
                                    DropdownMenuItem(value: 'tasks', child: Text('إكمال عدد من المهام')),
                                    DropdownMenuItem(value: 'referrals', child: Text('إحالة أصدقاء مؤهلين')),
                                    DropdownMenuItem(value: 'friend_tasks', child: Text('إنجازات الأصدقاء')),
                                    DropdownMenuItem(value: 'daily', child: Text('إنجاز يومي أو أسبوعي')),
                                    DropdownMenuItem(value: 'points', child: Text('جمع عدد من النقاط')),
                                    DropdownMenuItem(value: 'login_streak', child: Text('دخول متتالٍ')),
                                    DropdownMenuItem(value: 'manual', child: Text('إثبات يدوي')),
                                  ],
                                  onChanged: (v) => setDialog(() => item['type'] = v ?? 'tasks'),
                                )),
                                IconButton(
                                  tooltip: 'حذف الشرط',
                                  onPressed: () => setDialog(() {
                                    (item['value'] as TextEditingController).dispose();
                                    (item['friends'] as TextEditingController).dispose();
                                    extraConditions.removeAt(i);
                                  }),
                                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                ),
                              ]),
                              TextField(
                                controller: item['value'] as TextEditingController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(labelText: 'العدد أو القيمة المطلوبة'),
                              ),
                              if (item['type'] == 'friend_tasks')
                                TextField(
                                  controller: item['friends'] as TextEditingController,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(labelText: 'عدد الأصدقاء المطلوب'),
                                ),
                            ]),
                          ),
                        );
                      }),
                    ],
                    const SizedBox(height: 8),
                    if (condition == 'tasks' || condition == 'friend_tasks' || condition == 'daily')
                      TextField(
                        controller: threshold,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: condition == 'daily' ? 'عدد مرات الإنجاز أو الأيام' : 'عدد المهام المطلوب إكمالها',
                        ),
                      ),
                    if (condition == 'referrals' || condition == 'friend_tasks') ...[
                      const SizedBox(height: 8),
                      TextField(controller: friendCount, keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: condition == 'referrals' ? 'عدد الأصدقاء المطلوب إحالتهم' : 'عدد الأصدقاء المشاركين')),
                    ],
                    if (condition == 'daily') ...[
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: recurrence,
                        decoration: const InputDecoration(labelText: 'تكرار المهمة'),
                        items: const [
                          DropdownMenuItem(value: 'once', child: Text('مرة واحدة')),
                          DropdownMenuItem(value: 'daily', child: Text('يومياً')),
                          DropdownMenuItem(value: 'weekly', child: Text('أسبوعياً')),
                        ],
                        onChanged: (v) => setDialog(() => recurrence = v ?? 'once'),
                      ),
                    ],
                    if (isManual) ...[
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: proof,
                        decoration: const InputDecoration(labelText: 'طريقة إثبات الإنجاز'),
                        items: const [
                          DropdownMenuItem(value: 'admin_review', child: Text('مراجعة المشرف')),
                          DropdownMenuItem(value: 'image', child: Text('صورة')),
                          DropdownMenuItem(value: 'url', child: Text('رابط')),
                        ],
                        onChanged: (v) => setDialog(() => proof = v ?? 'admin_review'),
                      ),
                      const SizedBox(height: 8),
                      TextField(controller: proofInstructions, maxLines: 2,
                        decoration: const InputDecoration(labelText: 'تعليمات الإثبات')),
                    ],
                    const SizedBox(height: 14),
                    const Text('المكافأة', style: TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    TextField(controller: points, keyboardType: TextInputType.number, onChanged: (_) => setDialog(() {}),
                      decoration: const InputDecoration(labelText: 'النقاط الأساسية')),
                    const SizedBox(height: 8),
                    TextField(controller: tiers, maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'مكافآت متدرجة (كل سطر: الشرط:النقاط)',
                        hintText: '10:100\n50:700',
                        helperText: 'مثال: إكمال 10 مهام = 100 نقطة',
                      )),
                    const SizedBox(height: 14),
                    const Text('حدود ومدة المهمة', style: TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    TextField(controller: maxParticipants, keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'الحد الأقصى للمشاركين (اختياري)')),
                    const SizedBox(height: 8),
                    TextField(controller: limit, keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'الحد اليومي لكل مستخدم (اختياري)')),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await chooseDate(startsAt);
                        if (picked != null) setDialog(() => startsAt = picked);
                      },
                      icon: const Icon(Icons.calendar_today_outlined),
                      label: Text(startsAt == null ? 'تحديد تاريخ البداية' : 'البداية: ${startsAt!.day}/${startsAt!.month}/${startsAt!.year}'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await chooseDate(endsAt);
                        if (picked != null) setDialog(() => endsAt = picked);
                      },
                      icon: const Icon(Icons.event_available_outlined),
                      label: Text(endsAt == null ? 'تحديد تاريخ الانتهاء' : 'الانتهاء: ${endsAt!.day}/${endsAt!.month}/${endsAt!.year}'),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: active,
                      title: const Text('نشر المهمة وتفعيلها'),
                      onChanged: (v) => setDialog(() => active = v),
                    ),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF2F6FF),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFDCE6FA)),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('معاينة بطاقة المهمة', style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF244B91))),
                        const SizedBox(height: 5),
                        Text(ar.text.isEmpty ? 'اسم المهمة سيظهر هنا' : ar.text,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(dar.text.isEmpty ? 'وصف المهمة سيظهر هنا' : dar.text),
                        const SizedBox(height: 5),
                        Text('${points.text} نقطة • ${active ? 'مفعّلة' : 'مسودة'}',
                          style: const TextStyle(color: Color(0xFF356AE6), fontWeight: FontWeight.w700)),
                      ]),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
              FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ المهمة')),
            ],
          );
        },
      ),
    );

    if (ok == true) {
      try {
        final parsedTiers = <Map<String, int>>[];
        for (final line in tiers.text.split('\n')) {
          if (line.trim().isEmpty) continue;
          final parts = line.split(':');
          if (parts.length != 2) throw const FormatException('صيغة المكافآت المتدرجة غير صحيحة');
          parsedTiers.add({
            'threshold': int.parse(parts[0].trim()),
            'points': int.parse(parts[1].trim()),
          });
        }
        final taskConfig = <String, dynamic>{
          'condition_type': condition,
          'condition_logic': conditionLogic,
          'conditions': [
            {
              'type': condition,
              'value': int.tryParse(threshold.text.trim()) ?? 0,
              'friend_count': int.tryParse(friendCount.text.trim()) ?? 0,
              'recurrence': recurrence,
              'proof_method': proof,
              'proof_instructions': proofInstructions.text.trim(),
            },
            ...extraConditions.map((item) => {
              'type': item['type'],
              'value': int.tryParse((item['value'] as TextEditingController).text.trim()) ?? 0,
              'friend_count': int.tryParse((item['friends'] as TextEditingController).text.trim()) ?? 0,
            }),
          ],
          'threshold': int.tryParse(threshold.text.trim()) ?? 0,
          'friend_count': int.tryParse(friendCount.text.trim()) ?? 0,
          'proof_method': proof,
          'proof_instructions': proofInstructions.text.trim(),
          'recurrence': recurrence,
          'version': 1,
        };
        await Supabase.instance.client.rpc('admin_save_task', params: {
          'p_task_id': row?['id'],
          'p_title_ar': ar.text.trim(),
          'p_title_fr': fr.text.trim().isEmpty ? null : fr.text.trim(),
          'p_description_ar': dar.text.trim().isEmpty ? null : dar.text.trim(),
          'p_description_fr': dfr.text.trim().isEmpty ? null : dfr.text.trim(),
          'p_task_type': taskType,
          'p_reward_points': int.parse(points.text.trim()),
          'p_is_active': active,
          'p_starts_at': startsAt?.toUtc().toIso8601String(),
          'p_ends_at': endsAt == null ? null : DateTime(endsAt!.year, endsAt!.month, endsAt!.day, 23, 59, 59).toUtc().toIso8601String(),
          'p_daily_limit': limit.text.trim().isEmpty ? null : int.parse(limit.text.trim()),
          'p_task_config': taskConfig,
          'p_reward_tiers': parsedTiers,
          'p_max_participants': maxParticipants.text.trim().isEmpty ? null : int.parse(maxParticipants.text.trim()),
        });
        toast('تم حفظ المهمة وشروطها ومكافآتها.');
        setState(load);
      } catch (e) {
        toast('تعذر حفظ المهمة: $e');
      }
    }
    ar.dispose(); fr.dispose(); dar.dispose(); dfr.dispose(); points.dispose();
    limit.dispose(); maxParticipants.dispose(); threshold.dispose(); friendCount.dispose();
    proofInstructions.dispose(); tiers.dispose();
    for (final item in extraConditions) {
      (item['value'] as TextEditingController).dispose();
      (item['friends'] as TextEditingController).dispose();
    }
  }

  Future<void> review(Map<String,dynamic> row, String status) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: Text(status == 'approved' ? 'اعتماد الإنجاز؟' : 'رفض الإنجاز؟'),
      content: const Text('اعتماد الإنجاز يفعّل آلية المكافأة الخادمية ويسجل القرار في سجل التدقيق.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx,false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx,true), child: const Text('تأكيد')),
      ]));
    if (ok != true) return;
    try {
      await Supabase.instance.client.rpc('admin_review_task_completion',
        params: {'p_completion_id': row['id'], 'p_status': status});
      toast('تم إرسال قرار المراجعة.'); setState(load);
    } catch (e) { toast('تعذر تنفيذ المراجعة: $e'); }
  }

  Future<void> finishTopup(Map<String,dynamic> row, bool success) async {
    final note = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: Text(success ? 'اعتماد طلب الشحن' : 'رفض طلب الشحن'),
      content: TextField(controller: note, maxLines: 3,
        decoration: const InputDecoration(labelText: 'ملاحظة المشرف')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx,false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx,true), child: const Text('تأكيد')),
      ]));
    if (ok == true) {
      try {
        await Supabase.instance.client.rpc('admin_finish_topup', params: {
          'p_request_id': row['id'], 'p_success': success,
          'p_admin_note': note.text.trim().isEmpty ? null : note.text.trim(),
        });
        toast('تم إرسال القرار وتسجيله في سجل التدقيق.'); setState(load);
      } catch (e) { toast('تعذر تنفيذ العملية: $e'); }
    }
    note.dispose();
  }

  Future<void> editUser(Map<String,dynamic> row) async {
    final first = TextEditingController(text: row['first_name']?.toString() ?? '');
    final last = TextEditingController(text: row['last_name']?.toString() ?? '');
    final phone = TextEditingController(text: row['phone']?.toString() ?? '');
    final city = TextEditingController(text: row['city']?.toString() ?? '');
    final postal = TextEditingController(text: row['postal_code']?.toString() ?? '');
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('تعديل بيانات المستخدم'),
      content: SizedBox(width: 420, child: SingleChildScrollView(child: Column(
        mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: first, decoration: const InputDecoration(labelText: 'الاسم الشخصي')),
          TextField(controller: last, decoration: const InputDecoration(labelText: 'النسب')),
          TextField(controller: phone, keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'رقم الهاتف')),
          TextField(controller: city, decoration: const InputDecoration(labelText: 'المدينة')),
          TextField(controller: postal, decoration: const InputDecoration(labelText: 'الرمز البريدي')),
        ]))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx,false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx,true), child: const Text('حفظ التعديلات')),
      ]));
    if (ok == true) {
      try {
        await Supabase.instance.client.rpc('admin_update_user_profile', params: {
          'p_user_id': row['id'],
          'p_first_name': first.text.trim(),
          'p_last_name': last.text.trim(),
          'p_phone': phone.text.trim(),
          'p_city': city.text.trim(),
          'p_postal_code': postal.text.trim(),
        });
        toast('تم تحديث بيانات المستخدم وتسجيل الإجراء.');
        setState(load);
      } catch (e) { toast('تعذر تعديل المستخدم: $e'); }
    }
    first.dispose(); last.dispose(); phone.dispose(); city.dispose(); postal.dispose();
  }

  Future<void> adjustUserWallet(Map<String,dynamic> row) async {
    final points = TextEditingController();
    final reason = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('تعديل رصيد النقاط'),
      content: SizedBox(width: 420, child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: points, keyboardType: const TextInputType.numberWithOptions(signed: true),
          decoration: const InputDecoration(labelText: 'عدد النقاط (+ إضافة، - خصم)')),
        TextField(controller: reason, maxLines: 3, maxLength: 500,
          decoration: const InputDecoration(labelText: 'سبب التعديل (إلزامي)')),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx,false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx,true), child: const Text('تأكيد التعديل')),
      ]));
    if (ok == true) {
      try {
        final amount = int.parse(points.text.trim());
        await Supabase.instance.client.rpc('admin_adjust_user_wallet', params: {
          'p_user_id': row['id'], 'p_points': amount, 'p_reason': reason.text.trim(),
        });
        toast('تم تعديل النقاط وتسجيل المعاملة في سجل التدقيق.');
      } catch (e) { toast('تعذر تعديل النقاط: $e'); }
    }
    points.dispose(); reason.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(children: [
    if (widget.section.table == 'tasks' && {'owner','admin'}.contains(widget.role))
      Padding(padding: const EdgeInsets.fromLTRB(14,12,14,0), child: SizedBox(width: double.infinity,
        child: FilledButton.icon(onPressed: () => saveTask(), icon: const Icon(Icons.add),
          label: const Text('إضافة مهمة')))),
    Padding(padding: const EdgeInsets.all(14), child: TextField(controller: search,
      onChanged: (_) => setState(() {}),
      decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'بحث في النتائج'))),
    Expanded(child: FutureBuilder<List<Map<String,dynamic>>>(future: future, builder: (context,s) {
      if (s.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (s.hasError) return ErrorPanel(title: 'تعذر تحميل ${widget.section.title}',
        error: s.error.toString(), onRetry: () => setState(load));
      final q = search.text.toLowerCase().trim();
      final rows = (s.data ?? []).where((r) => q.isEmpty ||
        r.entries.any((e) => e.key != 'id' && e.value.toString().toLowerCase().contains(q))).toList();
      if (rows.isEmpty) return const Center(child: Text('لا توجد سجلات مطابقة.'));
      return RefreshIndicator(onRefresh: () async => setState(load),
        child: ListView.builder(padding: const EdgeInsets.symmetric(horizontal: 12),
          itemCount: rows.length, itemBuilder: (context,i) {
            final row = rows[i];
            final title = _rowTitle(row);
            final sub = row.entries.where((e) => !['id','payload'].contains(e.key) && e.value != null)
              .take(4).map((e) => _fieldLabel(e.key)+': '+_displayAdminValue(e.key, e.value)).join(' • ');
            Widget? trailing;
            if (widget.section.table == 'topup_requests' && ['pending','processing'].contains(row['status'])) {
              trailing = PopupMenuButton<bool>(onSelected: (v) => finishTopup(row,v), itemBuilder: (_) => const [
                PopupMenuItem(value: true, child: Text('اعتماد وإتمام')),
                PopupMenuItem(value: false, child: Text('رفض الطلب')),
              ]);
            } else if (widget.section.table == 'tasks' && {'owner','admin'}.contains(widget.role)) {
              trailing = IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => saveTask(row));
            } else if (widget.section.table == 'task_completions' && row['status'] == 'pending' &&
                {'owner','admin'}.contains(widget.role)) {
              trailing = PopupMenuButton<String>(onSelected: (v) => review(row,v), itemBuilder: (_) => const [
                PopupMenuItem(value: 'approved', child: Text('اعتماد')),
                PopupMenuItem(value: 'rejected', child: Text('رفض')),
              ]);
            } else if (widget.section.table == 'profiles') {
              trailing = PopupMenuButton<String>(
                tooltip: 'إجراءات المستخدم',
                onSelected: (action) async {
                  if (action == 'copy') {
                    await Clipboard.setData(ClipboardData(text: row['public_id']?.toString() ?? ''));
                    toast('تم نسخ المعرف العام.');
                  } else if (action == 'edit') {
                    await editUser(row);
                  } else if (action == 'wallet') {
                    await adjustUserWallet(row);
                  }
                },
                itemBuilder: (_) => [
                  if (row['public_id'] != null)
                    const PopupMenuItem(value: 'copy', child: Text('نسخ المعرف العام')),
                  if ({'owner','admin'}.contains(widget.role))
                    const PopupMenuItem(value: 'edit', child: Text('تعديل البيانات')),
                  if ({'owner','admin','finance'}.contains(widget.role))
                    const PopupMenuItem(value: 'wallet', child: Text('إضافة أو خصم نقاط')),
                ],
              );
            }
            return Card(elevation: 0, child: ListTile(
              title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(sub, maxLines: 3, overflow: TextOverflow.ellipsis),
              trailing: trailing ?? const Icon(Icons.chevron_left),
              onTap: () => showModalBottomSheet(context: context, isScrollControlled: true,
                builder: (_) => SafeArea(child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(18),
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.bold,fontSize: 19)),
                    ...row.entries.where((e) => e.key != 'payload' && !(widget.section.table == 'profiles' && e.key == 'id')).map((e) => ListTile(
                      title: Text(_fieldLabel(e.key)),
                      subtitle: SelectableText(_displayAdminValue(e.key, e.value)))),
                  ]))),
            ));
          }));
    })),
  ]);

  String _rowTitle(Map<String,dynamic> row) {
    for (final k in ['username','public_id','display_name','first_name','title_ar','subject','operator','offer_name',
      'transaction_type','description','transaction_id','click_id','role','status','phone']) {
      if (row[k] != null && row[k].toString().isNotEmpty) {
        if (k == 'username') return '@${row[k]}';
        return row[k].toString();
      }
    }
    return row['phone']?.toString() ?? row['referral_code']?.toString() ?? 'سجل';
  }
}

class SupportTicketsPage extends StatefulWidget {
  const SupportTicketsPage({super.key});
  @override
  State<SupportTicketsPage> createState() => _SupportTicketsPageState();
}
class _SupportTicketsPageState extends State<SupportTicketsPage> {
  String status = 'all';
  late Future<List<Map<String,dynamic>>> future;
  @override
  void initState() { super.initState(); load(); }
  void load() {
    future = Supabase.instance.client.rpc('admin_list_support_tickets', params: {
      'p_status': status == 'all' ? null : status, 'p_limit': 300,
    }).then((v) => List<Map<String,dynamic>>.from(v as List));
  }
  Future<void> reply(Map<String,dynamic> row) async {
    final text = TextEditingController(text: row['admin_reply']?.toString() ?? '');
    String next = 'answered';
    final ok = await showDialog<bool>(context: context, builder: (ctx) =>
      StatefulBuilder(builder: (ctx,setDialog) => AlertDialog(
        title: const Text('الرد على تذكرة الدعم'),
        content: SizedBox(width: 420, child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(row['subject']?.toString() ?? 'تذكرة دعم'),
          TextField(controller: text, maxLines: 5, decoration: const InputDecoration(labelText: 'رد المشرف')),
          DropdownButtonFormField<String>(value: next, decoration: const InputDecoration(labelText: 'الحالة'),
            items: const [
              DropdownMenuItem(value: 'in_progress', child: Text('قيد المعالجة')),
              DropdownMenuItem(value: 'answered', child: Text('تم الرد')),
              DropdownMenuItem(value: 'closed', child: Text('مغلقة')),
            ], onChanged: (v) => setDialog(() => next = v ?? 'answered')),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx,false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx,true), child: const Text('إرسال الرد')),
        ],
      )));
    if (ok == true) {
      try {
        await Supabase.instance.client.rpc('admin_reply_support_ticket', params: {
          'p_ticket_id': row['id'], 'p_reply': text.text.trim(), 'p_status': next,
        });
        toast('تم حفظ الرد وتحديث حالة التذكرة.'); setState(load);
      } catch (e) { toast('تعذر إرسال الرد: $e'); }
    }
    text.dispose();
  }
  void toast(String s) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  }
  @override
  Widget build(BuildContext context) => Column(children: [
    Padding(padding: const EdgeInsets.all(12), child: DropdownButtonFormField<String>(
      value: status, decoration: const InputDecoration(labelText: 'تصفية التذاكر'),
      items: const [
        DropdownMenuItem(value: 'all', child: Text('كل الحالات')),
        DropdownMenuItem(value: 'open', child: Text('مفتوحة')),
        DropdownMenuItem(value: 'in_progress', child: Text('قيد المعالجة')),
        DropdownMenuItem(value: 'answered', child: Text('تم الرد')),
        DropdownMenuItem(value: 'closed', child: Text('مغلقة')),
      ], onChanged: (v) => setState(() { status = v ?? 'all'; load(); }))),
    Expanded(child: FutureBuilder<List<Map<String,dynamic>>>(future: future, builder: (context,s) {
      if (s.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (s.hasError) return ErrorPanel(title: 'تعذر تحميل تذاكر الدعم',
        error: s.error.toString(), onRetry: () => setState(load));
      final rows = s.data ?? [];
      if (rows.isEmpty) return const Center(child: Text('لا توجد تذاكر حالياً.'));
      return RefreshIndicator(onRefresh: () async => setState(load), child: ListView.builder(
        itemCount: rows.length, itemBuilder: (context,i) {
          final r = rows[i];
          return Card(margin: const EdgeInsets.symmetric(horizontal: 12,vertical: 5),
            child: ListTile(title: Text(r['subject']?.toString() ?? 'تذكرة'),
              subtitle: Text('${r['status']} • ${r['message'] ?? ''}', maxLines: 3, overflow: TextOverflow.ellipsis),
              trailing: const Icon(Icons.reply_outlined),
              onTap: () => showModalBottomSheet(context: context, isScrollControlled: true,
                builder: (_) => SafeArea(child: Padding(padding: const EdgeInsets.all(18),
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(r['subject']?.toString() ?? '', style: const TextStyle(fontSize: 19,fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8), Text(r['message']?.toString() ?? ''),
                    if (r['admin_reply'] != null) ...[const Divider(), const Text('آخر رد'), Text(r['admin_reply'].toString())],
                    const SizedBox(height: 14),
                    FilledButton.icon(onPressed: () { Navigator.pop(context); reply(r); },
                      icon: const Icon(Icons.reply), label: const Text('الرد وتحديث الحالة')),
                  ]))))),
          );
        }));
    })),
  ]);
}

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});
  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}
class _NotificationsPageState extends State<NotificationsPage> {
  late Future<List<Map<String,dynamic>>> future;
  @override
  void initState() { super.initState(); load(); }
  void load() {
    future = Supabase.instance.client.rpc('admin_list_app_notifications', params: {'p_limit':300})
      .then((v) => List<Map<String,dynamic>>.from(v as List));
  }
  Future<void> create() async {
    final title = TextEditingController(), body = TextEditingController(), uid = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('إرسال إشعار'),
      content: SizedBox(width: 420, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: title, decoration: const InputDecoration(labelText: 'عنوان الإشعار')),
        TextField(controller: body, maxLines: 4, decoration: const InputDecoration(labelText: 'نص الإشعار')),
        TextField(controller: uid, decoration: const InputDecoration(labelText: 'معرّف مستخدم محدد (اتركه فارغاً للجميع)')),
      ]))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx,false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx,true), child: const Text('إرسال')),
      ]));
    if (ok == true) {
      try {
        await Supabase.instance.client.rpc('admin_create_app_notification', params: {
          'p_user_id': uid.text.trim().isEmpty ? null : uid.text.trim(),
          'p_title': title.text.trim(), 'p_body': body.text.trim(),
        });
        toast('تم إنشاء الإشعار.'); setState(load);
      } catch (e) { toast('تعذر إرسال الإشعار: $e'); }
    }
    title.dispose(); body.dispose(); uid.dispose();
  }
  void toast(String s) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  }
  @override
  Widget build(BuildContext context) => Column(children: [
    Padding(padding: const EdgeInsets.all(12), child: SizedBox(width: double.infinity,
      child: FilledButton.icon(onPressed: create, icon: const Icon(Icons.add_alert),
        label: const Text('إرسال إشعار جديد')))),
    Expanded(child: FutureBuilder<List<Map<String,dynamic>>>(future: future, builder: (context,s) {
      if (s.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (s.hasError) return ErrorPanel(title: 'تعذر تحميل الإشعارات',
        error: s.error.toString(), onRetry: () => setState(load));
      final rows = s.data ?? [];
      if (rows.isEmpty) return const Center(child: Text('لا توجد إشعارات.'));
      return RefreshIndicator(onRefresh: () async => setState(load), child: ListView.builder(
        itemCount: rows.length, itemBuilder: (context,i) => Card(
          margin: const EdgeInsets.symmetric(horizontal: 12,vertical: 5),
          child: ListTile(leading: const Icon(Icons.notifications_outlined),
            title: Text(rows[i]['title']?.toString() ?? ''),
            subtitle: Text('${rows[i]['body'] ?? ''}\n${rows[i]['user_id'] == null ? 'إشعار عام' : 'لمستخدم محدد'}',
              maxLines: 4, overflow: TextOverflow.ellipsis)))));
    })),
  ]);
}

class ProviderEventsPage extends StatefulWidget {
  const ProviderEventsPage({super.key, required this.provider});
  final String provider;
  @override
  State<ProviderEventsPage> createState() => _ProviderEventsPageState();
}
class _ProviderEventsPageState extends State<ProviderEventsPage> {
  late Future<List<Map<String,dynamic>>> future;
  @override
  void initState() { super.initState(); load(); }
  void load() {
    final rpc = widget.provider == 'offerwall' ? 'admin_list_offerwall_events' : 'admin_list_tplayad_events';
    future = Supabase.instance.client.rpc(rpc, params: {'p_limit':300})
      .then((v) => List<Map<String,dynamic>>.from(v as List));
  }
  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String,dynamic>>>(future: future, builder: (context,s) {
    if (s.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
    if (s.hasError) return ErrorPanel(title: 'تعذر تحميل سجلات ${widget.provider}',
      error: s.error.toString(), onRetry: () => setState(load));
    final rows = s.data ?? [];
    if (rows.isEmpty) return const Center(child: Text('لا توجد أحداث مسجلة.'));
    return RefreshIndicator(onRefresh: () async => setState(load), child: ListView.builder(
      itemCount: rows.length, itemBuilder: (context,i) {
        final r = rows[i];
        final name = r['offer_name']?.toString() ?? r['transaction_id']?.toString() ?? r['click_id']?.toString() ?? 'حدث';
        return Card(margin: const EdgeInsets.symmetric(horizontal:12,vertical:5),
          child: ListTile(title: Text(name),
            subtitle: Text('الحالة: ${r['status']} • المكافأة: ${r['reward'] ?? r['currency_amount'] ?? '—'} • ${r['processing_status'] ?? ''}'),
            onTap: () => showModalBottomSheet(context: context, builder: (_) => SafeArea(
              child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(16),
                children: r.entries.map((e) => ListTile(title: Text(_fieldLabel(e.key)),
                  subtitle: SelectableText(e.value?.toString() ?? '—'))).toList())))));
      }));
  });
}

class StaffRolesPage extends StatefulWidget {
  const StaffRolesPage({super.key});
  @override
  State<StaffRolesPage> createState() => _StaffRolesPageState();
}
class _StaffRolesPageState extends State<StaffRolesPage> {
  late Future<List<Map<String,dynamic>>> future;
  @override
  void initState() { super.initState(); load(); }
  void load() {
    future = Supabase.instance.client.rpc('admin_list_staff_roles')
      .then((v) => List<Map<String,dynamic>>.from(v as List));
  }
  void toast(String s) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  }
  Future<void> assign() async {
    final id = TextEditingController(); String role = 'support';
    final ok = await showDialog<bool>(context: context, builder: (ctx) =>
      StatefulBuilder(builder: (ctx,setDialog) => AlertDialog(
        title: const Text('إضافة مشرف أو تعديل صلاحية'),
        content: SizedBox(width: 420, child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: id, decoration: const InputDecoration(labelText: 'معرّف حساب المستخدم في Auth')),
          DropdownButtonFormField<String>(value: role, decoration: const InputDecoration(labelText: 'الدور'),
            items: const [
              DropdownMenuItem(value:'admin',child:Text('مشرف إداري')),
              DropdownMenuItem(value:'finance',child:Text('مالية')),
              DropdownMenuItem(value:'support',child:Text('دعم')),
            ], onChanged: (v) => setDialog(() => role = v ?? 'support')),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx,false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx,true), child: const Text('حفظ الصلاحية')),
        ],
      )));
    if (ok == true) {
      try {
        await Supabase.instance.client.rpc('admin_set_staff_role', params: {'p_user_id':id.text.trim(),'p_role':role});
        toast('تم تحديث الصلاحية.'); setState(load);
      } catch (e) { toast('تعذر تحديث الصلاحية: $e'); }
    }
    id.dispose();
  }
  Future<void> remove(String id) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('إزالة صلاحية المشرف؟'),
      content: Text('سيتم إزالة الدور الإداري للحساب $id.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx,false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx,true), child: const Text('إزالة')),
      ]));
    if (ok == true) {
      try {
        await Supabase.instance.client.rpc('admin_set_staff_role', params: {'p_user_id':id,'p_role':null});
        toast('تمت إزالة الصلاحية.'); setState(load);
      } catch (e) { toast('تعذر إزالة الصلاحية: $e'); }
    }
  }
  @override
  Widget build(BuildContext context) => Column(children: [
    Padding(padding: const EdgeInsets.all(12), child: SizedBox(width: double.infinity,
      child: FilledButton.icon(onPressed: assign, icon: const Icon(Icons.person_add_alt),
        label: const Text('إضافة مشرف')))),
    Expanded(child: FutureBuilder<List<Map<String,dynamic>>>(future: future, builder: (context,s) {
      if (s.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (s.hasError) return ErrorPanel(title: 'قائمة المشرفين متاحة للمالك فقط',
        error: s.error.toString(), onRetry: () => setState(load));
      final rows = s.data ?? [];
      return ListView.builder(itemCount: rows.length, itemBuilder: (context,i) {
        final r = rows[i]; final id = r['user_id'].toString();
        return Card(margin: const EdgeInsets.symmetric(horizontal:12,vertical:5),
          child: ListTile(leading: const Icon(Icons.verified_user_outlined),
            title: Text(_roleLabel(r['role']?.toString())), subtitle: SelectableText(id),
            trailing: r['role'] == 'owner' ? const Chip(label: Text('المالك'))
              : IconButton(icon: const Icon(Icons.person_remove_outlined), onPressed: () => remove(id))));
      });
    })),
  ]);
}


class RewardCatalogAdminPage extends StatefulWidget {
  const RewardCatalogAdminPage({super.key});
  @override
  State<RewardCatalogAdminPage> createState() => _RewardCatalogAdminPageState();
}

class _RewardCatalogAdminPageState extends State<RewardCatalogAdminPage> {
  int version = 0;
  bool busy = false;

  Future<List<Map<String,dynamic>>> loadCatalog() async {
    final rows = await Supabase.instance.client.from('reward_catalog').select('*').order('created_at', ascending: false).limit(200);
    return List<Map<String,dynamic>>.from(rows);
  }

  Future<List<Map<String,dynamic>>> loadCategories() async {
    final rows = await Supabase.instance.client.from('reward_store_categories').select('category_key,title_ar').eq('is_enabled', true).order('title_ar');
    return List<Map<String,dynamic>>.from(rows);
  }

  Future<List<Map<String,dynamic>>> loadRedemptions() async {
    final rows = await Supabase.instance.client.rpc('admin_list_reward_redemptions_v2');
    return List<Map<String,dynamic>>.from(rows as List);
  }

  void toast(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String categoryTitle(String? key, List<Map<String,dynamic>> categories) {
    for (final c in categories) {
      if (c['category_key']?.toString() == key) return c['title_ar']?.toString() ?? key ?? '';
    }
    return key ?? 'غير مصنف';
  }

  Future<void> editReward([Map<String,dynamic>? item, List<Map<String,dynamic>> categories = const []]) async {
    if (categories.isEmpty) { toast('لا توجد فئات مفعّلة للمكافآت.'); return; }
    final title = TextEditingController(text: item?['title_ar']?.toString() ?? '');
    final description = TextEditingController(text: item?['description_ar']?.toString() ?? '');
    final points = TextEditingController(text: item?['points_cost']?.toString() ?? '500');
    final stock = TextEditingController(text: item?['stock_quantity']?.toString() ?? '');
    bool active = item?['is_active'] == true;
    String category = categories.any((c) => c['category_key'] == item?['category'])
        ? item!['category'].toString() : categories.first['category_key'].toString();
    XFile? pickedImage;
    Uint8List? previewBytes;
    String? imageUrl = item?['image_url']?.toString();

    final ok = await showDialog<bool>(context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setDialog) => AlertDialog(
        title: Text(item == null ? 'إضافة مكافأة رقمية' : 'تعديل المكافأة'),
        content: SizedBox(width: 440, child: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextField(controller: title, maxLength: 100, decoration: const InputDecoration(labelText: 'اسم المكافأة بالعربية')),
            TextField(controller: description, maxLines: 3, maxLength: 1000, decoration: const InputDecoration(labelText: 'وصف المكافأة وتفاصيلها')),
            DropdownButtonFormField<String>(
              value: category,
              decoration: const InputDecoration(labelText: 'فئة المكافأة'),
              items: categories.map((c) => DropdownMenuItem<String>(value: c['category_key'].toString(), child: Text(c['title_ar']?.toString() ?? c['category_key'].toString()))).toList(),
              onChanged: (v) { if (v != null) setDialog(() => category = v); },
            ),
            const SizedBox(height: 12),
            const Align(alignment: Alignment.centerRight, child: Text('صورة المكافأة', style: TextStyle(fontWeight: FontWeight.w600))),
            const SizedBox(height: 8),
            Container(height: 150, decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(12)), alignment: Alignment.center,
              child: previewBytes != null
                ? ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(previewBytes!, fit: BoxFit.contain, width: double.infinity, height: 150))
                : (imageUrl != null && imageUrl!.isNotEmpty)
                  ? ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.network(imageUrl!, fit: BoxFit.contain, width: double.infinity, height: 150, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined, size: 42)))
                  : const Icon(Icons.image_outlined, size: 42, color: Colors.grey)),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                final selected = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 1400);
                if (selected != null) {
                  final bytes = await selected.readAsBytes();
                  setDialog(() { pickedImage = selected; previewBytes = bytes; });
                }
              },
              icon: const Icon(Icons.photo_library_outlined), label: const Text('اختيار صورة من الهاتف'),
            ),
            TextField(controller: points, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'تكلفة المكافأة بالنقاط')),
            TextField(controller: stock, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الكمية (اتركها فارغة لمخزون غير محدود)')),
            const SizedBox(height: 8),
            const ListTile(contentPadding: EdgeInsets.zero, leading: Icon(Icons.lock_outline), title: Text('مكافأة رقمية — تسليم يدوي'), subtitle: Text('يتم إدخال رمز أو رابط التسليم عند معالجة طلب المستخدم.')),
            SwitchListTile(contentPadding: EdgeInsets.zero, value: active, title: const Text('نشر المكافأة للمستخدمين'), onChanged: (v) => setDialog(() => active = v)),
          ]))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx,false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx,true), child: const Text('حفظ المكافأة')),
        ],
      )));
    if (ok == true) {
      final parsedPoints = int.tryParse(points.text.trim());
      final parsedStock = stock.text.trim().isEmpty ? null : int.tryParse(stock.text.trim());
      if (title.text.trim().length < 2 || title.text.trim().length > 100 || parsedPoints == null || parsedPoints <= 0 ||
          (stock.text.trim().isNotEmpty && (parsedStock == null || parsedStock < 0))) {
        toast('تحقق من الاسم والتكلفة والكمية قبل الحفظ.');
      } else {
        setState(() => busy = true);
        try {
          if (pickedImage != null) {
            final ext = pickedImage!.name.split('.').last.toLowerCase();
            if (!{'jpg','jpeg','png','webp'}.contains(ext)) throw Exception('صيغة الصورة غير مدعومة. استخدم JPG أو PNG أو WEBP.');
            final mime = ext == 'png' ? 'image/png' : ext == 'webp' ? 'image/webp' : 'image/jpeg';
            final path = 'catalog/${DateTime.now().microsecondsSinceEpoch}.$ext';
            final bytes = await pickedImage!.readAsBytes();
            await Supabase.instance.client.storage.from('reward-products').uploadBinary(path, bytes, fileOptions: FileOptions(contentType: mime, upsert: false));
            imageUrl = Supabase.instance.client.storage.from('reward-products').getPublicUrl(path);
          }
          await Supabase.instance.client.rpc('admin_upsert_reward_catalog_v2', params: {
            'p_id': item?['id'], 'p_title_ar': title.text.trim(), 'p_description_ar': description.text.trim(),
            'p_points_cost': parsedPoints, 'p_stock_quantity': parsedStock, 'p_image_url': imageUrl,
            'p_is_active': active, 'p_category': category,
          });
          toast('تم حفظ المكافأة وصورتها بنجاح.');
          if (mounted) setState(() => version++);
        } catch (e) { toast('تعذر حفظ المكافأة: $e'); }
        finally { if (mounted) setState(() => busy = false); }
      }
    }
    title.dispose(); description.dispose(); points.dispose(); stock.dispose();
  }

  Future<void> deleteReward(Map<String, dynamic> item) async {
    final name = item['title_ar']?.toString() ?? 'هذه المكافأة';
    final confirm = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('حذف المكافأة'),
      content: Text('هل تريد حذف "$name"؟ إذا كانت مرتبطة بطلبات استبدال سابقة فسيتم إخفاؤها بدلاً من حذف سجلها.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
        FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.red), onPressed: () => Navigator.pop(ctx, true), child: const Text('تأكيد الحذف')),
      ],
    ));
    if (confirm != true) return;
    try {
      final result = await Supabase.instance.client.rpc('admin_delete_reward_catalog', params: {'p_id': item['id']});
      toast(result == 'hidden' ? 'لها طلبات سابقة؛ تم إخفاؤها للحفاظ على سجل الاستبدال.' : 'تم حذف المكافأة.');
      if (mounted) setState(() => version++);
    } catch (e) { toast('تعذر حذف المكافأة: $e'); }
  }

  Future<void> process(Map<String,dynamic> row, String action) async {
    final note = TextEditingController();
    final label = action == 'approve' ? 'الموافقة على الطلب' : action == 'fulfill' ? 'تأكيد تسليم المكافأة' : 'رفض الطلب وإرجاع النقاط';
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: Text(label),
      content: TextField(controller: note, maxLines: 4, maxLength: 2000, decoration: InputDecoration(
        labelText: action == 'fulfill' ? 'بيانات التسليم للمستخدم (إلزامية)' : 'ملاحظة للمستخدم (اختيارية)',
        helperText: action == 'fulfill' ? 'أدخل رمز الاستبدال أو رابط/تفاصيل التسليم الرقمي.' :
          action == 'reject' ? 'سيتم إلغاء حجز النقاط وإعادتها إلى رصيد المستخدم.' : 'يمكنك إضافة ملاحظة للمستخدم عند الموافقة.',
      )),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx,false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx,true), child: const Text('تأكيد')),
      ]));
    if (ok == true) {
      if (action == 'fulfill' && note.text.trim().length < 3) {
        toast('أدخل بيانات التسليم قبل تأكيد إتمام الطلب.'); note.dispose(); return;
      }
      try {
        await Supabase.instance.client.rpc('admin_process_reward_redemption', params: {
          'p_redemption_id': row['id'], 'p_action': action, 'p_admin_note': note.text.trim().isEmpty ? null : note.text.trim(),
        });
        toast(action == 'reject' ? 'تم رفض الطلب وإرجاع النقاط للمستخدم.' : action == 'fulfill' ? 'تم تأكيد التسليم وحفظ بياناته.' : 'تمت الموافقة على الطلب.');
        if (mounted) setState(() => version++);
      } catch (e) { toast('تعذر تحديث الطلب: $e'); }
    }
    note.dispose();
  }

  String statusLabel(String? s) {
    switch (s) {
      case 'pending': return 'قيد المراجعة — النقاط محجوزة';
      case 'approved': return 'تمت الموافقة — بانتظار التسليم';
      case 'rejected': return 'مرفوض — أُعيدت النقاط';
      case 'fulfilled': return 'تم التسليم';
      default: return s ?? 'غير محدد';
    }
  }

  Future<Map<String, dynamic>> loadStoreData() async {
    final catalog = await loadCatalog();
    List<Map<String,dynamic>> categories = [];
    List<Map<String,dynamic>> redemptions = [];
    String? categoriesError; String? redemptionsError;
    try { categories = await loadCategories(); } catch (error) { categoriesError = error.toString(); }
    try { redemptions = await loadRedemptions(); } catch (error) { redemptionsError = error.toString(); }
    return {'catalog': catalog, 'categories': categories, 'redemptions': redemptions, 'categoriesError': categoriesError, 'redemptionsError': redemptionsError};
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    key: ValueKey(version), future: loadStoreData(),
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError) return ErrorPanel(title: 'تعذر تحميل كتالوج متجر النقاط', error: snapshot.error.toString(), onRetry: () => setState(() => version++));
      final data = snapshot.data!;
      final catalog = data['catalog'] as List<Map<String,dynamic>>;
      final categories = data['categories'] as List<Map<String,dynamic>>;
      final redemptions = data['redemptions'] as List<Map<String,dynamic>>;
      final categoriesError = data['categoriesError'] as String?;
      final redemptionsError = data['redemptionsError'] as String?;
      return ListView(padding: const EdgeInsets.all(14), children: [
        if (categoriesError != null) Card(color: Colors.orange.withOpacity(.10), child: Padding(padding: const EdgeInsets.all(12), child: Text('تعذر تحميل فئات المكافآت: $categoriesError'))),
        if (redemptionsError != null) Card(color: Colors.orange.withOpacity(.10), child: Padding(padding: const EdgeInsets.all(12), child: Text('تعذر تحميل طلبات الاستبدال، لكن يمكنك إدارة الكتالوج. التفاصيل: $redemptionsError'))),
        SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: busy ? null : () => editReward(null, categories), icon: const Icon(Icons.add), label: const Text('إضافة مكافأة جديدة'))),
        const SizedBox(height: 12),
        const Text('كتالوج المكافآت الرقمية', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        if (catalog.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('لم تتم إضافة مكافآت بعد. أضف مكافأة وحدد فئتها وصورتها ثم فعّل نشرها.'))),
        ...catalog.map((r) {
          final image = r['image_url']?.toString() ?? '';
          return Card(elevation: 0, child: ListTile(
            leading: image.isEmpty ? Icon(r['is_active'] == true ? Icons.card_giftcard : Icons.visibility_off_outlined)
              : ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(image, width: 54, height: 54, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined))),
            title: Text(r['title_ar']?.toString() ?? 'مكافأة', style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('${categoryTitle(r['category']?.toString(), categories)} • ${r['points_cost']} نقطة • ' +
              (r['stock_quantity'] == null ? 'مخزون غير محدود' : 'المخزون: ${r['stock_quantity']}') + ' • ' + (r['is_active'] == true ? 'منشورة' : 'مخفية')),
            trailing: PopupMenuButton<String>(
              onSelected: (value) { if (value == 'edit') editReward(r, categories); if (value == 'delete') deleteReward(r); },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: ListTile(dense: true, leading: Icon(Icons.edit_outlined), title: Text('تعديل'))),
                PopupMenuItem(value: 'delete', child: ListTile(dense: true, leading: Icon(Icons.delete_outline, color: Colors.red), title: Text('حذف', style: TextStyle(color: Colors.red)))),
              ],
            ),
          ));
        }),
        const SizedBox(height: 18),
        const Text('طلبات الاستبدال', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        if (redemptions.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('لا توجد طلبات استبدال حالياً.'))),
        ...redemptions.map((r) {
          final status = r['status']?.toString() ?? 'pending';
          final pending = status == 'pending'; final approved = status == 'approved'; final delivered = status == 'fulfilled';
          return Card(elevation: 0, child: Padding(padding: const EdgeInsets.all(12), child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(r['reward_title']?.toString() ?? 'مكافأة', style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('البريد: ${r['user_email']?.toString() ?? 'غير متاح'}'),
              Text('التكلفة: ${r['points_spent']} نقطة'),
              Text('الحالة: ${statusLabel(status)}'),
              if ((r['admin_note']?.toString() ?? '').isNotEmpty) Text('ملاحظة الإدارة: ${r['admin_note']}'),
              if (delivered && (r['delivery_details']?.toString() ?? '').isNotEmpty)
                Card(color: Colors.green.withOpacity(.08), child: Padding(padding: const EdgeInsets.all(9), child: Text('بيانات التسليم: ${r['delivery_details']}'))),
              if (delivered && r['delivered_at'] != null)
                Text('تاريخ التسليم: ${DateTime.tryParse(r['delivered_at'].toString())?.toLocal() ?? r['delivered_at']}'),
              if (pending || approved) ...[
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  if (pending) OutlinedButton(onPressed: () => process(r,'approve'), child: const Text('موافقة')),
                  if (approved) FilledButton(onPressed: () => process(r,'fulfill'), child: const Text('تأكيد التسليم')),
                  if (pending) OutlinedButton(onPressed: () => process(r,'reject'), child: const Text('رفض وإرجاع النقاط')),
                ]),
              ],
            ],
          )));
        }),
      ]);
    },
  );
}

class AuditLogsPage extends StatefulWidget {
  const AuditLogsPage({super.key});
  @override
  State<AuditLogsPage> createState() => _AuditLogsPageState();
}

class _AuditLogsPageState extends State<AuditLogsPage> {
  late Future<List<Map<String, dynamic>>> future;

  @override
  void initState() {
    super.initState();
    load();
  }

  void load() {
    future = Supabase.instance.client
        .rpc('admin_list_audit_logs', params: {'p_limit': 300})
        .then((v) => List<Map<String, dynamic>>.from(v as List));
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<Map<String, dynamic>>>(
        future: future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ErrorPanel(
              title: 'تعذر تحميل سجل التدقيق',
              error: snapshot.error.toString(),
              onRetry: () => setState(load),
            );
          }
          final rows = snapshot.data ?? [];
          if (rows.isEmpty) {
            return const Center(
              child: Text('لا توجد عمليات إدارية مسجلة حتى الآن.'),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => setState(load),
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 10),
              itemCount: rows.length,
              separatorBuilder: (_, __) => const SizedBox(height: 2),
              itemBuilder: (context, index) {
                final row = rows[index];
                final action = _auditActionLabel(row['action']?.toString());
                final target = _auditTargetLabel(row['target_type']?.toString());
                final role = _roleLabel(row['actor_role']?.toString());
                final date = _formatAdminDate(row['created_at']);
                return Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFFEAF0FF),
                      foregroundColor: const Color(0xFF315CCF),
                      child: Icon(_auditIcon(row['action']?.toString())),
                    ),
                    title: Text(action, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(
                        spacing: 7,
                        runSpacing: 5,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _AuditTag(text: role),
                          _AuditTag(text: target),
                          if (date.isNotEmpty)
                            Text(date, style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_left),
                    onTap: () => _showAuditDetails(context, row),
                  ),
                );
              },
            ),
          );
        },
      );
}

class _AuditTag extends StatelessWidget {
  const _AuditTag({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFF0F3F8),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(text, style: const TextStyle(fontSize: 12)),
      );
}

void _showAuditDetails(BuildContext context, Map<String, dynamic> row) {
  final details = row['details'];
  final detailMap = details is Map
      ? Map<String, dynamic>.from(details)
      : <String, dynamic>{};
  final createdAt = _formatAdminDate(row['created_at']);
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.92,
        builder: (context, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
          children: [
            Text(
              _auditActionLabel(row['action']?.toString()),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            _auditDetailRow('منفذ العملية', _roleLabel(row['actor_role']?.toString())),
            _auditDetailRow('نوع العنصر', _auditTargetLabel(row['target_type']?.toString())),
            if (createdAt.isNotEmpty) _auditDetailRow('التاريخ والوقت', createdAt),
            if (row['actor_user_id'] != null)
              _auditDetailRow('معرّف المشرف', row['actor_user_id'].toString(), selectable: true),
            if (row['target_id'] != null)
              _auditDetailRow('معرّف العنصر', row['target_id'].toString(), selectable: true),
            if (detailMap.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('تفاصيل العملية',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 6),
              ...detailMap.entries.map((entry) => _auditDetailRow(
                    _fieldLabel(entry.key),
                    _auditValueLabel(entry.key, entry.value),
                    selectable: entry.key.toLowerCase().contains('id'),
                  )),
            ] else if (details != null) ...[
              const SizedBox(height: 12),
              _auditDetailRow('التفاصيل', details.toString(), selectable: true),
            ],
          ],
        ),
      ),
    ),
  );
}

Widget _auditDetailRow(String label, String value, {bool selectable = false}) =>
    Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFF68758A), fontSize: 12)),
          const SizedBox(height: 3),
          selectable
              ? SelectableText(value, style: const TextStyle(fontSize: 14))
              : Text(value, style: const TextStyle(fontSize: 15)),
          const Divider(height: 14),
        ],
      ),
    );

String _auditActionLabel(String? action) {
  const labels = {
    'topup.process': 'معالجة طلب شحن',
    'task.create': 'إنشاء مهمة',
    'task.update': 'تعديل مهمة',
    'task.review': 'مراجعة إنجاز مهمة',
    'notification.create': 'إنشاء إشعار',
    'support.reply': 'الرد على طلب دعم',
    'staff.role.set': 'تعديل صلاحية مشرف',
    'staff.role.remove': 'إزالة صلاحية مشرف',
  };
  if (action == null || action.isEmpty) return 'عملية إدارية';
  return labels[action] ?? action.replaceAll('.', ' • ');
}

String _auditTargetLabel(String? target) {
  const labels = {
    'topup_request': 'طلب شحن',
    'task': 'مهمة',
    'task_completion': 'إنجاز مهمة',
    'notification': 'إشعار',
    'support_ticket': 'طلب دعم',
    'admin_role': 'صلاحية مشرف',
    'user': 'مستخدم',
  };
  if (target == null || target.isEmpty) return 'عنصر غير محدد';
  return labels[target] ?? target;
}

String _roleLabel(String? role) {
  const labels = {
    'owner': 'المالك',
    'admin': 'مشرف إداري',
    'finance': 'المالية',
    'support': 'الدعم',
  };
  if (role == null || role.isEmpty) return 'غير محدد';
  return labels[role] ?? role;
}

IconData _auditIcon(String? action) {
  if (action == null) return Icons.history;
  if (action.startsWith('topup')) return Icons.payments_outlined;
  if (action.startsWith('task')) return Icons.task_alt_outlined;
  if (action.startsWith('notification')) return Icons.notifications_outlined;
  if (action.startsWith('staff')) return Icons.admin_panel_settings_outlined;
  return Icons.history;
}

String _auditValueLabel(String key, dynamic value) {
  if (value == null) return '—';
  if (key == 'task_type') {
    const types = {
      'daily': 'يومية',
      'video': 'فيديو',
      'survey': 'استبيان',
      'offer': 'عرض',
      'challenge': 'تحدٍ',
    };
    return types[value.toString()] ?? value.toString();
  }
  if (key == 'username') return '@${value.toString().replaceFirst(RegExp(r'^@'), '')}';
  if (key == 'username') return '@${value.toString().replaceFirst(RegExp(r'^@'), '')}';
  if (value is bool) return value ? 'نعم' : 'لا';
  return value.toString();
}

String _formatAdminDate(dynamic value) {
  if (value == null) return '';
  final date = DateTime.tryParse(value.toString())?.toLocal();
  if (date == null) return value.toString();
  String two(int n) => n.toString().padLeft(2, '0');
  return date.year.toString() + '/' + two(date.month) + '/' + two(date.day) +
      '  ' + two(date.hour) + ':' + two(date.minute);
}


class AnalyticsCenterPage extends StatefulWidget {
  const AnalyticsCenterPage({super.key});
  @override
  State<AnalyticsCenterPage> createState() => _AnalyticsCenterPageState();
}

class _AnalyticsCenterPageState extends State<AnalyticsCenterPage> {
  static const _background = Color(0xFF111827);
  static const _panel = Color(0xFF263449);
  static const _muted = Color(0xFFCBD5E1);
  static const _blue = Color(0xFF60A5FA);
  static const _green = Color(0xFF34D399);
  static const _yellow = Color(0xFFFBBF24);
  static const _purple = Color(0xFFC084FC);
  String _range = '7d';
  DateTimeRange? _customRange;
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _fetch();
  }

  DateTimeRange _bounds() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    DateTime start;
    DateTime end = now;
    switch (_range) {
      case 'today': start = today; end = today.add(const Duration(days: 1)); break;
      case 'yesterday': start = today.subtract(const Duration(days: 1)); end = today; break;
      case '30d': start = now.subtract(const Duration(days: 30)); break;
      case 'month': start = DateTime(now.year, now.month, 1); break;
      case 'lastMonth': start = DateTime(now.year, now.month - 1, 1); end = DateTime(now.year, now.month, 1); break;
      case 'year': start = DateTime(now.year, 1, 1); break;
      case 'custom':
        if (_customRange != null) {
          start = DateTime(_customRange!.start.year, _customRange!.start.month, _customRange!.start.day);
          end = DateTime(_customRange!.end.year, _customRange!.end.month, _customRange!.end.day).add(const Duration(days: 1));
        } else { start = now.subtract(const Duration(days: 7)); }
        break;
      default: start = now.subtract(const Duration(days: 7));
    }
    return DateTimeRange(start: start.toUtc(), end: end.toUtc());
  }

  Future<Map<String, dynamic>> _fetch() async {
    final bounds = _bounds();
    final result = await Supabase.instance.client.rpc('admin_analytics_summary', params: {
      'p_start': bounds.start.toIso8601String(),
      'p_end': bounds.end.toIso8601String(),
    });
    return Map<String, dynamic>.from(result as Map);
  }

  void _reload() => setState(() => _future = _fetch());

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context, firstDate: DateTime(2020), lastDate: now,
      initialDateRange: _customRange ?? DateTimeRange(start: now.subtract(const Duration(days: 6)), end: now),
      helpText: 'اختر فترة الإحصائيات', saveText: 'تطبيق', cancelText: 'إلغاء',
    );
    if (picked == null || !mounted) return;
    setState(() { _customRange = picked; _range = 'custom'; _future = _fetch(); });
  }

  num _n(dynamic map, String key) {
    if (map is! Map) return 0;
    final value = map[key];
    return value is num ? value : num.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _count(dynamic value) {
    final number = value is num ? value : num.tryParse(value?.toString() ?? '') ?? 0;
    return number.toStringAsFixed(0);
  }

  String _usd(dynamic value) => r'
  const FinanceReportPage({super.key});
  @override
  State<FinanceReportPage> createState() => _FinanceReportPageState();
}

class _FinanceReportPageState extends State<FinanceReportPage> {
  late Future<List<Map<String, dynamic>>> future;

  @override
  void initState() {
    super.initState();
    load();
  }

  void load() {
    future = Supabase.instance.client
        .from('wallet_transactions')
        .select('points,transaction_type,description,created_at')
        .order('created_at', ascending: false)
        .limit(500)
        .then((rows) => List<Map<String, dynamic>>.from(rows));
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String, dynamic>>>(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.hasError) {
        return ErrorPanel(
          title: 'تعذر تحميل التقرير المالي',
          error: 'تحقق من الاتصال والصلاحيات ثم أعد المحاولة.',
          onRetry: () => setState(load),
        );
      }
      final rows = snapshot.data ?? [];
      double plus = 0, minus = 0;
      for (final row in rows) {
        final points = (row['points'] as num?)?.toDouble() ?? 0;
        if (points >= 0) { plus += points; } else { minus += points.abs(); }
      }
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('الملخص المالي',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 5),
          const Text(
            'ملخص حركات النقاط المسجلة. يعرض آخر 500 حركة فقط، ولا يُعد كشفاً محاسبياً كاملاً.',
            style: TextStyle(color: Color(0xFF68758A), height: 1.4)),
          const SizedBox(height: 14),
          Wrap(spacing: 10, runSpacing: 10, children: [
            FinanceMetric(title: 'إجمالي الإضافات', value: plus, icon: Icons.trending_up),
            FinanceMetric(title: 'إجمالي الخصومات', value: minus, icon: Icons.trending_down),
            FinanceMetric(title: 'صافي الحركة', value: plus - minus, icon: Icons.account_balance),
          ]),
          const SizedBox(height: 20),
          Text('أحدث الحركات (' + rows.length.toString() + ')',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
          const SizedBox(height: 8),
          if (rows.isEmpty)
            const Card(child: Padding(
              padding: EdgeInsets.all(18),
              child: Text('لا توجد حركات مالية مسجلة حتى الآن.',
                textAlign: TextAlign.center),
            )),
          ...rows.take(50).map((row) {
            final points = (row['points'] as num?)?.toDouble() ?? 0;
            final positive = points >= 0;
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: positive
                      ? const Color(0xFFEAF7EF) : const Color(0xFFFFF0ED),
                  child: Icon(
                    positive ? Icons.add_rounded : Icons.remove_rounded,
                    color: positive ? const Color(0xFF168A4A) : const Color(0xFFB42318),
                  ),
                ),
                title: Text(_transactionTypeLabel(row['transaction_type']?.toString()),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  (row['description']?.toString().trim().isNotEmpty ?? false)
                      ? row['description'].toString()
                      : _formatAdminDate(row['created_at']),
                  maxLines: 2, overflow: TextOverflow.ellipsis),
                trailing: Text(
                  (positive ? '+' : '') + points.toStringAsFixed(0),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: positive ? const Color(0xFF168A4A) : const Color(0xFFB42318),
                  ),
                ),
              ),
            );
          }),
        ],
      );
    },
  );
}

String _transactionTypeLabel(String? type) {
  const labels = {
    'task_reward': 'مكافأة مهمة',
    'referral_reward': 'مكافأة إحالة',
    'daily_reward': 'مكافأة يومية',
    'topup_reserve': 'حجز رصيد للتعبئة',
    'topup_refund': 'إرجاع رصيد التعبئة',
    'topup_completed': 'إتمام طلب التعبئة',
    'admin_adjustment': 'تسوية إدارية',
    'offerwall_reward': 'مكافأة Offerwall',
    'tplayad_reward': 'مكافأة TPlayAd',
    'cpx_research_reward': 'مكافأة CPX Research',
    'cpa_lead_reward': 'مكافأة CPAlead',
    'store_redemption': 'استبدال من المتجر',
    'store_refund': 'إرجاع من المتجر',
  };
  if (type == null || type.isEmpty) return 'حركة مالية';
  return labels[type] ?? type.replaceAll('_', ' ');
}

class FinanceMetric extends StatelessWidget {
  const FinanceMetric({super.key,required this.title,required this.value,required this.icon});
  final String title; final double value; final IconData icon;
  @override
  Widget build(BuildContext context)=>SizedBox(width:(MediaQuery.sizeOf(context).width-42)/2,
    child:Card(elevation:0,child:Padding(padding:const EdgeInsets.all(14),child:Column(
      crossAxisAlignment:CrossAxisAlignment.start,children:[
        Icon(icon,color:const Color(0xFF4F7CFF)),const SizedBox(height:8),Text(title),
        Text(value.toStringAsFixed(0),style:const TextStyle(fontSize:21,fontWeight:FontWeight.bold)),
      ]))));
}

class ErrorPanel extends StatelessWidget {
  const ErrorPanel({super.key,required this.title,required this.error,required this.onRetry});
  final String title,error; final VoidCallback onRetry;
  @override
  Widget build(BuildContext context)=>Center(child:Padding(padding:const EdgeInsets.all(22),
    child:Column(mainAxisSize:MainAxisSize.min,children:[
      const Icon(Icons.lock_outline,size:42,color:Color(0xFFB54708)),
      Text(title,textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:18)),
      const SizedBox(height:8),Text(error,textAlign:TextAlign.center),
      OutlinedButton.icon(onPressed:onRetry,icon:const Icon(Icons.refresh),label:const Text('إعادة المحاولة')),
    ])));
}

class StaticAdminPage extends StatelessWidget {
  const StaticAdminPage({super.key,required this.section,required this.role});
  final AdminSection section; final String role;
  @override
  Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(18),children:[
    Icon(section.icon,size:44,color:const Color(0xFF4F7CFF)),const SizedBox(height:12),
    Text(section.title,textAlign:TextAlign.center,style:const TextStyle(fontSize:22,fontWeight:FontWeight.bold)),
    const Card(child:Padding(padding:EdgeInsets.all(16),child:Text(
      'تُدار إعدادات التطبيق الحساسة من خلال الخادم. لا توجد إعدادات إضافية مفعّلة هنا حالياً.',textAlign:TextAlign.center))),
    Card(child:ListTile(leading:const Icon(Icons.verified_user_outlined),title:const Text('حساب المشرف'),subtitle:Text('الدور الحالي: $role'))),
  ]);
}


String _displayAdminValue(String key, dynamic value) {
  if (value == null) return '—';
  if (key == 'task_config' && value is Map) {
    const labels = {
      'tasks': 'إكمال مهام',
      'referrals': 'إحالة أصدقاء',
      'friend_tasks': 'إنجازات الأصدقاء',
      'daily': 'مهمة دورية',
      'manual': 'إثبات يدوي',
    };
    final type = labels[value['condition_type']] ?? value['condition_type']?.toString() ?? '—';
    final threshold = value['threshold'];
    final friends = value['friend_count'];
    return [type, if (threshold != null && threshold != 0) 'العدد: $threshold', if (friends != null && friends != 0) 'الأصدقاء: $friends'].join(' • ');
  }
  if (key == 'reward_tiers' && value is List) {
    return value.map((tier) => 'عند ${tier['threshold']}: ${tier['points']} نقطة').join('، ');
  }
  if (key.endsWith('_at') || key == 'created_at' || key == 'updated_at') {
    return _formatAdminDate(value);
  }
  if (key == 'role' || key == 'actor_role') return _roleLabel(value.toString());
  if (key == 'status' || key == 'processing_status') {
    const statuses = {
      'pending': 'قيد الانتظار',
      'processing': 'قيد المعالجة',
      'completed': 'مكتمل',
      'approved': 'مقبول',
      'rejected': 'مرفوض',
      'active': 'نشط',
      'inactive': 'غير نشط',
      'credited': 'تمت إضافة المكافأة',
      'duplicate': 'عملية مكررة',
      'daily_limit_exceeded': 'تم بلوغ الحد اليومي',
      'unknown_user': 'مستخدم غير معروف',
      'screened_out': 'لم يجتز التأهيل',
      'reversal_pending_review': 'مراجعة استرداد معلقة',
      'failed': 'فشل',
      'cancelled': 'ملغى',
      'canceled': 'ملغى',
    };
    return statuses[value.toString()] ?? value.toString();
  }
  if (value is bool) return value ? 'نعم' : 'لا';
  return value.toString();
}

String _fieldLabel(String k) {
  const labels={
    'id':'المعرّف الداخلي','public_id':'معرّف المستخدم','username':'اسم المستخدم','user_id':'معرّف المستخدم الداخلي','display_name':'اسم العرض','phone':'الهاتف',
    'preferred_language':'اللغة','referral_code':'رمز الإحالة','first_name':'الاسم الأول',
    'last_name':'اسم العائلة','created_at':'تاريخ الإنشاء','updated_at':'آخر تحديث',
    'status':'الحالة','title_ar':'العنوان','description_ar':'الوصف','task_type':'نوع المهمة',
    'reward_points':'المكافأة بالنقاط','task_config':'شروط الإنجاز','reward_tiers':'المكافآت المتدرجة','max_participants':'الحد الأقصى للمشاركين','paused_at':'تاريخ الإيقاف','is_active':'نشط','available_points':'النقاط المتاحة',
    'reserved_points':'النقاط المحجوزة','points':'النقاط','transaction_type':'نوع المعاملة',
    'description':'الوصف','operator':'شركة الاتصالات','phone_number':'رقم الهاتف',
    'amount_mad':'المبلغ بالدرهم','points_reserved':'النقاط المحجوزة','admin_note':'ملاحظة المشرف',
    'processed_at':'تاريخ المعالجة','inviter_id':'صاحب الإحالة','invitee_id':'المستخدم المحال',
    'subject':'الموضوع','message':'الرسالة','admin_reply':'رد الدعم','role':'الصلاحية',
    'offer_name':'اسم العرض','offer_id':'معرّف العرض','transaction_id':'معرّف المعاملة',
    'currency_amount':'قيمة العرض','currency_name':'العملة','payout_usd':'العائد بالدولار',
    'processing_status':'حالة المعالجة','goal_id':'معرّف الهدف','click_id':'معرّف النقرة',
    'reward':'المكافأة','country':'الدولة','actor_user_id':'منفذ العملية','actor_role':'دور المنفذ',
    'action':'العملية','target_type':'نوع العنصر','target_id':'معرّف العنصر','details':'تفاصيل',
    'read_at':'تاريخ القراءة','email':'البريد الإلكتروني','campaign_id':'معرّف الحملة',
    'campaign_name':'اسم الحملة','event_type':'نوع الحدث','amount_usd':'المبلغ بالدولار',
    'amount_local':'المبلغ بالعملة المحلية','app_share_points':'حصة التطبيق بالنقاط',
    'provider_key':'مزود العروض','is_enabled':'حالة الإظهار','updated_by':'آخر من عدّل',
    'last_seen_at':'آخر ظهور','payout_type':'نوع المكافأة','review_period_hours':'مدة المراجعة',
    'conversion':'شرط إتمام العرض','daily_cap':'الحد اليومي','offer_rank':'ترتيب العرض',
  };
  return labels[k]??k;
}


class OfferProviderSettingsPage extends StatefulWidget {
  const OfferProviderSettingsPage({super.key, required this.role});
  final String role;

  @override
  State<OfferProviderSettingsPage> createState() => _OfferProviderSettingsPageState();
}

class _OfferProviderSettingsPageState extends State<OfferProviderSettingsPage> {
  static const providers = <String, String>{
    'offerwall': 'Offerwall',
    'cpx_research': 'CPX Research',
    'cpalead': 'CPAlead',
    'tplayad': 'TPlayAd',
  };
  late Future<List<Map<String, dynamic>>> future;
  final Set<String> saving = {};

  @override
  void initState() {
    super.initState();
    load();
  }

  void load() {
    future = Supabase.instance.client
        .from('offer_provider_settings')
        .select('provider_key,title_ar,is_enabled,updated_at')
        .order('provider_key')
        .then((rows) => List<Map<String, dynamic>>.from(rows));
  }

  Future<void> updateProvider(String key, bool enabled) async {
    if (saving.contains(key)) return;
    setState(() => saving.add(key));
    try {
      await Supabase.instance.client.rpc('admin_update_offer_provider', params: {
        'p_provider_key': key,
        'p_is_enabled': enabled,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(enabled ? 'تم إظهار بطاقة $key.' : 'تم إخفاء بطاقة $key.'),
      ));
      setState(load);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر حفظ الإعداد. تحقق من صلاحيات الحساب والاتصال.')),
        );
      }
    } finally {
      if (mounted) setState(() => saving.remove(key));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!{'owner', 'admin'}.contains(widget.role)) {
      return const Center(child: Text('لا تملك صلاحية تعديل بطاقات العروض.'));
    }
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return ErrorPanel(
            title: 'تعذر تحميل إعدادات بطاقات العروض',
            error: snapshot.error.toString(),
            onRetry: () => setState(load),
          );
        }
        final rows = {for (final row in snapshot.data ?? <Map<String, dynamic>>[])
          row['provider_key'].toString(): row};
        return RefreshIndicator(
          onRefresh: () async => setState(load),
          child: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              const Card(child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'يمكنك إظهار البطاقة أو إخفاؤها من تطبيق Reward. يتغير العرض بعد تحديث صفحة المهام لدى المستخدم.',
                ),
              )),
              ...providers.entries.map((entry) {
                final row = rows[entry.key];
                final enabled = row?['is_enabled'] == true;
                final busy = saving.contains(entry.key);
                return Card(
                  child: SwitchListTile(
                    value: enabled,
                    onChanged: row == null || busy
                        ? null
                        : (value) => updateProvider(entry.key, value),
                    secondary: busy
                        ? const SizedBox(width: 22, height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : Icon(enabled ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    title: Text(entry.value, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(enabled ? 'ظاهرة للمستخدمين' : 'مخفية عن المستخدمين'),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}


class RiskCenterPage extends StatelessWidget {
  const RiskCenterPage({super.key});

  Future<Map<String, dynamic>> _load() async {
    final value = await Supabase.instance.client.rpc('admin_risk_signals');
    return Map<String, dynamic>.from(value as Map);
  }

  String _date(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return 'وقت غير متاح';
    final local = date.toLocal();
    return '${local.year}/${local.month.toString().padLeft(2, '0')}/${local.day.toString().padLeft(2, '0')}  ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _load(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('تعذر تحميل مؤشرات المخاطر. تأكد من صلاحية owner أو admin.\n${snapshot.error}',
              textAlign: TextAlign.center),
          ));
        }
        final data = snapshot.data ?? {};
        final items = List<Map<String, dynamic>>.from(data['items'] as List? ?? const []);
        final total = data['total'] ?? items.length;
        return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF17243A), Color(0xFF304B70)],
                    begin: Alignment.topRight, end: Alignment.bottomLeft),
                  borderRadius: BorderRadius.circular(20)),
                child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.shield_moon_outlined, color: Color(0xFFE7C77A), size: 30),
                  SizedBox(height: 10),
                  Text('مركز مراقبة وحماية Reward',
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  SizedBox(height: 6),
                  Text('مؤشرات تستحق المراجعة البشرية؛ لا يتم حظر أي مستخدم تلقائيًا.',
                    style: TextStyle(color: Colors.white70, height: 1.5)),
                ]),
              ),
              const SizedBox(height: 14),
              Card(
                elevation: 0,
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFFFF1D8),
                    child: Icon(Icons.warning_amber_rounded, color: Color(0xFFB87916))),
                  title: const Text('إشارات تحتاج إلى مراجعة'),
                  subtitle: const Text('آخر 7 أيام • آخر 100 إشارة'),
                  trailing: Text('$total',
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 12),
              if (items.isEmpty)
                const Card(elevation: 0, child: Padding(
                  padding: EdgeInsets.all(22),
                  child: Column(children: [
                    Icon(Icons.verified_user_outlined, size: 38, color: Color(0xFF16856A)),
                    SizedBox(height: 8),
                    Text('لا توجد إشارات مطابقة حاليًا',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                    SizedBox(height: 4),
                    Text('هذا لا يثبت خلو جميع الحسابات من المخاطر.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54)),
                  ]),
                ))
              else
                ...items.map((item) {
                  final userId = item['user_id']?.toString() ?? 'غير معروف';
                  final shortId = userId.length > 12 ? userId.substring(0, 8) : userId;
                  final status = item['processing_status']?.toString() ?? 'غير محدد';
                  final points = item['points']?.toString() ?? '—';
                  return Card(
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          const Icon(Icons.flag_outlined, color: Color(0xFFB87916)),
                          const SizedBox(width: 8),
                          Expanded(child: Text(item['reason']?.toString() ?? 'إشارة للمراجعة',
                            style: const TextStyle(fontWeight: FontWeight.bold))),
                          Text(item['provider']?.toString() ?? '',
                            style: const TextStyle(color: Color(0xFF52627A), fontSize: 12)),
                        ]),
                        const SizedBox(height: 9),
                        Text('المستخدم: $shortId'),
                        Text('الحالة: $status  •  النقاط: $points'),
                        Text('الوقت: ${_date(item['created_at'])}',
                          style: const TextStyle(color: Colors.black54, fontSize: 12)),
                        if (item['recent_count'] != null)
                          Text('عدد العمليات في النافذة الزمنية: ${item['recent_count']}',
                            style: const TextStyle(color: Colors.black54, fontSize: 12)),
                      ]),
                    ),
                  );
                }),
              const SizedBox(height: 10),
              const Text('قد تكون بعض الإشارات نشاطًا مشروعًا. راجع تفاصيل الحساب وسجل عملياته قبل اتخاذ أي إجراء.',
                style: TextStyle(color: Colors.black54, fontSize: 12, height: 1.5)),
            ],
          );
      },
    );
  }
}
 + _n({'v': value}, 'v').toStringAsFixed(4);

  Widget _heading(String title, {String? subtitle}) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 9),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
      if (subtitle != null) ...[
        const SizedBox(height: 3),
        Text(subtitle, style: const TextStyle(color: _muted, fontSize: 11, height: 1.35)),
      ],
    ]),
  );

  Widget _metric(String title, dynamic value, IconData icon, Color accent, {String suffix = ''}) =>
    Container(
      width: (MediaQuery.sizeOf(context).width - 46) / 2,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF34445B))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: accent, size: 20), const SizedBox(height: 8),
        Text('${_count(value)}$suffix', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
          maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 3),
        Text(title, style: const TextStyle(color: _muted, fontSize: 11, height: 1.3)),
      ]),
    );

  Widget _providerValue(String label, num value) => Row(mainAxisSize: MainAxisSize.min, children: [
    Text('$label: ', style: const TextStyle(color: _muted, fontSize: 10)),
    Text(_count(value), style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
  ]);

  Widget _providerCard(Map<String, dynamic> row) => Container(
    margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(13),
      border: Border.all(color: const Color(0xFF34445B))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Icon(Icons.hub_outlined, color: _blue, size: 19), const SizedBox(width: 8),
        Expanded(child: Text(row['provider']?.toString() ?? 'مزود',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))),
        Text(_usd(row['gross_usd']), style: const TextStyle(color: _green, fontWeight: FontWeight.w800)),
      ]),
      const SizedBox(height: 10),
      Wrap(spacing: 16, runSpacing: 7, children: [
        _providerValue('الأحداث', _n(row, 'events')),
        _providerValue('المكتمل', _n(row, 'completed')),
        _providerValue('المرفوض', _n(row, 'rejected')),
        _providerValue('نقاط المستخدم', _n(row, 'user_points')),
        _providerValue('حصة التطبيق بالنقاط', _n(row, 'app_share_points')),
      ]),
    ]),
  );

  Widget _dailyChart(List<dynamic> raw) {
    final rows = raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    final visible = rows.length > 14 ? rows.sublist(rows.length - 14) : rows;
    if (visible.isEmpty) return Container(height: 130, alignment: Alignment.center,
      decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(14)),
      child: const Text('لا توجد إيرادات مكتملة في هذه الفترة', style: TextStyle(color: _muted)));
    final values = visible.map((e) => _n(e, 'gross_usd').toDouble()).toList();
    final labels = visible.map((e) {
      final date = DateTime.tryParse(e['day']?.toString() ?? '');
      if (date == null) return '';
      return '${date.month}/${date.day}';
    }).toList();
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF34445B))),
      child: Column(children: [
        SizedBox(height: 138, width: double.infinity,
          child: LayoutBuilder(builder: (context, constraints) => CustomPaint(
            size: Size(constraints.maxWidth, 138),
            painter: _AnalyticsBarsPainter(values: values, color: _blue),
          ))),
        const SizedBox(height: 5),
        Row(children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(child: Text(labels[i], textAlign: TextAlign.center, maxLines: 1,
              overflow: TextOverflow.clip, style: const TextStyle(color: _muted, fontSize: 8))),
        ]),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Container(
    color: _background,
    child: FutureBuilder<Map<String, dynamic>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return Center(child: Padding(padding: const EdgeInsets.all(22),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.query_stats_outlined, color: _yellow, size: 42),
            const SizedBox(height: 10),
            const Text('تعذر تحميل مركز الإحصائيات', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17)),
            const SizedBox(height: 6),
            const Text('تحقق من الاتصال وصلاحيات الحساب ثم أعد المحاولة.', textAlign: TextAlign.center, style: TextStyle(color: _muted)),
            const SizedBox(height: 12),
            FilledButton.icon(onPressed: _reload, icon: const Icon(Icons.refresh), label: const Text('إعادة المحاولة')),
          ]),
        ));
        final data = snapshot.data ?? <String, dynamic>{};
        final users = data['users'] is Map ? data['users'] : <String, dynamic>{};
        final finance = data['finance'] is Map ? data['finance'] : <String, dynamic>{};
        final tasks = data['tasks'] is Map ? data['tasks'] : <String, dynamic>{};
        final referrals = data['referrals'] is Map ? data['referrals'] : <String, dynamic>{};
        final store = data['store'] is Map ? data['store'] : <String, dynamic>{};
        final topups = data['topups'] is Map ? data['topups'] : <String, dynamic>{};
        final providers = data['providers'] is List ? data['providers'] as List : <dynamic>[];
        final daily = data['daily'] is List ? data['daily'] as List : <dynamic>[];

        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: ListView(padding: const EdgeInsets.fromLTRB(14, 12, 14, 26), children: [
            Row(children: [
              const Expanded(child: Text('مركز الإحصائيات', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900))),
              IconButton(onPressed: _reload, icon: const Icon(Icons.refresh, color: _blue), tooltip: 'تحديث الإحصائيات'),
            ]),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF34445B))),
              child: Row(children: [
                const Icon(Icons.calendar_month_outlined, color: _blue, size: 19), const SizedBox(width: 9),
                Expanded(child: DropdownButtonHideUnderline(child: DropdownButton<String>(
                  value: _range, isExpanded: true, dropdownColor: _panel,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  items: const [
                    DropdownMenuItem(value: 'today', child: Text('اليوم')),
                    DropdownMenuItem(value: 'yesterday', child: Text('أمس')),
                    DropdownMenuItem(value: '7d', child: Text('آخر 7 أيام')),
                    DropdownMenuItem(value: '30d', child: Text('آخر 30 يوماً')),
                    DropdownMenuItem(value: 'month', child: Text('هذا الشهر')),
                    DropdownMenuItem(value: 'lastMonth', child: Text('الشهر الماضي')),
                    DropdownMenuItem(value: 'year', child: Text('هذه السنة')),
                    DropdownMenuItem(value: 'custom', child: Text('فترة مخصصة')),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    if (value == 'custom') { _pickRange(); }
                    else { setState(() { _range = value; _future = _fetch(); }); }
                  },
                ))),
                if (_range == 'custom') IconButton(onPressed: _pickRange,
                  icon: const Icon(Icons.edit_calendar, color: _blue)),
              ]),
            ),
            if (_range == 'custom' && _customRange != null)
              Padding(padding: const EdgeInsets.only(top: 6),
                child: Text('${_customRange!.start.year}/${_customRange!.start.month}/${_customRange!.start.day} — ${_customRange!.end.year}/${_customRange!.end.month}/${_customRange!.end.day}',
                  style: const TextStyle(color: _muted, fontSize: 11))),
            _heading('نظرة عامة على المستخدمين'),
            Wrap(spacing: 10, runSpacing: 10, children: [
              _metric('إجمالي المستخدمين', _n(users, 'total'), Icons.people_outline, _blue),
              _metric('مستخدمون جدد في الفترة', _n(users, 'new'), Icons.person_add_alt, _green),
              _metric('نشطون خلال الفترة', _n(users, 'active_period'), Icons.bolt_outlined, _yellow),
              _metric('النشطون يومياً عند نهاية الفترة', _n(users, 'dau_at_end'), Icons.today_outlined, _purple),
              _metric('النشطون خلال 30 يوماً', _n(users, 'mau_at_end'), Icons.calendar_view_month, _blue),
              _metric('غير نشطين لأكثر من 30 يوماً', _n(users, 'inactive_30d'), Icons.person_off_outlined, _yellow),
              _metric('حسابات موثقة', _n(users, 'verified'), Icons.verified_user_outlined, _green),
              _metric('طلبات توثيق معلقة', _n(users, 'verification_pending'), Icons.pending_actions, _yellow),
            ]),
            _heading('الملخص المالي', subtitle: 'الإيرادات بالدولار تُحتسب من أحداث المزودين المكتملة فقط، مع استبعاد أحداث الاختبار. حصة التطبيق تُجمع من المزودين الذين يسجلونها؛ TPlayAd لا يحفظ هذا الحقل منفصلاً.'),
            Wrap(spacing: 10, runSpacing: 10, children: [
              _metric('إيرادات المزودين المكتملة', _n(finance, 'gross_usd'), Icons.attach_money, _green, suffix: ' \
  const FinanceReportPage({super.key});
  @override
  State<FinanceReportPage> createState() => _FinanceReportPageState();
}

class _FinanceReportPageState extends State<FinanceReportPage> {
  late Future<List<Map<String, dynamic>>> future;

  @override
  void initState() {
    super.initState();
    load();
  }

  void load() {
    future = Supabase.instance.client
        .from('wallet_transactions')
        .select('points,transaction_type,description,created_at')
        .order('created_at', ascending: false)
        .limit(500)
        .then((rows) => List<Map<String, dynamic>>.from(rows));
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String, dynamic>>>(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.hasError) {
        return ErrorPanel(
          title: 'تعذر تحميل التقرير المالي',
          error: 'تحقق من الاتصال والصلاحيات ثم أعد المحاولة.',
          onRetry: () => setState(load),
        );
      }
      final rows = snapshot.data ?? [];
      double plus = 0, minus = 0;
      for (final row in rows) {
        final points = (row['points'] as num?)?.toDouble() ?? 0;
        if (points >= 0) { plus += points; } else { minus += points.abs(); }
      }
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('الملخص المالي',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 5),
          const Text(
            'ملخص حركات النقاط المسجلة. يعرض آخر 500 حركة فقط، ولا يُعد كشفاً محاسبياً كاملاً.',
            style: TextStyle(color: Color(0xFF68758A), height: 1.4)),
          const SizedBox(height: 14),
          Wrap(spacing: 10, runSpacing: 10, children: [
            FinanceMetric(title: 'إجمالي الإضافات', value: plus, icon: Icons.trending_up),
            FinanceMetric(title: 'إجمالي الخصومات', value: minus, icon: Icons.trending_down),
            FinanceMetric(title: 'صافي الحركة', value: plus - minus, icon: Icons.account_balance),
          ]),
          const SizedBox(height: 20),
          Text('أحدث الحركات (' + rows.length.toString() + ')',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
          const SizedBox(height: 8),
          if (rows.isEmpty)
            const Card(child: Padding(
              padding: EdgeInsets.all(18),
              child: Text('لا توجد حركات مالية مسجلة حتى الآن.',
                textAlign: TextAlign.center),
            )),
          ...rows.take(50).map((row) {
            final points = (row['points'] as num?)?.toDouble() ?? 0;
            final positive = points >= 0;
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: positive
                      ? const Color(0xFFEAF7EF) : const Color(0xFFFFF0ED),
                  child: Icon(
                    positive ? Icons.add_rounded : Icons.remove_rounded,
                    color: positive ? const Color(0xFF168A4A) : const Color(0xFFB42318),
                  ),
                ),
                title: Text(_transactionTypeLabel(row['transaction_type']?.toString()),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  (row['description']?.toString().trim().isNotEmpty ?? false)
                      ? row['description'].toString()
                      : _formatAdminDate(row['created_at']),
                  maxLines: 2, overflow: TextOverflow.ellipsis),
                trailing: Text(
                  (positive ? '+' : '') + points.toStringAsFixed(0),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: positive ? const Color(0xFF168A4A) : const Color(0xFFB42318),
                  ),
                ),
              ),
            );
          }),
        ],
      );
    },
  );
}

String _transactionTypeLabel(String? type) {
  const labels = {
    'task_reward': 'مكافأة مهمة',
    'referral_reward': 'مكافأة إحالة',
    'daily_reward': 'مكافأة يومية',
    'topup_reserve': 'حجز رصيد للتعبئة',
    'topup_refund': 'إرجاع رصيد التعبئة',
    'topup_completed': 'إتمام طلب التعبئة',
    'admin_adjustment': 'تسوية إدارية',
    'offerwall_reward': 'مكافأة Offerwall',
    'tplayad_reward': 'مكافأة TPlayAd',
    'cpx_research_reward': 'مكافأة CPX Research',
    'cpa_lead_reward': 'مكافأة CPAlead',
    'store_redemption': 'استبدال من المتجر',
    'store_refund': 'إرجاع من المتجر',
  };
  if (type == null || type.isEmpty) return 'حركة مالية';
  return labels[type] ?? type.replaceAll('_', ' ');
}

class FinanceMetric extends StatelessWidget {
  const FinanceMetric({super.key,required this.title,required this.value,required this.icon});
  final String title; final double value; final IconData icon;
  @override
  Widget build(BuildContext context)=>SizedBox(width:(MediaQuery.sizeOf(context).width-42)/2,
    child:Card(elevation:0,child:Padding(padding:const EdgeInsets.all(14),child:Column(
      crossAxisAlignment:CrossAxisAlignment.start,children:[
        Icon(icon,color:const Color(0xFF4F7CFF)),const SizedBox(height:8),Text(title),
        Text(value.toStringAsFixed(0),style:const TextStyle(fontSize:21,fontWeight:FontWeight.bold)),
      ]))));
}

class ErrorPanel extends StatelessWidget {
  const ErrorPanel({super.key,required this.title,required this.error,required this.onRetry});
  final String title,error; final VoidCallback onRetry;
  @override
  Widget build(BuildContext context)=>Center(child:Padding(padding:const EdgeInsets.all(22),
    child:Column(mainAxisSize:MainAxisSize.min,children:[
      const Icon(Icons.lock_outline,size:42,color:Color(0xFFB54708)),
      Text(title,textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:18)),
      const SizedBox(height:8),Text(error,textAlign:TextAlign.center),
      OutlinedButton.icon(onPressed:onRetry,icon:const Icon(Icons.refresh),label:const Text('إعادة المحاولة')),
    ])));
}

class StaticAdminPage extends StatelessWidget {
  const StaticAdminPage({super.key,required this.section,required this.role});
  final AdminSection section; final String role;
  @override
  Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(18),children:[
    Icon(section.icon,size:44,color:const Color(0xFF4F7CFF)),const SizedBox(height:12),
    Text(section.title,textAlign:TextAlign.center,style:const TextStyle(fontSize:22,fontWeight:FontWeight.bold)),
    const Card(child:Padding(padding:EdgeInsets.all(16),child:Text(
      'تُدار إعدادات التطبيق الحساسة من خلال الخادم. لا توجد إعدادات إضافية مفعّلة هنا حالياً.',textAlign:TextAlign.center))),
    Card(child:ListTile(leading:const Icon(Icons.verified_user_outlined),title:const Text('حساب المشرف'),subtitle:Text('الدور الحالي: $role'))),
  ]);
}


String _displayAdminValue(String key, dynamic value) {
  if (value == null) return '—';
  if (key == 'task_config' && value is Map) {
    const labels = {
      'tasks': 'إكمال مهام',
      'referrals': 'إحالة أصدقاء',
      'friend_tasks': 'إنجازات الأصدقاء',
      'daily': 'مهمة دورية',
      'manual': 'إثبات يدوي',
    };
    final type = labels[value['condition_type']] ?? value['condition_type']?.toString() ?? '—';
    final threshold = value['threshold'];
    final friends = value['friend_count'];
    return [type, if (threshold != null && threshold != 0) 'العدد: $threshold', if (friends != null && friends != 0) 'الأصدقاء: $friends'].join(' • ');
  }
  if (key == 'reward_tiers' && value is List) {
    return value.map((tier) => 'عند ${tier['threshold']}: ${tier['points']} نقطة').join('، ');
  }
  if (key.endsWith('_at') || key == 'created_at' || key == 'updated_at') {
    return _formatAdminDate(value);
  }
  if (key == 'role' || key == 'actor_role') return _roleLabel(value.toString());
  if (key == 'status' || key == 'processing_status') {
    const statuses = {
      'pending': 'قيد الانتظار',
      'processing': 'قيد المعالجة',
      'completed': 'مكتمل',
      'approved': 'مقبول',
      'rejected': 'مرفوض',
      'active': 'نشط',
      'inactive': 'غير نشط',
      'credited': 'تمت إضافة المكافأة',
      'duplicate': 'عملية مكررة',
      'daily_limit_exceeded': 'تم بلوغ الحد اليومي',
      'unknown_user': 'مستخدم غير معروف',
      'screened_out': 'لم يجتز التأهيل',
      'reversal_pending_review': 'مراجعة استرداد معلقة',
      'failed': 'فشل',
      'cancelled': 'ملغى',
      'canceled': 'ملغى',
    };
    return statuses[value.toString()] ?? value.toString();
  }
  if (value is bool) return value ? 'نعم' : 'لا';
  return value.toString();
}

String _fieldLabel(String k) {
  const labels={
    'id':'المعرّف الداخلي','public_id':'معرّف المستخدم','username':'اسم المستخدم','user_id':'معرّف المستخدم الداخلي','display_name':'اسم العرض','phone':'الهاتف',
    'preferred_language':'اللغة','referral_code':'رمز الإحالة','first_name':'الاسم الأول',
    'last_name':'اسم العائلة','created_at':'تاريخ الإنشاء','updated_at':'آخر تحديث',
    'status':'الحالة','title_ar':'العنوان','description_ar':'الوصف','task_type':'نوع المهمة',
    'reward_points':'المكافأة بالنقاط','task_config':'شروط الإنجاز','reward_tiers':'المكافآت المتدرجة','max_participants':'الحد الأقصى للمشاركين','paused_at':'تاريخ الإيقاف','is_active':'نشط','available_points':'النقاط المتاحة',
    'reserved_points':'النقاط المحجوزة','points':'النقاط','transaction_type':'نوع المعاملة',
    'description':'الوصف','operator':'شركة الاتصالات','phone_number':'رقم الهاتف',
    'amount_mad':'المبلغ بالدرهم','points_reserved':'النقاط المحجوزة','admin_note':'ملاحظة المشرف',
    'processed_at':'تاريخ المعالجة','inviter_id':'صاحب الإحالة','invitee_id':'المستخدم المحال',
    'subject':'الموضوع','message':'الرسالة','admin_reply':'رد الدعم','role':'الصلاحية',
    'offer_name':'اسم العرض','offer_id':'معرّف العرض','transaction_id':'معرّف المعاملة',
    'currency_amount':'قيمة العرض','currency_name':'العملة','payout_usd':'العائد بالدولار',
    'processing_status':'حالة المعالجة','goal_id':'معرّف الهدف','click_id':'معرّف النقرة',
    'reward':'المكافأة','country':'الدولة','actor_user_id':'منفذ العملية','actor_role':'دور المنفذ',
    'action':'العملية','target_type':'نوع العنصر','target_id':'معرّف العنصر','details':'تفاصيل',
    'read_at':'تاريخ القراءة','email':'البريد الإلكتروني','campaign_id':'معرّف الحملة',
    'campaign_name':'اسم الحملة','event_type':'نوع الحدث','amount_usd':'المبلغ بالدولار',
    'amount_local':'المبلغ بالعملة المحلية','app_share_points':'حصة التطبيق بالنقاط',
    'provider_key':'مزود العروض','is_enabled':'حالة الإظهار','updated_by':'آخر من عدّل',
    'last_seen_at':'آخر ظهور','payout_type':'نوع المكافأة','review_period_hours':'مدة المراجعة',
    'conversion':'شرط إتمام العرض','daily_cap':'الحد اليومي','offer_rank':'ترتيب العرض',
  };
  return labels[k]??k;
}


class OfferProviderSettingsPage extends StatefulWidget {
  const OfferProviderSettingsPage({super.key, required this.role});
  final String role;

  @override
  State<OfferProviderSettingsPage> createState() => _OfferProviderSettingsPageState();
}

class _OfferProviderSettingsPageState extends State<OfferProviderSettingsPage> {
  static const providers = <String, String>{
    'offerwall': 'Offerwall',
    'cpx_research': 'CPX Research',
    'cpalead': 'CPAlead',
    'tplayad': 'TPlayAd',
  };
  late Future<List<Map<String, dynamic>>> future;
  final Set<String> saving = {};

  @override
  void initState() {
    super.initState();
    load();
  }

  void load() {
    future = Supabase.instance.client
        .from('offer_provider_settings')
        .select('provider_key,title_ar,is_enabled,updated_at')
        .order('provider_key')
        .then((rows) => List<Map<String, dynamic>>.from(rows));
  }

  Future<void> updateProvider(String key, bool enabled) async {
    if (saving.contains(key)) return;
    setState(() => saving.add(key));
    try {
      await Supabase.instance.client.rpc('admin_update_offer_provider', params: {
        'p_provider_key': key,
        'p_is_enabled': enabled,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(enabled ? 'تم إظهار بطاقة $key.' : 'تم إخفاء بطاقة $key.'),
      ));
      setState(load);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر حفظ الإعداد. تحقق من صلاحيات الحساب والاتصال.')),
        );
      }
    } finally {
      if (mounted) setState(() => saving.remove(key));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!{'owner', 'admin'}.contains(widget.role)) {
      return const Center(child: Text('لا تملك صلاحية تعديل بطاقات العروض.'));
    }
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return ErrorPanel(
            title: 'تعذر تحميل إعدادات بطاقات العروض',
            error: snapshot.error.toString(),
            onRetry: () => setState(load),
          );
        }
        final rows = {for (final row in snapshot.data ?? <Map<String, dynamic>>[])
          row['provider_key'].toString(): row};
        return RefreshIndicator(
          onRefresh: () async => setState(load),
          child: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              const Card(child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'يمكنك إظهار البطاقة أو إخفاؤها من تطبيق Reward. يتغير العرض بعد تحديث صفحة المهام لدى المستخدم.',
                ),
              )),
              ...providers.entries.map((entry) {
                final row = rows[entry.key];
                final enabled = row?['is_enabled'] == true;
                final busy = saving.contains(entry.key);
                return Card(
                  child: SwitchListTile(
                    value: enabled,
                    onChanged: row == null || busy
                        ? null
                        : (value) => updateProvider(entry.key, value),
                    secondary: busy
                        ? const SizedBox(width: 22, height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : Icon(enabled ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    title: Text(entry.value, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(enabled ? 'ظاهرة للمستخدمين' : 'مخفية عن المستخدمين'),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}


class RiskCenterPage extends StatelessWidget {
  const RiskCenterPage({super.key});

  Future<Map<String, dynamic>> _load() async {
    final value = await Supabase.instance.client.rpc('admin_risk_signals');
    return Map<String, dynamic>.from(value as Map);
  }

  String _date(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return 'وقت غير متاح';
    final local = date.toLocal();
    return '${local.year}/${local.month.toString().padLeft(2, '0')}/${local.day.toString().padLeft(2, '0')}  ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _load(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('تعذر تحميل مؤشرات المخاطر. تأكد من صلاحية owner أو admin.\n${snapshot.error}',
              textAlign: TextAlign.center),
          ));
        }
        final data = snapshot.data ?? {};
        final items = List<Map<String, dynamic>>.from(data['items'] as List? ?? const []);
        final total = data['total'] ?? items.length;
        return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF17243A), Color(0xFF304B70)],
                    begin: Alignment.topRight, end: Alignment.bottomLeft),
                  borderRadius: BorderRadius.circular(20)),
                child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.shield_moon_outlined, color: Color(0xFFE7C77A), size: 30),
                  SizedBox(height: 10),
                  Text('مركز مراقبة وحماية Reward',
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  SizedBox(height: 6),
                  Text('مؤشرات تستحق المراجعة البشرية؛ لا يتم حظر أي مستخدم تلقائيًا.',
                    style: TextStyle(color: Colors.white70, height: 1.5)),
                ]),
              ),
              const SizedBox(height: 14),
              Card(
                elevation: 0,
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFFFF1D8),
                    child: Icon(Icons.warning_amber_rounded, color: Color(0xFFB87916))),
                  title: const Text('إشارات تحتاج إلى مراجعة'),
                  subtitle: const Text('آخر 7 أيام • آخر 100 إشارة'),
                  trailing: Text('$total',
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 12),
              if (items.isEmpty)
                const Card(elevation: 0, child: Padding(
                  padding: EdgeInsets.all(22),
                  child: Column(children: [
                    Icon(Icons.verified_user_outlined, size: 38, color: Color(0xFF16856A)),
                    SizedBox(height: 8),
                    Text('لا توجد إشارات مطابقة حاليًا',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                    SizedBox(height: 4),
                    Text('هذا لا يثبت خلو جميع الحسابات من المخاطر.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54)),
                  ]),
                ))
              else
                ...items.map((item) {
                  final userId = item['user_id']?.toString() ?? 'غير معروف';
                  final shortId = userId.length > 12 ? userId.substring(0, 8) : userId;
                  final status = item['processing_status']?.toString() ?? 'غير محدد';
                  final points = item['points']?.toString() ?? '—';
                  return Card(
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          const Icon(Icons.flag_outlined, color: Color(0xFFB87916)),
                          const SizedBox(width: 8),
                          Expanded(child: Text(item['reason']?.toString() ?? 'إشارة للمراجعة',
                            style: const TextStyle(fontWeight: FontWeight.bold))),
                          Text(item['provider']?.toString() ?? '',
                            style: const TextStyle(color: Color(0xFF52627A), fontSize: 12)),
                        ]),
                        const SizedBox(height: 9),
                        Text('المستخدم: $shortId'),
                        Text('الحالة: $status  •  النقاط: $points'),
                        Text('الوقت: ${_date(item['created_at'])}',
                          style: const TextStyle(color: Colors.black54, fontSize: 12)),
                        if (item['recent_count'] != null)
                          Text('عدد العمليات في النافذة الزمنية: ${item['recent_count']}',
                            style: const TextStyle(color: Colors.black54, fontSize: 12)),
                      ]),
                    ),
                  );
                }),
              const SizedBox(height: 10),
              const Text('قد تكون بعض الإشارات نشاطًا مشروعًا. راجع تفاصيل الحساب وسجل عملياته قبل اتخاذ أي إجراء.',
                style: TextStyle(color: Colors.black54, fontSize: 12, height: 1.5)),
            ],
          );
      },
    );
  }
}
),
              _metric('نقاط مكافآت المستخدمين المسجلة', _n(finance, 'user_reward_points'), Icons.card_giftcard, _blue),
              _metric('حصة التطبيق بالنقاط المسجلة', _n(finance, 'app_share_points_recorded'), Icons.account_balance, _purple),
              _metric('النقاط المتاحة في المحافظ', _n(finance, 'wallet_available_points'), Icons.account_balance_wallet_outlined, _green),
              _metric('النقاط المحجوزة في المحافظ', _n(finance, 'wallet_reserved_points'), Icons.lock_clock_outlined, _yellow),
              _metric('متوسط الإيراد لكل مستخدم نشط', _n(finance, 'revenue_per_active_user_usd'), Icons.person_pin_circle_outlined, _blue, suffix: ' \
  const FinanceReportPage({super.key});
  @override
  State<FinanceReportPage> createState() => _FinanceReportPageState();
}

class _FinanceReportPageState extends State<FinanceReportPage> {
  late Future<List<Map<String, dynamic>>> future;

  @override
  void initState() {
    super.initState();
    load();
  }

  void load() {
    future = Supabase.instance.client
        .from('wallet_transactions')
        .select('points,transaction_type,description,created_at')
        .order('created_at', ascending: false)
        .limit(500)
        .then((rows) => List<Map<String, dynamic>>.from(rows));
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String, dynamic>>>(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.hasError) {
        return ErrorPanel(
          title: 'تعذر تحميل التقرير المالي',
          error: 'تحقق من الاتصال والصلاحيات ثم أعد المحاولة.',
          onRetry: () => setState(load),
        );
      }
      final rows = snapshot.data ?? [];
      double plus = 0, minus = 0;
      for (final row in rows) {
        final points = (row['points'] as num?)?.toDouble() ?? 0;
        if (points >= 0) { plus += points; } else { minus += points.abs(); }
      }
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('الملخص المالي',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 5),
          const Text(
            'ملخص حركات النقاط المسجلة. يعرض آخر 500 حركة فقط، ولا يُعد كشفاً محاسبياً كاملاً.',
            style: TextStyle(color: Color(0xFF68758A), height: 1.4)),
          const SizedBox(height: 14),
          Wrap(spacing: 10, runSpacing: 10, children: [
            FinanceMetric(title: 'إجمالي الإضافات', value: plus, icon: Icons.trending_up),
            FinanceMetric(title: 'إجمالي الخصومات', value: minus, icon: Icons.trending_down),
            FinanceMetric(title: 'صافي الحركة', value: plus - minus, icon: Icons.account_balance),
          ]),
          const SizedBox(height: 20),
          Text('أحدث الحركات (' + rows.length.toString() + ')',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
          const SizedBox(height: 8),
          if (rows.isEmpty)
            const Card(child: Padding(
              padding: EdgeInsets.all(18),
              child: Text('لا توجد حركات مالية مسجلة حتى الآن.',
                textAlign: TextAlign.center),
            )),
          ...rows.take(50).map((row) {
            final points = (row['points'] as num?)?.toDouble() ?? 0;
            final positive = points >= 0;
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: positive
                      ? const Color(0xFFEAF7EF) : const Color(0xFFFFF0ED),
                  child: Icon(
                    positive ? Icons.add_rounded : Icons.remove_rounded,
                    color: positive ? const Color(0xFF168A4A) : const Color(0xFFB42318),
                  ),
                ),
                title: Text(_transactionTypeLabel(row['transaction_type']?.toString()),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  (row['description']?.toString().trim().isNotEmpty ?? false)
                      ? row['description'].toString()
                      : _formatAdminDate(row['created_at']),
                  maxLines: 2, overflow: TextOverflow.ellipsis),
                trailing: Text(
                  (positive ? '+' : '') + points.toStringAsFixed(0),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: positive ? const Color(0xFF168A4A) : const Color(0xFFB42318),
                  ),
                ),
              ),
            );
          }),
        ],
      );
    },
  );
}

String _transactionTypeLabel(String? type) {
  const labels = {
    'task_reward': 'مكافأة مهمة',
    'referral_reward': 'مكافأة إحالة',
    'daily_reward': 'مكافأة يومية',
    'topup_reserve': 'حجز رصيد للتعبئة',
    'topup_refund': 'إرجاع رصيد التعبئة',
    'topup_completed': 'إتمام طلب التعبئة',
    'admin_adjustment': 'تسوية إدارية',
    'offerwall_reward': 'مكافأة Offerwall',
    'tplayad_reward': 'مكافأة TPlayAd',
    'cpx_research_reward': 'مكافأة CPX Research',
    'cpa_lead_reward': 'مكافأة CPAlead',
    'store_redemption': 'استبدال من المتجر',
    'store_refund': 'إرجاع من المتجر',
  };
  if (type == null || type.isEmpty) return 'حركة مالية';
  return labels[type] ?? type.replaceAll('_', ' ');
}

class FinanceMetric extends StatelessWidget {
  const FinanceMetric({super.key,required this.title,required this.value,required this.icon});
  final String title; final double value; final IconData icon;
  @override
  Widget build(BuildContext context)=>SizedBox(width:(MediaQuery.sizeOf(context).width-42)/2,
    child:Card(elevation:0,child:Padding(padding:const EdgeInsets.all(14),child:Column(
      crossAxisAlignment:CrossAxisAlignment.start,children:[
        Icon(icon,color:const Color(0xFF4F7CFF)),const SizedBox(height:8),Text(title),
        Text(value.toStringAsFixed(0),style:const TextStyle(fontSize:21,fontWeight:FontWeight.bold)),
      ]))));
}

class ErrorPanel extends StatelessWidget {
  const ErrorPanel({super.key,required this.title,required this.error,required this.onRetry});
  final String title,error; final VoidCallback onRetry;
  @override
  Widget build(BuildContext context)=>Center(child:Padding(padding:const EdgeInsets.all(22),
    child:Column(mainAxisSize:MainAxisSize.min,children:[
      const Icon(Icons.lock_outline,size:42,color:Color(0xFFB54708)),
      Text(title,textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:18)),
      const SizedBox(height:8),Text(error,textAlign:TextAlign.center),
      OutlinedButton.icon(onPressed:onRetry,icon:const Icon(Icons.refresh),label:const Text('إعادة المحاولة')),
    ])));
}

class StaticAdminPage extends StatelessWidget {
  const StaticAdminPage({super.key,required this.section,required this.role});
  final AdminSection section; final String role;
  @override
  Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(18),children:[
    Icon(section.icon,size:44,color:const Color(0xFF4F7CFF)),const SizedBox(height:12),
    Text(section.title,textAlign:TextAlign.center,style:const TextStyle(fontSize:22,fontWeight:FontWeight.bold)),
    const Card(child:Padding(padding:EdgeInsets.all(16),child:Text(
      'تُدار إعدادات التطبيق الحساسة من خلال الخادم. لا توجد إعدادات إضافية مفعّلة هنا حالياً.',textAlign:TextAlign.center))),
    Card(child:ListTile(leading:const Icon(Icons.verified_user_outlined),title:const Text('حساب المشرف'),subtitle:Text('الدور الحالي: $role'))),
  ]);
}


String _displayAdminValue(String key, dynamic value) {
  if (value == null) return '—';
  if (key == 'task_config' && value is Map) {
    const labels = {
      'tasks': 'إكمال مهام',
      'referrals': 'إحالة أصدقاء',
      'friend_tasks': 'إنجازات الأصدقاء',
      'daily': 'مهمة دورية',
      'manual': 'إثبات يدوي',
    };
    final type = labels[value['condition_type']] ?? value['condition_type']?.toString() ?? '—';
    final threshold = value['threshold'];
    final friends = value['friend_count'];
    return [type, if (threshold != null && threshold != 0) 'العدد: $threshold', if (friends != null && friends != 0) 'الأصدقاء: $friends'].join(' • ');
  }
  if (key == 'reward_tiers' && value is List) {
    return value.map((tier) => 'عند ${tier['threshold']}: ${tier['points']} نقطة').join('، ');
  }
  if (key.endsWith('_at') || key == 'created_at' || key == 'updated_at') {
    return _formatAdminDate(value);
  }
  if (key == 'role' || key == 'actor_role') return _roleLabel(value.toString());
  if (key == 'status' || key == 'processing_status') {
    const statuses = {
      'pending': 'قيد الانتظار',
      'processing': 'قيد المعالجة',
      'completed': 'مكتمل',
      'approved': 'مقبول',
      'rejected': 'مرفوض',
      'active': 'نشط',
      'inactive': 'غير نشط',
      'credited': 'تمت إضافة المكافأة',
      'duplicate': 'عملية مكررة',
      'daily_limit_exceeded': 'تم بلوغ الحد اليومي',
      'unknown_user': 'مستخدم غير معروف',
      'screened_out': 'لم يجتز التأهيل',
      'reversal_pending_review': 'مراجعة استرداد معلقة',
      'failed': 'فشل',
      'cancelled': 'ملغى',
      'canceled': 'ملغى',
    };
    return statuses[value.toString()] ?? value.toString();
  }
  if (value is bool) return value ? 'نعم' : 'لا';
  return value.toString();
}

String _fieldLabel(String k) {
  const labels={
    'id':'المعرّف الداخلي','public_id':'معرّف المستخدم','username':'اسم المستخدم','user_id':'معرّف المستخدم الداخلي','display_name':'اسم العرض','phone':'الهاتف',
    'preferred_language':'اللغة','referral_code':'رمز الإحالة','first_name':'الاسم الأول',
    'last_name':'اسم العائلة','created_at':'تاريخ الإنشاء','updated_at':'آخر تحديث',
    'status':'الحالة','title_ar':'العنوان','description_ar':'الوصف','task_type':'نوع المهمة',
    'reward_points':'المكافأة بالنقاط','task_config':'شروط الإنجاز','reward_tiers':'المكافآت المتدرجة','max_participants':'الحد الأقصى للمشاركين','paused_at':'تاريخ الإيقاف','is_active':'نشط','available_points':'النقاط المتاحة',
    'reserved_points':'النقاط المحجوزة','points':'النقاط','transaction_type':'نوع المعاملة',
    'description':'الوصف','operator':'شركة الاتصالات','phone_number':'رقم الهاتف',
    'amount_mad':'المبلغ بالدرهم','points_reserved':'النقاط المحجوزة','admin_note':'ملاحظة المشرف',
    'processed_at':'تاريخ المعالجة','inviter_id':'صاحب الإحالة','invitee_id':'المستخدم المحال',
    'subject':'الموضوع','message':'الرسالة','admin_reply':'رد الدعم','role':'الصلاحية',
    'offer_name':'اسم العرض','offer_id':'معرّف العرض','transaction_id':'معرّف المعاملة',
    'currency_amount':'قيمة العرض','currency_name':'العملة','payout_usd':'العائد بالدولار',
    'processing_status':'حالة المعالجة','goal_id':'معرّف الهدف','click_id':'معرّف النقرة',
    'reward':'المكافأة','country':'الدولة','actor_user_id':'منفذ العملية','actor_role':'دور المنفذ',
    'action':'العملية','target_type':'نوع العنصر','target_id':'معرّف العنصر','details':'تفاصيل',
    'read_at':'تاريخ القراءة','email':'البريد الإلكتروني','campaign_id':'معرّف الحملة',
    'campaign_name':'اسم الحملة','event_type':'نوع الحدث','amount_usd':'المبلغ بالدولار',
    'amount_local':'المبلغ بالعملة المحلية','app_share_points':'حصة التطبيق بالنقاط',
    'provider_key':'مزود العروض','is_enabled':'حالة الإظهار','updated_by':'آخر من عدّل',
    'last_seen_at':'آخر ظهور','payout_type':'نوع المكافأة','review_period_hours':'مدة المراجعة',
    'conversion':'شرط إتمام العرض','daily_cap':'الحد اليومي','offer_rank':'ترتيب العرض',
  };
  return labels[k]??k;
}


class OfferProviderSettingsPage extends StatefulWidget {
  const OfferProviderSettingsPage({super.key, required this.role});
  final String role;

  @override
  State<OfferProviderSettingsPage> createState() => _OfferProviderSettingsPageState();
}

class _OfferProviderSettingsPageState extends State<OfferProviderSettingsPage> {
  static const providers = <String, String>{
    'offerwall': 'Offerwall',
    'cpx_research': 'CPX Research',
    'cpalead': 'CPAlead',
    'tplayad': 'TPlayAd',
  };
  late Future<List<Map<String, dynamic>>> future;
  final Set<String> saving = {};

  @override
  void initState() {
    super.initState();
    load();
  }

  void load() {
    future = Supabase.instance.client
        .from('offer_provider_settings')
        .select('provider_key,title_ar,is_enabled,updated_at')
        .order('provider_key')
        .then((rows) => List<Map<String, dynamic>>.from(rows));
  }

  Future<void> updateProvider(String key, bool enabled) async {
    if (saving.contains(key)) return;
    setState(() => saving.add(key));
    try {
      await Supabase.instance.client.rpc('admin_update_offer_provider', params: {
        'p_provider_key': key,
        'p_is_enabled': enabled,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(enabled ? 'تم إظهار بطاقة $key.' : 'تم إخفاء بطاقة $key.'),
      ));
      setState(load);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر حفظ الإعداد. تحقق من صلاحيات الحساب والاتصال.')),
        );
      }
    } finally {
      if (mounted) setState(() => saving.remove(key));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!{'owner', 'admin'}.contains(widget.role)) {
      return const Center(child: Text('لا تملك صلاحية تعديل بطاقات العروض.'));
    }
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return ErrorPanel(
            title: 'تعذر تحميل إعدادات بطاقات العروض',
            error: snapshot.error.toString(),
            onRetry: () => setState(load),
          );
        }
        final rows = {for (final row in snapshot.data ?? <Map<String, dynamic>>[])
          row['provider_key'].toString(): row};
        return RefreshIndicator(
          onRefresh: () async => setState(load),
          child: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              const Card(child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'يمكنك إظهار البطاقة أو إخفاؤها من تطبيق Reward. يتغير العرض بعد تحديث صفحة المهام لدى المستخدم.',
                ),
              )),
              ...providers.entries.map((entry) {
                final row = rows[entry.key];
                final enabled = row?['is_enabled'] == true;
                final busy = saving.contains(entry.key);
                return Card(
                  child: SwitchListTile(
                    value: enabled,
                    onChanged: row == null || busy
                        ? null
                        : (value) => updateProvider(entry.key, value),
                    secondary: busy
                        ? const SizedBox(width: 22, height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : Icon(enabled ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    title: Text(entry.value, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(enabled ? 'ظاهرة للمستخدمين' : 'مخفية عن المستخدمين'),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}


class RiskCenterPage extends StatelessWidget {
  const RiskCenterPage({super.key});

  Future<Map<String, dynamic>> _load() async {
    final value = await Supabase.instance.client.rpc('admin_risk_signals');
    return Map<String, dynamic>.from(value as Map);
  }

  String _date(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return 'وقت غير متاح';
    final local = date.toLocal();
    return '${local.year}/${local.month.toString().padLeft(2, '0')}/${local.day.toString().padLeft(2, '0')}  ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _load(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('تعذر تحميل مؤشرات المخاطر. تأكد من صلاحية owner أو admin.\n${snapshot.error}',
              textAlign: TextAlign.center),
          ));
        }
        final data = snapshot.data ?? {};
        final items = List<Map<String, dynamic>>.from(data['items'] as List? ?? const []);
        final total = data['total'] ?? items.length;
        return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF17243A), Color(0xFF304B70)],
                    begin: Alignment.topRight, end: Alignment.bottomLeft),
                  borderRadius: BorderRadius.circular(20)),
                child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.shield_moon_outlined, color: Color(0xFFE7C77A), size: 30),
                  SizedBox(height: 10),
                  Text('مركز مراقبة وحماية Reward',
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  SizedBox(height: 6),
                  Text('مؤشرات تستحق المراجعة البشرية؛ لا يتم حظر أي مستخدم تلقائيًا.',
                    style: TextStyle(color: Colors.white70, height: 1.5)),
                ]),
              ),
              const SizedBox(height: 14),
              Card(
                elevation: 0,
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFFFF1D8),
                    child: Icon(Icons.warning_amber_rounded, color: Color(0xFFB87916))),
                  title: const Text('إشارات تحتاج إلى مراجعة'),
                  subtitle: const Text('آخر 7 أيام • آخر 100 إشارة'),
                  trailing: Text('$total',
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 12),
              if (items.isEmpty)
                const Card(elevation: 0, child: Padding(
                  padding: EdgeInsets.all(22),
                  child: Column(children: [
                    Icon(Icons.verified_user_outlined, size: 38, color: Color(0xFF16856A)),
                    SizedBox(height: 8),
                    Text('لا توجد إشارات مطابقة حاليًا',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                    SizedBox(height: 4),
                    Text('هذا لا يثبت خلو جميع الحسابات من المخاطر.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54)),
                  ]),
                ))
              else
                ...items.map((item) {
                  final userId = item['user_id']?.toString() ?? 'غير معروف';
                  final shortId = userId.length > 12 ? userId.substring(0, 8) : userId;
                  final status = item['processing_status']?.toString() ?? 'غير محدد';
                  final points = item['points']?.toString() ?? '—';
                  return Card(
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          const Icon(Icons.flag_outlined, color: Color(0xFFB87916)),
                          const SizedBox(width: 8),
                          Expanded(child: Text(item['reason']?.toString() ?? 'إشارة للمراجعة',
                            style: const TextStyle(fontWeight: FontWeight.bold))),
                          Text(item['provider']?.toString() ?? '',
                            style: const TextStyle(color: Color(0xFF52627A), fontSize: 12)),
                        ]),
                        const SizedBox(height: 9),
                        Text('المستخدم: $shortId'),
                        Text('الحالة: $status  •  النقاط: $points'),
                        Text('الوقت: ${_date(item['created_at'])}',
                          style: const TextStyle(color: Colors.black54, fontSize: 12)),
                        if (item['recent_count'] != null)
                          Text('عدد العمليات في النافذة الزمنية: ${item['recent_count']}',
                            style: const TextStyle(color: Colors.black54, fontSize: 12)),
                      ]),
                    ),
                  );
                }),
              const SizedBox(height: 10),
              const Text('قد تكون بعض الإشارات نشاطًا مشروعًا. راجع تفاصيل الحساب وسجل عملياته قبل اتخاذ أي إجراء.',
                style: TextStyle(color: Colors.black54, fontSize: 12, height: 1.5)),
            ],
          );
      },
    );
  }
}
),
            ]),
            _heading('الإيرادات حسب الأيام', subtitle: 'يعرض آخر 14 يوماً متاحاً ضمن الفترة المختارة.'),
            _dailyChart(daily),
            _heading('أداء شركات العروض الأربعة', subtitle: 'تظهر جميع الأحداث، بينما الإيرادات والنقاط تخص الأحداث المكتملة فقط.'),
            if (providers.isEmpty) const Text('لا توجد أحداث في الفترة المحددة.', style: TextStyle(color: _muted))
            else ...providers.whereType<Map>().map((e) => _providerCard(Map<String, dynamic>.from(e))),
            _heading('المهام والإنجازات'),
            Wrap(spacing: 10, runSpacing: 10, children: [
              _metric('كل الإنجازات', _n(tasks, 'total_completions'), Icons.task_alt, _blue),
              _metric('مقبولة', _n(tasks, 'approved'), Icons.check_circle_outline, _green),
              _metric('قيد المراجعة', _n(tasks, 'pending'), Icons.hourglass_empty, _yellow),
              _metric('مرفوضة', _n(tasks, 'rejected'), Icons.cancel_outlined, _purple),
            ]),
            _heading('الإحالات'),
            Wrap(spacing: 10, runSpacing: 10, children: [
              _metric('إجمالي الإحالات', _n(referrals, 'total'), Icons.group_add_outlined, _blue),
              _metric('إحالات مؤهلة', _n(referrals, 'qualified'), Icons.verified_outlined, _green),
              _metric('إحالات تمت مكافأتها', _n(referrals, 'rewarded'), Icons.redeem_outlined, _purple),
            ]),
            _heading('متجر النقاط والاستبدالات'),
            Wrap(spacing: 10, runSpacing: 10, children: [
              _metric('طلبات الاستبدال', _n(store, 'redemptions'), Icons.storefront_outlined, _blue),
              _metric('تم التسليم', _n(store, 'fulfilled'), Icons.local_shipping_outlined, _green),
              _metric('قيد الانتظار', _n(store, 'pending'), Icons.pending_outlined, _yellow),
              _metric('مرفوضة', _n(store, 'rejected'), Icons.block_outlined, _purple),
            ]),
            _heading('طلبات شحن الرصيد'),
            Wrap(spacing: 10, runSpacing: 10, children: [
              _metric('الطلبات', _n(topups, 'requests'), Icons.receipt_long_outlined, _blue),
              _metric('مكتملة', _n(topups, 'completed'), Icons.check_circle_outline, _green),
              _metric('معلقة أو قيد المعالجة', _n(topups, 'pending'), Icons.hourglass_top, _yellow),
              _metric('قيمة الشحن المكتمل بالدرهم', _n(topups, 'amount_mad'), Icons.payments_outlined, _purple, suffix: ' MAD'),
            ]),
            const SizedBox(height: 14),
            const Text('ملاحظة: لا يعرض هذا الإصدار نسب الاحتفاظ D1/D7/D30 أو ترتيب المستخدمين؛ يتطلب ذلك سجل نشاط تاريخياً مخصصاً حتى لا نعرض أرقاماً تقديرية.',
              style: TextStyle(color: _muted, fontSize: 10, height: 1.4)),
          ]),
        );
      },
    ),
  );
}

class _AnalyticsBarsPainter extends CustomPainter {
  const _AnalyticsBarsPainter({required this.values, required this.color});
  final List<double> values;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty || size.width <= 0 || size.height <= 0) return;
    final maxValue = values.fold<double>(0, (a, b) => a > b ? a : b);
    const top = 8.0;
    final bottom = size.height - 8.0;
    final chartHeight = bottom - top;
    final gridPaint = Paint()..color = const Color(0xFF40516A)..strokeWidth = 0.7;
    for (var i = 0; i < 4; i++) {
      final y = top + chartHeight * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    final slot = size.width / values.length;
    final barWidth = (slot * 0.56).clamp(3.0, 20.0).toDouble();
    final barPaint = Paint()..color = color;
    for (var i = 0; i < values.length; i++) {
      final ratio = maxValue <= 0 ? 0.0 : values[i] / maxValue;
      final height = (chartHeight * ratio).clamp(2.0, chartHeight).toDouble();
      final left = i * slot + (slot - barWidth) / 2;
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(left, bottom - height, barWidth, height),
        const Radius.circular(4)), barPaint);
    }
  }
  @override
  bool shouldRepaint(covariant _AnalyticsBarsPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.color != color;
}


class FinanceReportPage extends StatefulWidget {
  const FinanceReportPage({super.key});
  @override
  State<FinanceReportPage> createState() => _FinanceReportPageState();
}

class _FinanceReportPageState extends State<FinanceReportPage> {
  late Future<List<Map<String, dynamic>>> future;

  @override
  void initState() {
    super.initState();
    load();
  }

  void load() {
    future = Supabase.instance.client
        .from('wallet_transactions')
        .select('points,transaction_type,description,created_at')
        .order('created_at', ascending: false)
        .limit(500)
        .then((rows) => List<Map<String, dynamic>>.from(rows));
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String, dynamic>>>(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.hasError) {
        return ErrorPanel(
          title: 'تعذر تحميل التقرير المالي',
          error: 'تحقق من الاتصال والصلاحيات ثم أعد المحاولة.',
          onRetry: () => setState(load),
        );
      }
      final rows = snapshot.data ?? [];
      double plus = 0, minus = 0;
      for (final row in rows) {
        final points = (row['points'] as num?)?.toDouble() ?? 0;
        if (points >= 0) { plus += points; } else { minus += points.abs(); }
      }
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('الملخص المالي',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 5),
          const Text(
            'ملخص حركات النقاط المسجلة. يعرض آخر 500 حركة فقط، ولا يُعد كشفاً محاسبياً كاملاً.',
            style: TextStyle(color: Color(0xFF68758A), height: 1.4)),
          const SizedBox(height: 14),
          Wrap(spacing: 10, runSpacing: 10, children: [
            FinanceMetric(title: 'إجمالي الإضافات', value: plus, icon: Icons.trending_up),
            FinanceMetric(title: 'إجمالي الخصومات', value: minus, icon: Icons.trending_down),
            FinanceMetric(title: 'صافي الحركة', value: plus - minus, icon: Icons.account_balance),
          ]),
          const SizedBox(height: 20),
          Text('أحدث الحركات (' + rows.length.toString() + ')',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
          const SizedBox(height: 8),
          if (rows.isEmpty)
            const Card(child: Padding(
              padding: EdgeInsets.all(18),
              child: Text('لا توجد حركات مالية مسجلة حتى الآن.',
                textAlign: TextAlign.center),
            )),
          ...rows.take(50).map((row) {
            final points = (row['points'] as num?)?.toDouble() ?? 0;
            final positive = points >= 0;
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: positive
                      ? const Color(0xFFEAF7EF) : const Color(0xFFFFF0ED),
                  child: Icon(
                    positive ? Icons.add_rounded : Icons.remove_rounded,
                    color: positive ? const Color(0xFF168A4A) : const Color(0xFFB42318),
                  ),
                ),
                title: Text(_transactionTypeLabel(row['transaction_type']?.toString()),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  (row['description']?.toString().trim().isNotEmpty ?? false)
                      ? row['description'].toString()
                      : _formatAdminDate(row['created_at']),
                  maxLines: 2, overflow: TextOverflow.ellipsis),
                trailing: Text(
                  (positive ? '+' : '') + points.toStringAsFixed(0),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: positive ? const Color(0xFF168A4A) : const Color(0xFFB42318),
                  ),
                ),
              ),
            );
          }),
        ],
      );
    },
  );
}

String _transactionTypeLabel(String? type) {
  const labels = {
    'task_reward': 'مكافأة مهمة',
    'referral_reward': 'مكافأة إحالة',
    'daily_reward': 'مكافأة يومية',
    'topup_reserve': 'حجز رصيد للتعبئة',
    'topup_refund': 'إرجاع رصيد التعبئة',
    'topup_completed': 'إتمام طلب التعبئة',
    'admin_adjustment': 'تسوية إدارية',
    'offerwall_reward': 'مكافأة Offerwall',
    'tplayad_reward': 'مكافأة TPlayAd',
    'cpx_research_reward': 'مكافأة CPX Research',
    'cpa_lead_reward': 'مكافأة CPAlead',
    'store_redemption': 'استبدال من المتجر',
    'store_refund': 'إرجاع من المتجر',
  };
  if (type == null || type.isEmpty) return 'حركة مالية';
  return labels[type] ?? type.replaceAll('_', ' ');
}

class FinanceMetric extends StatelessWidget {
  const FinanceMetric({super.key,required this.title,required this.value,required this.icon});
  final String title; final double value; final IconData icon;
  @override
  Widget build(BuildContext context)=>SizedBox(width:(MediaQuery.sizeOf(context).width-42)/2,
    child:Card(elevation:0,child:Padding(padding:const EdgeInsets.all(14),child:Column(
      crossAxisAlignment:CrossAxisAlignment.start,children:[
        Icon(icon,color:const Color(0xFF4F7CFF)),const SizedBox(height:8),Text(title),
        Text(value.toStringAsFixed(0),style:const TextStyle(fontSize:21,fontWeight:FontWeight.bold)),
      ]))));
}

class ErrorPanel extends StatelessWidget {
  const ErrorPanel({super.key,required this.title,required this.error,required this.onRetry});
  final String title,error; final VoidCallback onRetry;
  @override
  Widget build(BuildContext context)=>Center(child:Padding(padding:const EdgeInsets.all(22),
    child:Column(mainAxisSize:MainAxisSize.min,children:[
      const Icon(Icons.lock_outline,size:42,color:Color(0xFFB54708)),
      Text(title,textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:18)),
      const SizedBox(height:8),Text(error,textAlign:TextAlign.center),
      OutlinedButton.icon(onPressed:onRetry,icon:const Icon(Icons.refresh),label:const Text('إعادة المحاولة')),
    ])));
}

class StaticAdminPage extends StatelessWidget {
  const StaticAdminPage({super.key,required this.section,required this.role});
  final AdminSection section; final String role;
  @override
  Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(18),children:[
    Icon(section.icon,size:44,color:const Color(0xFF4F7CFF)),const SizedBox(height:12),
    Text(section.title,textAlign:TextAlign.center,style:const TextStyle(fontSize:22,fontWeight:FontWeight.bold)),
    const Card(child:Padding(padding:EdgeInsets.all(16),child:Text(
      'تُدار إعدادات التطبيق الحساسة من خلال الخادم. لا توجد إعدادات إضافية مفعّلة هنا حالياً.',textAlign:TextAlign.center))),
    Card(child:ListTile(leading:const Icon(Icons.verified_user_outlined),title:const Text('حساب المشرف'),subtitle:Text('الدور الحالي: $role'))),
  ]);
}


String _displayAdminValue(String key, dynamic value) {
  if (value == null) return '—';
  if (key == 'task_config' && value is Map) {
    const labels = {
      'tasks': 'إكمال مهام',
      'referrals': 'إحالة أصدقاء',
      'friend_tasks': 'إنجازات الأصدقاء',
      'daily': 'مهمة دورية',
      'manual': 'إثبات يدوي',
    };
    final type = labels[value['condition_type']] ?? value['condition_type']?.toString() ?? '—';
    final threshold = value['threshold'];
    final friends = value['friend_count'];
    return [type, if (threshold != null && threshold != 0) 'العدد: $threshold', if (friends != null && friends != 0) 'الأصدقاء: $friends'].join(' • ');
  }
  if (key == 'reward_tiers' && value is List) {
    return value.map((tier) => 'عند ${tier['threshold']}: ${tier['points']} نقطة').join('، ');
  }
  if (key.endsWith('_at') || key == 'created_at' || key == 'updated_at') {
    return _formatAdminDate(value);
  }
  if (key == 'role' || key == 'actor_role') return _roleLabel(value.toString());
  if (key == 'status' || key == 'processing_status') {
    const statuses = {
      'pending': 'قيد الانتظار',
      'processing': 'قيد المعالجة',
      'completed': 'مكتمل',
      'approved': 'مقبول',
      'rejected': 'مرفوض',
      'active': 'نشط',
      'inactive': 'غير نشط',
      'credited': 'تمت إضافة المكافأة',
      'duplicate': 'عملية مكررة',
      'daily_limit_exceeded': 'تم بلوغ الحد اليومي',
      'unknown_user': 'مستخدم غير معروف',
      'screened_out': 'لم يجتز التأهيل',
      'reversal_pending_review': 'مراجعة استرداد معلقة',
      'failed': 'فشل',
      'cancelled': 'ملغى',
      'canceled': 'ملغى',
    };
    return statuses[value.toString()] ?? value.toString();
  }
  if (value is bool) return value ? 'نعم' : 'لا';
  return value.toString();
}

String _fieldLabel(String k) {
  const labels={
    'id':'المعرّف الداخلي','public_id':'معرّف المستخدم','username':'اسم المستخدم','user_id':'معرّف المستخدم الداخلي','display_name':'اسم العرض','phone':'الهاتف',
    'preferred_language':'اللغة','referral_code':'رمز الإحالة','first_name':'الاسم الأول',
    'last_name':'اسم العائلة','created_at':'تاريخ الإنشاء','updated_at':'آخر تحديث',
    'status':'الحالة','title_ar':'العنوان','description_ar':'الوصف','task_type':'نوع المهمة',
    'reward_points':'المكافأة بالنقاط','task_config':'شروط الإنجاز','reward_tiers':'المكافآت المتدرجة','max_participants':'الحد الأقصى للمشاركين','paused_at':'تاريخ الإيقاف','is_active':'نشط','available_points':'النقاط المتاحة',
    'reserved_points':'النقاط المحجوزة','points':'النقاط','transaction_type':'نوع المعاملة',
    'description':'الوصف','operator':'شركة الاتصالات','phone_number':'رقم الهاتف',
    'amount_mad':'المبلغ بالدرهم','points_reserved':'النقاط المحجوزة','admin_note':'ملاحظة المشرف',
    'processed_at':'تاريخ المعالجة','inviter_id':'صاحب الإحالة','invitee_id':'المستخدم المحال',
    'subject':'الموضوع','message':'الرسالة','admin_reply':'رد الدعم','role':'الصلاحية',
    'offer_name':'اسم العرض','offer_id':'معرّف العرض','transaction_id':'معرّف المعاملة',
    'currency_amount':'قيمة العرض','currency_name':'العملة','payout_usd':'العائد بالدولار',
    'processing_status':'حالة المعالجة','goal_id':'معرّف الهدف','click_id':'معرّف النقرة',
    'reward':'المكافأة','country':'الدولة','actor_user_id':'منفذ العملية','actor_role':'دور المنفذ',
    'action':'العملية','target_type':'نوع العنصر','target_id':'معرّف العنصر','details':'تفاصيل',
    'read_at':'تاريخ القراءة','email':'البريد الإلكتروني','campaign_id':'معرّف الحملة',
    'campaign_name':'اسم الحملة','event_type':'نوع الحدث','amount_usd':'المبلغ بالدولار',
    'amount_local':'المبلغ بالعملة المحلية','app_share_points':'حصة التطبيق بالنقاط',
    'provider_key':'مزود العروض','is_enabled':'حالة الإظهار','updated_by':'آخر من عدّل',
    'last_seen_at':'آخر ظهور','payout_type':'نوع المكافأة','review_period_hours':'مدة المراجعة',
    'conversion':'شرط إتمام العرض','daily_cap':'الحد اليومي','offer_rank':'ترتيب العرض',
  };
  return labels[k]??k;
}


class OfferProviderSettingsPage extends StatefulWidget {
  const OfferProviderSettingsPage({super.key, required this.role});
  final String role;

  @override
  State<OfferProviderSettingsPage> createState() => _OfferProviderSettingsPageState();
}

class _OfferProviderSettingsPageState extends State<OfferProviderSettingsPage> {
  static const providers = <String, String>{
    'offerwall': 'Offerwall',
    'cpx_research': 'CPX Research',
    'cpalead': 'CPAlead',
    'tplayad': 'TPlayAd',
  };
  late Future<List<Map<String, dynamic>>> future;
  final Set<String> saving = {};

  @override
  void initState() {
    super.initState();
    load();
  }

  void load() {
    future = Supabase.instance.client
        .from('offer_provider_settings')
        .select('provider_key,title_ar,is_enabled,updated_at')
        .order('provider_key')
        .then((rows) => List<Map<String, dynamic>>.from(rows));
  }

  Future<void> updateProvider(String key, bool enabled) async {
    if (saving.contains(key)) return;
    setState(() => saving.add(key));
    try {
      await Supabase.instance.client.rpc('admin_update_offer_provider', params: {
        'p_provider_key': key,
        'p_is_enabled': enabled,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(enabled ? 'تم إظهار بطاقة $key.' : 'تم إخفاء بطاقة $key.'),
      ));
      setState(load);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر حفظ الإعداد. تحقق من صلاحيات الحساب والاتصال.')),
        );
      }
    } finally {
      if (mounted) setState(() => saving.remove(key));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!{'owner', 'admin'}.contains(widget.role)) {
      return const Center(child: Text('لا تملك صلاحية تعديل بطاقات العروض.'));
    }
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return ErrorPanel(
            title: 'تعذر تحميل إعدادات بطاقات العروض',
            error: snapshot.error.toString(),
            onRetry: () => setState(load),
          );
        }
        final rows = {for (final row in snapshot.data ?? <Map<String, dynamic>>[])
          row['provider_key'].toString(): row};
        return RefreshIndicator(
          onRefresh: () async => setState(load),
          child: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              const Card(child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'يمكنك إظهار البطاقة أو إخفاؤها من تطبيق Reward. يتغير العرض بعد تحديث صفحة المهام لدى المستخدم.',
                ),
              )),
              ...providers.entries.map((entry) {
                final row = rows[entry.key];
                final enabled = row?['is_enabled'] == true;
                final busy = saving.contains(entry.key);
                return Card(
                  child: SwitchListTile(
                    value: enabled,
                    onChanged: row == null || busy
                        ? null
                        : (value) => updateProvider(entry.key, value),
                    secondary: busy
                        ? const SizedBox(width: 22, height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : Icon(enabled ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    title: Text(entry.value, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(enabled ? 'ظاهرة للمستخدمين' : 'مخفية عن المستخدمين'),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}


class RiskCenterPage extends StatelessWidget {
  const RiskCenterPage({super.key});

  Future<Map<String, dynamic>> _load() async {
    final value = await Supabase.instance.client.rpc('admin_risk_signals');
    return Map<String, dynamic>.from(value as Map);
  }

  String _date(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return 'وقت غير متاح';
    final local = date.toLocal();
    return '${local.year}/${local.month.toString().padLeft(2, '0')}/${local.day.toString().padLeft(2, '0')}  ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _load(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('تعذر تحميل مؤشرات المخاطر. تأكد من صلاحية owner أو admin.\n${snapshot.error}',
              textAlign: TextAlign.center),
          ));
        }
        final data = snapshot.data ?? {};
        final items = List<Map<String, dynamic>>.from(data['items'] as List? ?? const []);
        final total = data['total'] ?? items.length;
        return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF17243A), Color(0xFF304B70)],
                    begin: Alignment.topRight, end: Alignment.bottomLeft),
                  borderRadius: BorderRadius.circular(20)),
                child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.shield_moon_outlined, color: Color(0xFFE7C77A), size: 30),
                  SizedBox(height: 10),
                  Text('مركز مراقبة وحماية Reward',
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  SizedBox(height: 6),
                  Text('مؤشرات تستحق المراجعة البشرية؛ لا يتم حظر أي مستخدم تلقائيًا.',
                    style: TextStyle(color: Colors.white70, height: 1.5)),
                ]),
              ),
              const SizedBox(height: 14),
              Card(
                elevation: 0,
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFFFF1D8),
                    child: Icon(Icons.warning_amber_rounded, color: Color(0xFFB87916))),
                  title: const Text('إشارات تحتاج إلى مراجعة'),
                  subtitle: const Text('آخر 7 أيام • آخر 100 إشارة'),
                  trailing: Text('$total',
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 12),
              if (items.isEmpty)
                const Card(elevation: 0, child: Padding(
                  padding: EdgeInsets.all(22),
                  child: Column(children: [
                    Icon(Icons.verified_user_outlined, size: 38, color: Color(0xFF16856A)),
                    SizedBox(height: 8),
                    Text('لا توجد إشارات مطابقة حاليًا',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                    SizedBox(height: 4),
                    Text('هذا لا يثبت خلو جميع الحسابات من المخاطر.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54)),
                  ]),
                ))
              else
                ...items.map((item) {
                  final userId = item['user_id']?.toString() ?? 'غير معروف';
                  final shortId = userId.length > 12 ? userId.substring(0, 8) : userId;
                  final status = item['processing_status']?.toString() ?? 'غير محدد';
                  final points = item['points']?.toString() ?? '—';
                  return Card(
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          const Icon(Icons.flag_outlined, color: Color(0xFFB87916)),
                          const SizedBox(width: 8),
                          Expanded(child: Text(item['reason']?.toString() ?? 'إشارة للمراجعة',
                            style: const TextStyle(fontWeight: FontWeight.bold))),
                          Text(item['provider']?.toString() ?? '',
                            style: const TextStyle(color: Color(0xFF52627A), fontSize: 12)),
                        ]),
                        const SizedBox(height: 9),
                        Text('المستخدم: $shortId'),
                        Text('الحالة: $status  •  النقاط: $points'),
                        Text('الوقت: ${_date(item['created_at'])}',
                          style: const TextStyle(color: Colors.black54, fontSize: 12)),
                        if (item['recent_count'] != null)
                          Text('عدد العمليات في النافذة الزمنية: ${item['recent_count']}',
                            style: const TextStyle(color: Colors.black54, fontSize: 12)),
                      ]),
                    ),
                  );
                }),
              const SizedBox(height: 10),
              const Text('قد تكون بعض الإشارات نشاطًا مشروعًا. راجع تفاصيل الحساب وسجل عملياته قبل اتخاذ أي إجراء.',
                style: TextStyle(color: Colors.black54, fontSize: 12, height: 1.5)),
            ],
          );
      },
    );
  }
}
