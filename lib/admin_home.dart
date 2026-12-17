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
  AdminSection('إشعارات التطبيق', Icons.notifications_outlined, null),
  AdminSection('Offerwall', Icons.campaign_outlined, null),
  AdminSection('TPlayAd', Icons.ads_click_outlined, null),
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
  @override
  Widget build(BuildContext context) {
    final sections = widget.role == 'support'
        ? <AdminSection>[adminSections[0], adminSections[8]]
        : adminSections;
    if (index >= sections.length) index = 0;
    final section = sections[index];
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF17243A),
        foregroundColor: Colors.white,
        title: Text(section.title),
        actions: [
          IconButton(onPressed: () => setState(() => refreshVersion++), icon: const Icon(Icons.refresh), tooltip: 'تحديث'),
          IconButton(onPressed: () async {
            await Supabase.instance.client.auth.signOut();
            if (!context.mounted) return;
            widget.onLogout();
          }, icon: const Icon(Icons.logout), tooltip: 'تسجيل الخروج'),
        ],
      ),
      drawer: Drawer(child: SafeArea(child: Column(children: [
        Container(width: double.infinity, padding: const EdgeInsets.all(20), color: const Color(0xFF17243A),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.admin_panel_settings, color: Colors.white, size: 38),
            SizedBox(height: 10),
            Text('Reward Admin', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            Text('بوابة الإدارة', style: TextStyle(color: Colors.white70)),
          ])),
        ListTile(leading: const Icon(Icons.verified_user_outlined), title: Text('الصلاحية: ' + widget.role)),
        const Divider(height: 1),
        Expanded(child: ListView.builder(itemCount: sections.length, itemBuilder: (context, i) =>
          ListTile(selected: i == index, leading: Icon(sections[i].icon), title: Text(sections[i].title),
            onTap: () { setState(() => index = i); Navigator.pop(context); }))),
      ]))),
      body: section.table == null
        ? (index == 0 && widget.role != 'support'
            ? const OverviewPage()
            : StaticAdminPage(section: section, role: widget.role))
        : section.title == 'المالية والتقارير'
            ? FinanceReportPage(key: ValueKey('finance-$refreshVersion'))
            : DataAdminPage(key: ValueKey('${section.title}-$refreshVersion'), section: section),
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
    const Text('لوحة متابعة Reward', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold, color: Color(0xFF17243A))),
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
      'تعرض الصفحات البيانات التي تسمح بها سياسات الخادم. إذا منع الخادم الوصول فستظهر رسالة صلاحيات بدلاً من بيانات تجريبية.'))),
  ]);
}

class FinanceReportPage extends StatelessWidget {
  const FinanceReportPage({super.key});

  Future<List<Map<String, dynamic>>> _load() async {
    final rows = await Supabase.instance.client
        .from('wallet_transactions')
        .select('points,transaction_type,description,created_at')
        .order('created_at', ascending: false)
        .limit(500);
    return List<Map<String, dynamic>>.from(rows);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String, dynamic>>>(
    future: _load(),
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.hasError) {
        return Center(child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('تعذر تحميل التقرير المالي وفق صلاحيات الخادم.\n${snapshot.error}',
            textAlign: TextAlign.center),
        ));
      }
      final rows = snapshot.data ?? [];
      var credits = 0.0;
      var debits = 0.0;
      for (final row in rows) {
        final points = (row['points'] as num?)?.toDouble() ?? 0;
        if (points >= 0) {
          credits += points;
        } else {
          debits += points.abs();
        }
      }
      final net = credits - debits;
      return ListView(padding: const EdgeInsets.all(16), children: [
        const Text('ملخص دفتر النقاط', style: TextStyle(
          fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF17243A))),
        const SizedBox(height: 5),
        const Text('الأرقام محسوبة من آخر 500 حركة متاحة، وليست كشفاً محاسبياً كاملاً.'),
        const SizedBox(height: 14),
        Wrap(spacing: 10, runSpacing: 10, children: [
          _FinanceMetric(title: 'إجمالي الإضافات', value: credits, icon: Icons.trending_up),
          _FinanceMetric(title: 'إجمالي الخصومات', value: debits, icon: Icons.trending_down),
          _FinanceMetric(title: 'الصافي', value: net, icon: Icons.account_balance),
        ]),
        const SizedBox(height: 18),
        Text('أحدث الحركات (${rows.length})',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        const SizedBox(height: 8),
        if (rows.isEmpty) const Text('لا توجد حركات في النتائج الحالية.'),
        ...rows.take(50).map((row) {
          final points = (row['points'] as num?)?.toDouble() ?? 0;
          return Card(elevation: 0, child: ListTile(
            title: Text(row['transaction_type']?.toString() ?? 'حركة'),
            subtitle: Text(row['description']?.toString() ?? ''),
            trailing: Text('${points > 0 ? '+' : ''}${points.toStringAsFixed(0)}',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          ));
        }),
      ]);
    },
  );
}

class _FinanceMetric extends StatelessWidget {
  const _FinanceMetric({required this.title, required this.value, required this.icon});
  final String title;
  final double value;
  final IconData icon;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: (MediaQuery.sizeOf(context).width - 42) / 2,
    child: Card(elevation: 0, child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: const Color(0xFF4F7CFF)),
        const SizedBox(height: 8),
        Text(title, style: const TextStyle(color: Colors.black54)),
        Text(value.toStringAsFixed(0), style: const TextStyle(
          fontSize: 21, fontWeight: FontWeight.bold)),
      ]),
    )),
  );
}

class CountCard extends StatelessWidget {
  const CountCard({super.key, required this.title, required this.table, required this.icon});
  final String title, table;
  final IconData icon;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: (MediaQuery.sizeOf(context).width - 42) / 2,
    child: Card(elevation: 0, child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: const Color(0xFF4F7CFF)), const SizedBox(height: 8),
      Text(title, style: const TextStyle(color: Colors.black54)),
      FutureBuilder<int>(future: Supabase.instance.client.from(table).count(CountOption.exact),
        builder: (context, s) => Text(s.hasError ? 'غير متاح' : s.hasData ? s.data.toString() : '…',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
    ]))),
  );
}

class DataAdminPage extends StatefulWidget {
  const DataAdminPage({super.key, required this.section});
  final AdminSection section;
  @override
  State<DataAdminPage> createState() => _DataAdminPageState();
}

class _DataAdminPageState extends State<DataAdminPage> {
  final search = TextEditingController();
  late Future<List<Map<String, dynamic>>> future;
  @override
  void initState() { super.initState(); load(); }
  @override
  void dispose() { search.dispose(); super.dispose(); }

  void load() {
    final table = widget.section.table!;
    if (table == 'topup_requests') {
      future = Supabase.instance.client.rpc('admin_list_topup_requests')
        .then((v) => List<Map<String, dynamic>>.from(v as List));
    } else {
      final orderColumn = table == 'wallets'
          ? 'updated_at'
          : table == 'task_completions' ? 'completed_at' : 'created_at';
      final selection = table == 'profiles'
          ? 'id,display_name,first_name,last_name,phone,preferred_language,referral_code,created_at'
          : '*';
      future = Supabase.instance.client.from(table).select(selection)
          .order(orderColumn, ascending: false).limit(100)
          .then((v) => List<Map<String, dynamic>>.from(v));
    }
  }

  Future<void> finish(Map<String, dynamic> row, bool success) async {
    final note = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: Text(success ? 'اعتماد طلب الشحن' : 'رفض طلب الشحن'),
      content: TextField(controller: note, maxLines: 3, decoration: const InputDecoration(labelText: 'ملاحظة المشرف')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('تأكيد')),
      ]));
    if (ok != true) { note.dispose(); return; }
    try {
      await Supabase.instance.client.rpc('admin_finish_topup', params: {
        'p_request_id': row['id'], 'p_success': success,
        'p_admin_note': note.text.trim().isEmpty ? null : note.text.trim(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال القرار إلى الخادم.')));
        setState(load);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر تنفيذ العملية: ' + e.toString())));
    } finally { note.dispose(); }
  }

  @override
  Widget build(BuildContext context) => Column(children: [
    Padding(padding: const EdgeInsets.all(14), child: TextField(controller: search, onChanged: (_) => setState(() {}),
      decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'بحث في النتائج'))),
    Expanded(child: FutureBuilder<List<Map<String, dynamic>>>(future: future, builder: (context, s) {
      if (s.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (s.hasError) return Center(child: Padding(padding: const EdgeInsets.all(22), child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.lock_outline, size: 42, color: Color(0xFFB54708)),
        Text('تعذر تحميل ' + widget.section.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        const SizedBox(height: 8),
        Text('قد تمنع سياسات الخادم الوصول إلى هذه الوحدة. لن نتجاوز الصلاحيات من التطبيق.\\n' + s.error.toString(), textAlign: TextAlign.center),
        OutlinedButton.icon(onPressed: () => setState(load), icon: const Icon(Icons.refresh), label: const Text('إعادة المحاولة')),
      ])));
      final q = search.text.toLowerCase().trim();
      final rows = (s.data ?? []).where((r) => q.isEmpty || r.values.any((v) => v.toString().toLowerCase().contains(q))).toList();
      if (rows.isEmpty) return const Center(child: Text('لا توجد سجلات مطابقة.'));
      return RefreshIndicator(onRefresh: () async => setState(load), child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 12), itemCount: rows.length, itemBuilder: (context, i) {
          final row = rows[i];
          final title = _rowTitle(row);
          final sub = row.entries.where((e) => !['id','payload'].contains(e.key) && e.value != null)
            .take(4).map((e) => _fieldLabel(e.key) + ': ' + e.value.toString()).join(' • ');
          return Card(elevation: 0, child: ListTile(
            title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(sub, maxLines: 3, overflow: TextOverflow.ellipsis),
            trailing: widget.section.table == 'topup_requests' && row['status'] == 'pending'
              ? PopupMenuButton<bool>(onSelected: (v) => finish(row, v), itemBuilder: (_) => const [
                PopupMenuItem(value: true, child: Text('اعتماد وإتمام')),
                PopupMenuItem(value: false, child: Text('رفض الطلب')),
              ]) : const Icon(Icons.chevron_left),
            onTap: () => showModalBottomSheet(context: context, isScrollControlled: true, builder: (_) =>
              SafeArea(child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(18), children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 19)),
                ...row.entries.where((e) => e.key != 'payload').map((e) => ListTile(
                  title: Text(_fieldLabel(e.key)), subtitle: SelectableText(e.value?.toString() ?? '—'))),
              ]))),
          ));
        }));
    })),
  ]);

  String _rowTitle(Map<String, dynamic> row) {
    for (final k in ['display_name','first_name','title_ar','subject','operator','offer_name','transaction_type','description','transaction_id','click_id','role','status','phone']) {
      if (row[k] != null && row[k].toString().isNotEmpty) return row[k].toString();
    }
    return row['id']?.toString() ?? 'سجل';
  }
}

class StaticAdminPage extends StatelessWidget {
  const StaticAdminPage({super.key, required this.section, required this.role});
  final AdminSection section;
  final String role;
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(18), children: [
    Icon(section.icon, size: 44, color: const Color(0xFF4F7CFF)),
    const SizedBox(height: 12),
    Text(section.title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
    const SizedBox(height: 12),
    Card(child: Padding(padding: const EdgeInsets.all(16), child: Text(
      section.title == 'سجل التدقيق'
        ? 'سجل التدقيق غير مهيأ في قاعدة البيانات. يجب إنشاء سجل خادمي قبل عرض أحداث إدارية موثوقة.'
        : section.title == 'الدعم'
          ? 'وحدة الدعم تحتاج إلى صلاحية قراءة وواجهة خادمية للرد وتغيير حالة التذكرة. الوصول غير ممنوح حالياً في قاعدة البيانات، لذلك لن نعرض بيانات المستخدمين أو نعدك بإرسال رد غير منفذ.'
          : section.title == 'المشرفون والصلاحيات'
            ? 'يمكن التحقق من دور حسابك الحالي فقط. عرض قائمة المشرفين أو تعديل الأدوار يحتاج إلى واجهة خادمية مخصصة تحمي حساب المالك.'
            : 'هذه الوحدة ضمن التطبيق، لكن لا توجد حالياً صلاحية قراءة أو واجهة خادم آمنة لهذه البيانات. لن نعرض سجلات وهمية أو نسمح بتغييرات غير محمية.',
      textAlign: TextAlign.center))),
    if (section.title == 'الإعدادات' || section.title == 'المشرفون والصلاحيات')
      Card(child: ListTile(leading: const Icon(Icons.verified_user_outlined), title: const Text('حساب المشرف'), subtitle: Text('الدور الحالي: ' + role))),
  ]);
}

String _fieldLabel(String key) {
  const labels = {
    'id':'المعرّف','user_id':'معرّف المستخدم','email':'البريد الإلكتروني','display_name':'اسم العرض','phone':'الهاتف','preferred_language':'اللغة','referral_code':'رمز الإحالة','first_name':'الاسم الأول',
    'last_name':'اسم العائلة','created_at':'تاريخ الإنشاء','updated_at':'آخر تحديث','status':'الحالة',
    'title_ar':'العنوان','description_ar':'الوصف','task_type':'نوع المهمة','reward_points':'المكافأة بالنقاط',
    'is_active':'نشط','available_points':'النقاط المتاحة','reserved_points':'النقاط المحجوزة',
    'points':'النقاط','transaction_type':'نوع المعاملة','description':'الوصف','operator':'شركة الاتصالات',
    'phone_number':'رقم الهاتف','amount_mad':'المبلغ بالدرهم','points_reserved':'النقاط المحجوزة',
    'admin_note':'ملاحظة المشرف','processed_at':'تاريخ المعالجة','inviter_id':'صاحب الإحالة',
    'invitee_id':'المستخدم المحال','subject':'الموضوع','message':'الرسالة','admin_reply':'رد الدعم',
    'role':'الصلاحية','offer_name':'اسم العرض','offer_id':'معرّف العرض','transaction_id':'معرّف المعاملة',
  };
  return labels[key] ?? key;
}
