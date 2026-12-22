import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const adminSections = <AdminSection>[
  AdminSection('نظرة عامة', Icons.dashboard_outlined, null),
  AdminSection('المستخدمون', Icons.people_outline, 'profiles'),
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
    if (widget.role == 'support') return [adminSections[0], adminSections[8]];
    if (widget.role == 'finance') {
      return adminSections.where((s) => !{
        'الدعم','متجر النقاط','إشعارات التطبيق','التحكم ببطاقات العروض','المشرفون والصلاحيات','الإعدادات'
      }.contains(s.title)).toList();
    }
    return adminSections;
  }

  Widget page(AdminSection s) {
    final key = ValueKey('${s.title}-${refreshVersion}');
    switch (s.title) {
      case 'نظرة عامة':
        return widget.role == 'support'
            ? const Center(child: Text('مرحباً بك في وحدة دعم Reward.'))
            : const OverviewPage();
      case 'الدعم': return SupportTicketsPage(key: key);
      case 'متجر النقاط': return RewardCatalogAdminPage(key: key);
      case 'إشعارات التطبيق': return NotificationsPage(key: key);
      case 'Offerwall': return ProviderEventsPage(key: key, provider: 'offerwall');
      case 'TPlayAd': return ProviderEventsPage(key: key, provider: 'tplayad');
      case 'التحكم ببطاقات العروض': return OfferProviderSettingsPage(key: key, role: widget.role);
      case 'المشرفون والصلاحيات': return StaffRolesPage(key: key);
      case 'سجل التدقيق': return AuditLogsPage(key: key);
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
        title: Text(s.title),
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
            onTap: () { setState(() => index = i); Navigator.pop(context); }))),
      ]))),
      body: page(s),
      bottomNavigationBar: widget.role == 'support' ? null : NavigationBar(
        selectedIndex: index < 3 ? index : 0,
        onDestinationSelected: (i) => setState(() => index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.people_outline), label: 'المستخدمون'),
          NavigationDestination(icon: Icon(Icons.task_alt_outlined), label: 'المهام'),
        ]),
    );
  }
}

class OverviewPage extends StatelessWidget {
  const OverviewPage({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('لوحة متابعة Reward', style: TextStyle(fontSize: 23,
      fontWeight: FontWeight.bold, color: Color(0xFF17243A))),
    const SizedBox(height: 6),
    const Text('ملخص مباشر من قاعدة البيانات وفق صلاحيات حسابك.'),
    const SizedBox(height: 16),
    Wrap(spacing: 10, runSpacing: 10, children: const [
      CountCard(title: 'المستخدمون', table: 'profiles', icon: Icons.people_outline),
      CountCard(title: 'المهام', table: 'tasks', icon: Icons.task_alt),
      CountCard(title: 'طلبات الشحن', table: 'topup_requests', icon: Icons.payments_outlined),
      CountCard(title: 'المعاملات', table: 'wallet_transactions', icon: Icons.receipt_long),
      CountCard(title: 'الإحالات', table: 'referrals', icon: Icons.group_add),
    ]),
    const SizedBox(height: 18),
    const Card(child: Padding(padding: EdgeInsets.all(16), child: Text(
      'تُنفّذ العمليات الإدارية الحساسة عبر دوال خادمية تتحقق من صلاحية الحساب.'))),
  ]);
}

class CountCard extends StatelessWidget {
  const CountCard({super.key, required this.title, required this.table, required this.icon});
  final String title, table;
  final IconData icon;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: (MediaQuery.sizeOf(context).width - 42) / 2,
    child: Card(elevation: 0, child: Padding(padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: const Color(0xFF4F7CFF)), const SizedBox(height: 8),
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
          ? 'id,display_name,first_name,last_name,phone,preferred_language,referral_code,created_at' : '*';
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
    String type = row?['task_type']?.toString() ?? 'daily';
    bool active = row?['is_active'] == true;
    final ok = await showDialog<bool>(context: context, builder: (ctx) =>
      StatefulBuilder(builder: (ctx, setDialog) => AlertDialog(
        title: Text(row == null ? 'إضافة مهمة' : 'تعديل المهمة'),
        content: SizedBox(width: 440, child: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: ar, decoration: const InputDecoration(labelText: 'العنوان بالعربية')),
            TextField(controller: fr, decoration: const InputDecoration(labelText: 'العنوان بالفرنسية')),
            TextField(controller: dar, maxLines: 2, decoration: const InputDecoration(labelText: 'الوصف بالعربية')),
            TextField(controller: dfr, maxLines: 2, decoration: const InputDecoration(labelText: 'الوصف بالفرنسية')),
            DropdownButtonFormField<String>(value: type, decoration: const InputDecoration(labelText: 'نوع المهمة'),
              items: const [
                DropdownMenuItem(value: 'daily', child: Text('يومية')),
                DropdownMenuItem(value: 'video', child: Text('فيديو')),
                DropdownMenuItem(value: 'survey', child: Text('استبيان')),
                DropdownMenuItem(value: 'offer', child: Text('عرض')),
                DropdownMenuItem(value: 'challenge', child: Text('تحدي')),
              ], onChanged: (v) => setDialog(() => type = v ?? 'daily')),
            TextField(controller: points, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'المكافأة بالنقاط')),
            TextField(controller: limit, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'الحد اليومي (اختياري)')),
            SwitchListTile(contentPadding: EdgeInsets.zero, value: active,
              title: const Text('تفعيل المهمة'), onChanged: (v) => setDialog(() => active = v)),
          ]))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx,false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx,true), child: const Text('حفظ')),
        ],
      )));
    if (ok == true) {
      try {
        await Supabase.instance.client.rpc('admin_save_task', params: {
          'p_task_id': row?['id'], 'p_title_ar': ar.text.trim(),
          'p_title_fr': fr.text.trim().isEmpty ? null : fr.text.trim(),
          'p_description_ar': dar.text.trim().isEmpty ? null : dar.text.trim(),
          'p_description_fr': dfr.text.trim().isEmpty ? null : dfr.text.trim(),
          'p_task_type': type, 'p_reward_points': int.parse(points.text.trim()),
          'p_is_active': active, 'p_starts_at': row?['starts_at'],
          'p_ends_at': row?['ends_at'],
          'p_daily_limit': limit.text.trim().isEmpty ? null : int.parse(limit.text.trim()),
        });
        toast('تم حفظ المهمة.'); setState(load);
      } catch (e) { toast('تعذر حفظ المهمة: $e'); }
    }
    ar.dispose(); fr.dispose(); dar.dispose(); dfr.dispose(); points.dispose(); limit.dispose();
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
        r.values.any((v) => v.toString().toLowerCase().contains(q))).toList();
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
                    ...row.entries.where((e) => e.key != 'payload').map((e) => ListTile(
                      title: Text(_fieldLabel(e.key)),
                      subtitle: SelectableText(_displayAdminValue(e.key, e.value)))),
                  ]))),
            ));
          }));
    })),
  ]);

  String _rowTitle(Map<String,dynamic> row) {
    for (final k in ['display_name','first_name','title_ar','subject','operator','offer_name',
      'transaction_type','description','transaction_id','click_id','role','status','phone']) {
      if (row[k] != null && row[k].toString().isNotEmpty) return row[k].toString();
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
    final rows = await Supabase.instance.client.from('reward_catalog')
      .select('*').order('created_at', ascending: false).limit(200);
    return List<Map<String,dynamic>>.from(rows);
  }

  Future<List<Map<String,dynamic>>> loadRedemptions() async {
    final rows = await Supabase.instance.client.rpc('admin_list_reward_redemptions');
    return List<Map<String,dynamic>>.from(rows as List);
  }

  void toast(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> editReward([Map<String,dynamic>? item]) async {
    final title = TextEditingController(text: item?['title_ar']?.toString() ?? '');
    final description = TextEditingController(text: item?['description_ar']?.toString() ?? '');
    final points = TextEditingController(text: item?['points_cost']?.toString() ?? '500');
    final stock = TextEditingController(text: item?['stock_quantity']?.toString() ?? '');
    bool active = item?['is_active'] == true;
    final ok = await showDialog<bool>(context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setDialog) => AlertDialog(
        title: Text(item == null ? 'إضافة مكافأة' : 'تعديل المكافأة'),
        content: SizedBox(width: 440, child: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: title, maxLength: 100,
              decoration: const InputDecoration(labelText: 'اسم المكافأة بالعربية')),
            TextField(controller: description, maxLines: 3, maxLength: 1000,
              decoration: const InputDecoration(labelText: 'وصف المكافأة')),
            TextField(controller: points, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'التكلفة بالنقاط')),
            TextField(controller: stock, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'الكمية (اتركها فارغة لمخزون غير محدود)')),
            SwitchListTile(contentPadding: EdgeInsets.zero, value: active,
              title: const Text('نشر المكافأة للمستخدمين'),
              onChanged: (v) => setDialog(() => active = v)),
          ]))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx,false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx,true), child: const Text('حفظ')),
        ],
      )));
    if (ok == true) {
      try {
        await Supabase.instance.client.rpc('admin_upsert_reward_catalog', params: {
          'p_id': item?['id'],
          'p_title_ar': title.text.trim(),
          'p_description_ar': description.text.trim(),
          'p_points_cost': int.parse(points.text.trim()),
          'p_stock_quantity': stock.text.trim().isEmpty ? null : int.parse(stock.text.trim()),
          'p_image_url': null,
          'p_is_active': active,
        });
        toast('تم حفظ المكافأة.');
        setState(() => version++);
      } catch (e) { toast('تعذر حفظ المكافأة: $e'); }
    }
    title.dispose(); description.dispose(); points.dispose(); stock.dispose();
  }

  Future<void> process(Map<String,dynamic> row, String action) async {
    final note = TextEditingController();
    final label = action == 'approve' ? 'الموافقة على الطلب' :
      action == 'fulfill' ? 'تأكيد تسليم المكافأة' : 'رفض الطلب وإرجاع النقاط';
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: Text(label),
      content: TextField(controller: note, maxLines: 3,
        decoration: const InputDecoration(labelText: 'ملاحظة للمستخدم (اختيارية)')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx,false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx,true), child: const Text('تأكيد')),
      ]));
    if (ok == true) {
      try {
        await Supabase.instance.client.rpc('admin_process_reward_redemption', params: {
          'p_redemption_id': row['id'], 'p_action': action,
          'p_admin_note': note.text.trim().isEmpty ? null : note.text.trim(),
        });
        toast(action == 'reject' ? 'تم رفض الطلب وإرجاع النقاط للمستخدم.' : 'تم تحديث حالة طلب الاستبدال.');
        setState(() => version++);
      } catch (e) { toast('تعذر تحديث الطلب: $e'); }
    }
    note.dispose();
  }

  String statusLabel(String? s) {
    switch (s) {
      case 'pending': return 'قيد المراجعة';
      case 'approved': return 'تمت الموافقة';
      case 'rejected': return 'مرفوض';
      case 'fulfilled': return 'تم التسليم';
      default: return s ?? 'غير محدد';
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<dynamic>>(
    key: ValueKey(version),
    future: Future.wait([loadCatalog(), loadRedemptions()]),
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.hasError) {
        return ErrorPanel(title: 'تعذر تحميل متجر النقاط',
          error: snapshot.error.toString(), onRetry: () => setState(() => version++));
      }
      final catalog = snapshot.data![0] as List<Map<String,dynamic>>;
      final redemptions = snapshot.data![1] as List<Map<String,dynamic>>;
      return ListView(padding: const EdgeInsets.all(14), children: [
        SizedBox(width: double.infinity, child: FilledButton.icon(
          onPressed: busy ? null : () => editReward(),
          icon: const Icon(Icons.add), label: const Text('إضافة مكافأة جديدة'))),
        const SizedBox(height: 12),
        const Text('كتالوج المكافآت', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        if (catalog.isEmpty) const Card(child: Padding(
          padding: EdgeInsets.all(16), child: Text('لم تتم إضافة مكافآت بعد. أضف مكافأة ثم فعّل نشرها.'))),
        ...catalog.map((r) => Card(elevation: 0, child: ListTile(
          leading: Icon(r['is_active'] == true ? Icons.card_giftcard : Icons.visibility_off_outlined),
          title: Text(r['title_ar']?.toString() ?? 'مكافأة',
            style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(r['points_cost'].toString() + ' نقطة • ' +
            (r['stock_quantity'] == null ? 'مخزون غير محدود' : 'المخزون: ' + r['stock_quantity'].toString()) +
            ' • ' + (r['is_active'] == true ? 'منشورة' : 'غير منشورة')),
          trailing: IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => editReward(r)),
        ))),
        const SizedBox(height: 18),
        const Text('طلبات الاستبدال', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        if (redemptions.isEmpty) const Card(child: Padding(
          padding: EdgeInsets.all(16), child: Text('لا توجد طلبات استبدال حالياً.'))),
        ...redemptions.map((r) {
          final status = r['status']?.toString() ?? 'pending';
          final pending = status == 'pending';
          final approved = status == 'approved';
          return Card(elevation: 0, child: Padding(
            padding: const EdgeInsets.all(12), child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(r['reward_title']?.toString() ?? 'مكافأة',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('البريد: ' + (r['user_email']?.toString() ?? 'غير متاح')),
                Text('التكلفة: ' + r['points_spent'].toString() + ' نقطة'),
                Text('الحالة: ' + statusLabel(status)),
                if ((r['admin_note']?.toString() ?? '').isNotEmpty)
                  Text('ملاحظة: ' + r['admin_note'].toString()),
                if (pending || approved) ...[
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    if (pending) OutlinedButton(
                      onPressed: () => process(r,'approve'), child: const Text('موافقة')),
                    if (approved) FilledButton(
                      onPressed: () => process(r,'fulfill'), child: const Text('تأكيد التسليم')),
                    OutlinedButton(
                      onPressed: () => process(r,'reject'), child: const Text('رفض وإرجاع النقاط')),
                  ]),
                ],
              ],
            ),
          ));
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
    'id':'المعرّف','user_id':'معرّف المستخدم','display_name':'اسم العرض','phone':'الهاتف',
    'preferred_language':'اللغة','referral_code':'رمز الإحالة','first_name':'الاسم الأول',
    'last_name':'اسم العائلة','created_at':'تاريخ الإنشاء','updated_at':'آخر تحديث',
    'status':'الحالة','title_ar':'العنوان','description_ar':'الوصف','task_type':'نوع المهمة',
    'reward_points':'المكافأة بالنقاط','is_active':'نشط','available_points':'النقاط المتاحة',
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
