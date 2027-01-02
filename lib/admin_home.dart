import 'dart:async';
import 'dart:typed_data';
import 'dart:math' as math;
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void pushAdminDetailPage(
  BuildContext context, {
  required String title,
  required List<Widget> children,
}) {
  final inheritedTheme = Theme.of(context);
  Navigator.of(context).push<void>(MaterialPageRoute(
    builder: (routeContext) => Theme(
      data: inheritedTheme,
      child: Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: IconButton(
          tooltip: 'رجوع',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(routeContext).pop(),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: children,
        ),
      ),
    ),
    ),
  ));
}


/// Opens a long-form admin editor as a dedicated page. Small confirmations
/// continue to use showDialog so they remain lightweight.
Future<T?> showAdminPage<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  Widget pageFor(Widget content, BuildContext routeContext) {
    if (content is StatefulBuilder) {
      return StatefulBuilder(
        builder: (ctx, setInnerState) => pageFor(content.builder(ctx, setInnerState), ctx),
      );
    }
    if (content is AlertDialog) {
      final title = content.title;
      final body = content.content;
      final actions = content.actions ?? const <Widget>[];
      return Scaffold(
        appBar: AppBar(
          title: title is Text ? title : (title ?? const Text('إجراء إداري')),
          leading: IconButton(
            tooltip: 'رجوع',
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.of(routeContext).pop(),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: body ?? const SizedBox.shrink(),
          ),
        ),
        bottomNavigationBar: actions.isEmpty ? null : SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
            decoration: const BoxDecoration(
              color: Color(0xFF17243A),
              border: Border(top: BorderSide(color: Color(0xFF3B506B))),
            ),
            child: Wrap(alignment: WrapAlignment.end, spacing: 10, runSpacing: 8, children: actions),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('إجراء إداري'),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.of(routeContext).pop()),
      ),
      body: SafeArea(child: content),
    );
  }

  final inheritedTheme = Theme.of(context);
  return Navigator.of(context).push<T>(MaterialPageRoute<T>(
    builder: (routeContext) => Theme(
      data: inheritedTheme,
      child: pageFor(builder(routeContext), routeContext),
    ),
  ));
}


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
  String? analyticsInitialSection;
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
        'الدعم','المستخدمون','متجر النقاط','إشعارات التطبيق','التحكم ببطاقات العروض','المشرفون والصلاحيات','الإعدادات','مركز المخاطر'
      }.contains(s.title)).toList();
    }
    return adminSections;
  }

  Widget page(AdminSection s) {
    final key = ValueKey('${s.title}-${refreshVersion}');
    switch (s.title) {
      case 'نظرة عامة': return const SizedBox.shrink();
      case 'الدعم': return SupportTicketsPage(key: key);
      case 'المستخدمون': return UserManagementPage(role: widget.role);
      case 'مركز المخاطر': return RiskCenterPage(key: key);
      case 'متجر النقاط': return RewardCatalogAdminPage(key: key);
      case 'إشعارات التطبيق': return NotificationsPage(key: key);
      case 'Offerwall': return ProviderEventsPage(key: key, provider: 'offerwall');
      case 'TPlayAd': return ProviderEventsPage(key: key, provider: 'tplayad');
      case 'التحكم ببطاقات العروض': return OfferProviderSettingsPage(key: key, role: widget.role);
      case 'المشرفون والصلاحيات': return StaffRolesPage(key: key);
      case 'سجل التدقيق': return AuditLogsPage(key: key);
      case 'مركز الإحصائيات': return AnalyticsCenterPage(key: key, initialSection: analyticsInitialSection);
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
    return Theme(
      data: Theme.of(context).copyWith(
        scaffoldBackgroundColor: const Color(0xFF111827),
        textTheme: Theme.of(context).textTheme.apply(
          bodyColor: const Color(0xFFF8FAFC),
          displayColor: const Color(0xFFF8FAFC),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          filled: true, fillColor: Color(0xFF1D2A3D),
          contentPadding: EdgeInsets.symmetric(horizontal: 13, vertical: 14),
          labelStyle: TextStyle(color: Color(0xFFCBD5E1), fontSize: 13),
          hintStyle: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
          border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(5)), borderSide: BorderSide(color: Color(0xFF52627A))),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(5)), borderSide: BorderSide(color: Color(0xFF52627A))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(5)), borderSide: BorderSide(color: Color(0xFF60A5FA), width: 1.5)),
          errorBorder: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(5)), borderSide: BorderSide(color: Color(0xFFF87171))),
          focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(5)), borderSide: BorderSide(color: Color(0xFFF87171), width: 1.5)),
        ),
      ),
      child: Scaffold(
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
      drawer: Drawer(
        backgroundColor: const Color(0xFF17243A),
        child: SafeArea(
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF111827), Color(0xFF263449)],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.admin_panel_settings_rounded, color: Color(0xFF60A5FA), size: 36),
                    SizedBox(height: 12),
                    Text('Reward Admin', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                    SizedBox(height: 3),
                    Text('بوابة الإدارة', style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 12)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                  decoration: BoxDecoration(
                    color: const Color(0xFF263449),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFF3B506B)),
                  ),
                  child: Row(children: [
                    const Icon(Icons.verified_user_outlined, color: Color(0xFF34D399), size: 19),
                    const SizedBox(width: 9),
                    Expanded(child: Text('الصلاحية: ${widget.role}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
                  ]),
                ),
              ),
              const Divider(height: 1, color: Color(0xFF3B506B)),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 3),
                  itemBuilder: (context, i) {
                    final selected = i == index;
                    return Material(
                      color: selected ? const Color(0xFF263F60) : Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                      child: ListTile(
                        dense: true,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                          side: BorderSide(color: selected ? const Color(0xFF60A5FA) : Colors.transparent),
                        ),
                        selected: selected,
                        selectedTileColor: const Color(0xFF263F60),
                        leading: Icon(items[i].icon, color: selected ? const Color(0xFF60A5FA) : const Color(0xFFCBD5E1), size: 21),
                        title: Text(items[i].title, style: TextStyle(
                          color: selected ? Colors.white : const Color(0xFFCBD5E1),
                          fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                          fontSize: 13,
                        )),
                        onTap: () {
                          setState(() { index = i; showPlatformManagement = false; });
                          Navigator.pop(context);
                        },
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextButton.icon(
                  onPressed: () async {
                    await Supabase.instance.client.auth.signOut();
                    if (context.mounted) widget.onLogout();
                  },
                  icon: const Icon(Icons.logout_rounded, color: Color(0xFFF87171)),
                  label: const Text('تسجيل الخروج', style: TextStyle(color: Color(0xFFF87171))),
                ),
              ),
            ],
          ),
        ),
      ),
      body: showPlatformManagement
          ? PlatformManagementPage(sections: items, onSelect: (section) => setState(() { index = items.indexOf(section); showPlatformManagement = false; }))
          : index == 0
              ? OverviewPage(role: widget.role, sections: items, onSelect: (section) => setState(() => index = items.indexOf(section)), onOpenPlatform: () => setState(() => showPlatformManagement = true), onOpenAnalyticsSection: (section) => setState(() { analyticsInitialSection = section; index = items.indexWhere((item) => item.title == 'مركز الإحصائيات'); }))
              : page(s),
      ),
    );
  }
}


class HomeAnalyticsDashboard extends StatefulWidget {
  const HomeAnalyticsDashboard({super.key, required this.onOpenSection});
  final ValueChanged<String> onOpenSection;
  @override
  State<HomeAnalyticsDashboard> createState() => _HomeAnalyticsDashboardState();
}

class _HomeAnalyticsDashboardState extends State<HomeAnalyticsDashboard> {
  static const panel = Color(0xFF263449), muted = Color(0xFFCBD5E1);
  static const blue = Color(0xFF60A5FA), green = Color(0xFF34D399);
  static const purple = Color(0xFFC084FC), yellow = Color(0xFFFBBF24);
  static const sectionNames = ['المستخدمون','العروض والشركات','الإحالات','المهام','التحديات','المالية','المتجر','سلوك المستخدم'];
  String period = '7d';
  late Future<Map<String,dynamic>> future;

  @override
  void initState() { super.initState(); future = load(); }

  DateTimeRange get bounds {
    final now = DateTime.now();
    switch (period) {
      case 'today':
        final start = DateTime(now.year,now.month,now.day);
        return DateTimeRange(start:start.toUtc(),end:start.add(const Duration(days:1)).toUtc());
      case '30d':
        return DateTimeRange(start:now.subtract(const Duration(days:30)).toUtc(),end:now.toUtc());
      case 'month':
        return DateTimeRange(start:DateTime(now.year,now.month,1).toUtc(),end:now.toUtc());
      default:
        return DateTimeRange(start:now.subtract(const Duration(days:7)).toUtc(),end:now.toUtc());
    }
  }

  Future<Map<String,dynamic>> load() async {
    final range = bounds;
    final value = await Supabase.instance.client.rpc('admin_analytics_summary',params:{
      'p_start':range.start.toIso8601String(),'p_end':range.end.toIso8601String(),
    });
    return Map<String,dynamic>.from(value as Map);
  }

  Map<String,dynamic> obj(dynamic value)=>value is Map?Map<String,dynamic>.from(value):<String,dynamic>{};
  num val(dynamic value,String key){final v=value is Map?value[key]:null;return v is num?v:num.tryParse(v?.toString()??'')??0;}
  num providerTotal(dynamic value,String key){
    if(value is! List)return 0;
    return value.whereType<Map>().fold<num>(0,(sum,row)=>sum+(row[key] is num?row[key] as num:0));
  }
  String fmt(num value)=>value.toStringAsFixed(0);

  Widget stat(String label,String value,Color color,IconData icon)=>Container(
    padding:const EdgeInsets.all(11),
    decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(13),border:Border.all(color:const Color(0xFF34445B))),
    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Icon(icon,color:color,size:19),const SizedBox(height:7),
      Text(value,style:const TextStyle(color:Colors.white,fontSize:19,fontWeight:FontWeight.w900),maxLines:1,overflow:TextOverflow.ellipsis),
      const SizedBox(height:3),Text(label,style:const TextStyle(color:muted,fontSize:10,height:1.3)),
    ]));

  @override
  Widget build(BuildContext context)=>FutureBuilder<Map<String,dynamic>>(future:future,builder:(context,snapshot){
    if(snapshot.connectionState==ConnectionState.waiting&&!snapshot.hasData){
      return Container(height:100,alignment:Alignment.center,decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(15)),child:const CircularProgressIndicator());
    }
    if(snapshot.hasError){
      return Container(padding:const EdgeInsets.all(13),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(14)),
        child:Row(children:[const Expanded(child:Text('تعذر تحميل إحصائيات الصفحة الرئيسية من قاعدة البيانات.',style:TextStyle(color:muted,fontSize:12))),
          IconButton(onPressed:()=>setState(()=>future=load()),icon:const Icon(Icons.refresh,color:blue))]));
    }
    final data=snapshot.data??{};
    final users=obj(data['users']),finance=obj(data['finance']),tasks=obj(data['tasks']),referrals=obj(data['referrals']);
    final completed=providerTotal(data['providers'],'completed');
    final cards=[
      ('إجمالي الحسابات',fmt(val(users,'total')),blue,Icons.people_outline),
      ('المستخدمون النشطون',fmt(val(users,'active_period')),green,Icons.person_pin_circle_outlined),
      ('الحسابات الجديدة',fmt(val(users,'new')),purple,Icons.person_add_alt_1_outlined),
      ('إيرادات العروض', '\$' + val(finance,'gross_usd').toStringAsFixed(2),green,Icons.payments_outlined),
      ('التحويلات المكتملة',fmt(completed),blue,Icons.check_circle_outline),
      ('إنجازات المهام',fmt(val(tasks,'total_completions')),yellow,Icons.task_alt_outlined),
      ('الإحالات',fmt(val(referrals,'total')),purple,Icons.group_add_outlined),
      ('حصة التطبيق بالنقاط',fmt(val(finance,'app_share_points_recorded')),yellow,Icons.account_balance_outlined),
    ];
    final daily=data['daily'] is List?List<Map<String,dynamic>>.from(data['daily'] as List):<Map<String,dynamic>>[];
    final values=daily.map((row)=>(row['gross_usd'] is num?(row['gross_usd'] as num).toDouble():0.0)).toList();
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Container(padding:const EdgeInsets.all(13),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(15),border:Border.all(color:const Color(0xFF3B506B))),
        child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const Row(children:[Icon(Icons.insights_rounded,color:blue,size:21),SizedBox(width:8),Expanded(child:Text('ملخص إحصائيات المنصة',style:TextStyle(color:Colors.white,fontSize:15,fontWeight:FontWeight.w900)))]),
          const SizedBox(height:10),
          DropdownButtonHideUnderline(child:DropdownButton<String>(value:period,isExpanded:true,dropdownColor:panel,style:const TextStyle(color:Colors.white,fontSize:12),
            items:const[
              DropdownMenuItem(value:'today',child:Text('اليوم')),
              DropdownMenuItem(value:'7d',child:Text('آخر 7 أيام')),
              DropdownMenuItem(value:'30d',child:Text('آخر 30 يوماً')),
              DropdownMenuItem(value:'month',child:Text('هذا الشهر')),
            ],onChanged:(v){if(v!=null)setState((){period=v;future=load();});})),
          GridView.builder(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),itemCount:cards.length,
            gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,crossAxisSpacing:8,mainAxisSpacing:8,childAspectRatio:1.75),
            itemBuilder:(context,index){final item=cards[index];return stat(item.$1,item.$2,item.$3,item.$4);}),
          const SizedBox(height:12),
          const Text('مخطط أداء المنصة',style:TextStyle(color:Colors.white,fontWeight:FontWeight.w800,fontSize:13)),
          const SizedBox(height:3),
          const Text('الإيرادات المكتملة المسجلة خلال الفترة المختارة',style:TextStyle(color:muted,fontSize:10)),
          const SizedBox(height:7),
          Container(height:130,width:double.infinity,padding:const EdgeInsets.all(8),decoration:BoxDecoration(color:const Color(0xFF1D2A3D),borderRadius:BorderRadius.circular(11)),
            child:CustomPaint(painter:_AnalyticsOverviewPainter(values:values.isEmpty?[0]:values,type:'أعمدة',colors:const [blue,green,yellow,purple]))),
          const SizedBox(height:12),
          const Text('أقسام التحليلات',style:TextStyle(color:Colors.white,fontWeight:FontWeight.w800,fontSize:13)),
          const SizedBox(height:7),
          GridView.builder(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),itemCount:sectionNames.length,
            gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,crossAxisSpacing:8,mainAxisSpacing:8,childAspectRatio:2.55),
            itemBuilder:(context,index){
              const icons=[Icons.people_alt_outlined,Icons.campaign_outlined,Icons.group_add_outlined,Icons.task_alt_outlined,Icons.emoji_events_outlined,Icons.account_balance_outlined,Icons.storefront_outlined,Icons.insights_outlined];
              const colors=[blue,green,purple,yellow,Color(0xFFF472B6),green,blue,purple];
              return Material(color:const Color(0xFF1D2A3D),borderRadius:BorderRadius.circular(11),child:InkWell(borderRadius:BorderRadius.circular(11),
                onTap:()=>widget.onOpenSection(sectionNames[index]),
                child:Padding(padding:const EdgeInsets.symmetric(horizontal:10,vertical:8),child:Row(children:[
                  Icon(icons[index],color:colors[index],size:19),const SizedBox(width:7),
                  Expanded(child:Text(sectionNames[index],maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontSize:11,fontWeight:FontWeight.w700))),
                  const Icon(Icons.chevron_left,color:muted,size:17),
                ]))));
            }),
        ])),
    ]);
  });
}

class OverviewPage extends StatelessWidget {
  const OverviewPage({
    super.key,
    required this.role,
    required this.sections,
    required this.onSelect,
    required this.onOpenPlatform,
    required this.onOpenAnalyticsSection,
  });
  final String role;
  final List<AdminSection> sections;
  final ValueChanged<AdminSection> onSelect;
  final VoidCallback onOpenPlatform;
  final ValueChanged<String> onOpenAnalyticsSection;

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
        padding: const EdgeInsets.all(9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: accent, size: 19),
            const SizedBox(height: 5),
            FutureBuilder<int>(
              future: table == 'support_tickets'
                  ? Supabase.instance.client.rpc('admin_list_support_tickets', params: {}).then((v) => (v as List).length)
                  : table == 'user_risk_signals'
                      ? Supabase.instance.client.rpc('admin_risk_signals').then((v) => (v as Map)['total'] as int? ?? 0)
                      : Supabase.instance.client.from(table).count(CountOption.exact),
              builder: (context, snapshot) => Text(
                snapshot.hasError ? '—' : snapshot.hasData ? snapshot.data.toString() : '…',
                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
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
          const SizedBox(height: 12),
          const SizedBox(height: 18),
          const Text('نظرة عامة',
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 9),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 1.68,
            children: [
              _metric('إجمالي المستخدمين', 'profiles', Icons.people_outline, _blue),
              _metric('المهام', 'tasks', Icons.task_alt_outlined, const Color(0xFF34D399)),
              _metric('المعاملات', 'wallet_transactions', Icons.receipt_long_outlined, const Color(0xFFC084FC)),
              _metric('الإحالات', 'referrals', Icons.group_add_outlined, const Color(0xFFFBBF24)),
              _metric('طلبات المتجر', 'reward_redemptions', Icons.redeem_outlined, _blue),
              _metric('إنجازات المهام', 'task_completions', Icons.fact_check_outlined, const Color(0xFF34D399)),
            ],
          ),
          const SizedBox(height: 18),
          const Text('ملخص الإحصائيات',
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 9),
          if (role != 'support') ...[
            HomeAnalyticsDashboard(onOpenSection: onOpenAnalyticsSection),
            const SizedBox(height: 18),
          ],
          const Text('الأرقام تُحمّل مباشرة من قاعدة البيانات. افتح المالية والتقارير لمراجعة تفاصيل الإيرادات.',
            style: TextStyle(color: _muted, fontSize: 11, height: 1.5)),
        ],
      ),
    );
  }
}

class PlatformManagementPage extends StatefulWidget {
  const PlatformManagementPage({super.key, required this.sections, required this.onSelect});
  final List<AdminSection> sections;
  final ValueChanged<AdminSection> onSelect;

  @override
  State<PlatformManagementPage> createState() => _PlatformManagementPageState();
}

class _PlatformManagementPageState extends State<PlatformManagementPage> {
  static const _bg = Color(0xFF111827);
  static const _panel = Color(0xFF263449);
  static const _muted = Color(0xFFCBD5E1);
  static const _blue = Color(0xFF60A5FA);
  String? selectedCategory;

  static const Map<String, List<String>> _groups = {
    'إدارة المستخدمين': ['المستخدمون', 'مركز المخاطر'],
    'إدارة المهام والنشاط': ['المهام والعروض', 'إنجازات المهام', 'الإحالات'],
    'إدارة العروض والشركات': ['Offerwall', 'TPlayAd', 'التحكم ببطاقات العروض'],
    'الإدارة المالية': ['المحافظ', 'المعاملات', 'طلبات الشحن', 'متجر النقاط', 'المالية والتقارير'],
    'التواصل والإشعارات': ['الدعم', 'إشعارات التطبيق'],
    'التحليلات والتقارير': ['مركز الإحصائيات'],
    'سجل العمليات الإدارية': ['سجل التدقيق', 'المشرفون والصلاحيات', 'الإعدادات'],
  };

  static const Map<String, IconData> _icons = {
    'إدارة المستخدمين': Icons.people_alt_outlined,
    'إدارة المهام والنشاط': Icons.task_alt_outlined,
    'إدارة العروض والشركات': Icons.campaign_outlined,
    'الإدارة المالية': Icons.account_balance_wallet_outlined,
    'التواصل والإشعارات': Icons.forum_outlined,
    'التحليلات والتقارير': Icons.query_stats_outlined,
    'سجل العمليات الإدارية': Icons.history_outlined,
  };

  static const Map<String, Color> _colors = {
    'إدارة المستخدمين': Color(0xFF60A5FA),
    'إدارة المهام والنشاط': Color(0xFF34D399),
    'إدارة العروض والشركات': Color(0xFFC084FC),
    'الإدارة المالية': Color(0xFFFBBF24),
    'التواصل والإشعارات': Color(0xFF38BDF8),
    'التحليلات والتقارير': Color(0xFFF472B6),
    'سجل العمليات الإدارية': Color(0xFFCBD5E1),
  };

  static const Map<String, String> _descriptions = {
    'إدارة المستخدمين': 'الحسابات، المحافظ المرتبطة بالمستخدم، ومراجعة إشارات المخاطر.',
    'إدارة المهام والنشاط': 'إدارة المهام والإنجازات والإحالات ومراجعتها.',
    'إدارة العروض والشركات': 'متابعة مزودي العروض والتحكم في ظهور بطاقاتهم.',
    'الإدارة المالية': 'المحافظ والمعاملات وطلبات الشحن ومتجر النقاط والتقارير المالية.',
    'التواصل والإشعارات': 'متابعة تذاكر الدعم وإرسال إشعارات التطبيق.',
    'التحليلات والتقارير': 'مؤشرات المنصة والتحليل التفصيلي للفترات.',
    'سجل العمليات الإدارية': 'سجل التدقيق وإدارة صلاحيات المشرف وإعدادات الإدارة.',
  };

  List<AdminSection> _itemsFor(String category) {
    final names = _groups[category] ?? const <String>[];
    return widget.sections.where((section) => names.contains(section.title)).toList();
  }

  Widget _tile({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    String? count,
  }) {
    return Material(
      color: _panel,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFF34445B)),
          ),
          child: Row(children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withOpacity(.13),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 11),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(
                  color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800,
                )),
                const SizedBox(height: 4),
                Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _muted, fontSize: 10, height: 1.4)),
              ],
            )),
            if (count != null) ...[
              const SizedBox(width: 7),
              Text(count, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w900)),
            ],
            const SizedBox(width: 4),
            const Icon(Icons.chevron_left, color: _muted, size: 19),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleGroups = _groups.keys.where((name) => _itemsFor(name).isNotEmpty).toList();
    final selected = selectedCategory;
    final selectedItems = selected == null ? <AdminSection>[] : _itemsFor(selected);
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 900 ? 3 : 2;

    return Container(
      color: _bg,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 28),
        children: [
          if (selected == null) ...[
            const Text('إعدادات وإدارة التطبيق',
              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            const Text('اختر أحد الأقسام السبعة للوصول إلى أدواته الحالية.',
              style: TextStyle(color: _muted, fontSize: 12)),
            const SizedBox(height: 15),
            ...visibleGroups.map((name) {
              final items = _itemsFor(name);
              final color = _colors[name] ?? _blue;
              return Padding(
                padding: const EdgeInsets.only(bottom: 11),
                child: Material(
                  color: _panel,
                  borderRadius: BorderRadius.circular(6),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () => setState(() => selectedCategory = name),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 78),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), border: Border.all(color: const Color(0xFF34445B))),
                      child: Row(children: [
                        Container(width: 42, height: 42,
                          decoration: BoxDecoration(color: color.withOpacity(.13), borderRadius: BorderRadius.circular(5)),
                          child: Icon(_icons[name], color: color, size: 22)),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                          Text(name, maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 4),
                          Text(_descriptions[name] ?? '', maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: _muted, fontSize: 10, height: 1.35)),
                        ])),
                        const SizedBox(width: 10),
                        Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                          decoration: BoxDecoration(color: color.withOpacity(.12), borderRadius: BorderRadius.circular(5)),
                          child: Text('${items.length}', style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 12))),
                        const SizedBox(width: 7),
                        const Icon(Icons.chevron_left, color: _muted, size: 20),
                      ]),
                    ),
                  ),
                ),
              );
            }),
          ] else ...[
            Row(children: [
              IconButton(
                onPressed: () => setState(() => selectedCategory = null),
                icon: const Icon(Icons.arrow_forward, color: Colors.white),
                tooltip: 'العودة إلى الأقسام السبعة',
              ),
              const SizedBox(width: 4),
              Expanded(child: Text(selected,
                style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900))),
            ]),
            const SizedBox(height: 5),
            Text(_descriptions[selected] ?? '',
              style: const TextStyle(color: _muted, fontSize: 12)),
            const SizedBox(height: 14),
            ...selectedItems.map((section) {
              final color = _colors[selected] ?? _blue;
              return Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: _tile(
                  title: section.title,
                  subtitle: 'فتح صفحة الإدارة',
                  icon: section.icon,
                  color: color,
                  onTap: () => widget.onSelect(section),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}


class UserManagementPage extends StatefulWidget {
  const UserManagementPage({super.key, required this.role});
  final String role;
  @override
  State<UserManagementPage> createState() => _UserManagementPageState();
}

class _UserManagementPageState extends State<UserManagementPage> {
  static const bg = Color(0xFF111827), panel = Color(0xFF263449);
  static const muted = Color(0xFFCBD5E1), blue = Color(0xFF60A5FA);
  static const green = Color(0xFF34D399), yellow = Color(0xFFFBBF24);
  static const purple = Color(0xFFC084FC);
  final search = TextEditingController();
  String screen = 'hub';
  String profileTab = 'overview';
  String filter = 'all';
  String query = '';
  String? selectedArea;
  Map<String,dynamic>? selectedUser;
  late Future<List<Map<String,dynamic>>> usersFuture;
  late Future<Map<String,dynamic>> profileFuture;
  late Future<Map<String,dynamic>> riskFuture;

  @override
  void initState() {
    super.initState();
    usersFuture = loadUsers();
    riskFuture = loadRisk();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<List<Map<String,dynamic>>> loadUsers() async {
    final raw = await Supabase.instance.client.rpc('admin_list_users', params: {
      'p_search': null, 'p_status': 'all', 'p_limit': 500,
    });
    return List<Map<String,dynamic>>.from(raw as List);
  }

  Future<Map<String,dynamic>> loadProfile(String id) async {
    final raw = await Supabase.instance.client.rpc('admin_get_user_profile', params: {'p_user_id': id});
    return Map<String,dynamic>.from(raw as Map);
  }

  Future<Map<String,dynamic>> loadRisk() async {
    final raw = await Supabase.instance.client.rpc('admin_risk_signals');
    return Map<String,dynamic>.from(raw as Map);
  }

  void refreshAll() {
    setState(() {
      usersFuture = loadUsers();
      riskFuture = loadRisk();
      if (selectedUser != null) profileFuture = loadProfile(selectedUser!['id'].toString());
    });
  }

  void toast(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String username(Map<String,dynamic> user) {
    final value = user['username']?.toString().trim() ?? '';
    return value.isEmpty ? 'مستخدم بدون اسم' : value.startsWith('@') ? value : '@$value';
  }

  String publicId(Map<String,dynamic> user) => user['public_id']?.toString() ?? '—';
  String points(dynamic value) => (value is num ? value : num.tryParse(value?.toString() ?? '') ?? 0).toStringAsFixed(0);

  Widget sectionCard(String title, String subtitle, IconData icon, Color accent, VoidCallback onTap) {
    return Material(
      color: panel,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: Container(
          height: 86,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: const Color(0xFF34445B)),
          ),
          child: Row(children: [
            Container(width: 34,height: 34,
              decoration: BoxDecoration(color: accent.withOpacity(.14),borderRadius: BorderRadius.circular(10)),
              child: Icon(icon,color:accent,size:19)),
            const SizedBox(width:8),
            Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center,crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(title,maxLines:2,overflow:TextOverflow.ellipsis,
                style:const TextStyle(color:Colors.white,fontSize:11,fontWeight:FontWeight.w800)),
              const SizedBox(height:3),
              Text(subtitle,maxLines:2,overflow:TextOverflow.ellipsis,
                style:const TextStyle(color:muted,fontSize:9,height:1.3)),
            ])),
            const Icon(Icons.chevron_left,color:muted,size:17),
          ]),
        ),
      ),
    );
  }

  Widget pageHeader(String title, {String? subtitle, VoidCallback? onBack, Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14,12,14,10),
      child: Row(children:[
        if (onBack != null) IconButton(onPressed:onBack,icon:const Icon(Icons.arrow_forward,color:Colors.white)),
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(title,style:const TextStyle(color:Colors.white,fontSize:17,fontWeight:FontWeight.w900)),
          if (subtitle != null) Text(subtitle,style:const TextStyle(color:muted,fontSize:11)),
        ])),
        if (trailing != null) trailing,
      ]),
    );
  }

  Widget hub() {
    return Container(color:bg,child:ListView(padding:const EdgeInsets.fromLTRB(14,12,14,24),children:[
      const Text('إدارة المستخدمين',style:TextStyle(color:Colors.white,fontSize:18,fontWeight:FontWeight.w900)),
      const SizedBox(height:5),
      const Text('ابحث عن الحساب وافتح ملفه المستقل لإدارة بياناته وصلاحياته.',style:TextStyle(color:muted,fontSize:11)),
      const SizedBox(height:14),
      GridView.count(
        crossAxisCount:2,shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),
        crossAxisSpacing:8,mainAxisSpacing:8,childAspectRatio:1.9,
        children:[
          sectionCard('الحسابات والمستخدمون','بحث وفتح ملف المستخدم',Icons.people_alt_outlined,blue,()=>setState(()=>screen='accounts')),
          sectionCard('مركز المخاطر','إشارات النشاط غير المعتاد',Icons.shield_outlined,yellow,()=>setState(()=>screen='risk')),
          sectionCard('سيرة المستخدم','وثيقة تعريف شاملة من 17 قسماً',Icons.person_search_outlined,purple,()=>setState(()=>screen='resumeUsers')),
        ],
      ),
      const SizedBox(height:14),
      Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(13),border:Border.all(color:const Color(0xFF34445B))),
        child:const Text('البحث يعتمد حصراً على اسم المستخدم @username أو رقم المستخدم R000001. لا يُستخدم البريد الإلكتروني.',
          style:TextStyle(color:muted,fontSize:11,height:1.5))),
    ]));
  }

  Widget userList(bool walletMode, {bool resumeMode = false}) {
    return Container(color:bg,child:Column(children:[
      pageHeader(resumeMode?'اختيار مستخدم للسيرة':walletMode?'المحافظ والأرصدة':'الحسابات والمستخدمون',
        subtitle:resumeMode?'اختر المستخدم لفتح وثيقة سيرته ذات الأقسام الـ17':walletMode?'عرض الرصيد المتاح والمحجوز لكل مستخدم':'البحث باسم المستخدم أو رقم المستخدم',
        onBack:()=>setState(()=>screen='hub')),
      Padding(padding:const EdgeInsets.fromLTRB(14,0,14,10),child:TextField(
        controller:search,
        onChanged:(v)=>setState(()=>query=v.trim().toLowerCase().replaceFirst(RegExp(r'^@'),''))
        ,style:const TextStyle(color:Colors.white,fontSize:13),
        decoration:InputDecoration(
          hintText:'@username أو R000001',hintStyle:const TextStyle(color:muted,fontSize:12),
          prefixIcon:const Icon(Icons.search,color:blue),filled:true,fillColor:panel,
          suffixIcon:IconButton(onPressed:(){search.clear();setState(()=>query='');},icon:const Icon(Icons.close,color:muted)),
          border:const OutlineInputBorder(borderRadius:BorderRadius.all(Radius.circular(5)),borderSide:BorderSide(color:Color(0xFF52627A))),
        ),
      )),
      Padding(padding:const EdgeInsets.symmetric(horizontal:14),child:Row(children:[
        for (final item in [('all','الكل'),('active','نشط'),('blocked','محظور'),('deleted','محذوف')])
          Expanded(child:Padding(padding:const EdgeInsetsDirectional.only(end:5),child:ChoiceChip(
            label:Text(item.$2,style:const TextStyle(fontSize:10)),
            selected:filter==item.$1,
            onSelected:(_)=>setState(()=>filter=item.$1),
            selectedColor:blue.withOpacity(.25),
            backgroundColor:panel,
            labelStyle:TextStyle(color:filter==item.$1?Colors.white:muted),
            side:BorderSide(color:filter==item.$1?blue:const Color(0xFF34445B)),
            padding:EdgeInsets.zero,
          ))),
      ])),
      const SizedBox(height:8),
      Expanded(child:FutureBuilder<List<Map<String,dynamic>>>(future:usersFuture,builder:(context,snapshot){
        if(snapshot.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
        if(snapshot.hasError)return Center(child:Text('تعذر تحميل المستخدمين: ${snapshot.error}',style:const TextStyle(color:muted)));
        final rows=(snapshot.data??[]).where((row){
          final status=row['account_status']?.toString()??'active';
          final matchStatus=filter=='all'||filter==status||(filter=='active'&&status=='active');
          final q=query;
          final uname=(row['username']?.toString()??'').toLowerCase().replaceFirst(RegExp(r'^@'),'');
          final pid=(row['public_id']?.toString()??'').toLowerCase();
          return matchStatus&&(q.isEmpty||uname.contains(q)||pid.contains(q));
        }).toList();
        if(rows.isEmpty)return const Center(child:Text('لا توجد نتائج مطابقة.',style:TextStyle(color:muted)));
        return RefreshIndicator(onRefresh:()async=>setState(()=>usersFuture=loadUsers()),
          child:ListView.builder(padding:const EdgeInsets.fromLTRB(12,0,12,18),itemCount:rows.length,itemBuilder:(context,index){
            final row=rows[index];
            final status=row['account_status']?.toString()??'active';
            final blocked=status=='blocked', deleted=status=='deleted';
            return Card(color:panel,elevation:0,margin:const EdgeInsets.only(bottom:8),shape:RoundedRectangleBorder(
              borderRadius:BorderRadius.circular(13),side:const BorderSide(color:Color(0xFF34445B))),
              child:ListTile(
                onTap:()=>resumeMode?openResumeProfile(row):openProfile(row),
                leading:CircleAvatar(backgroundColor:blue.withOpacity(.14),child:Icon(Icons.person_outline,color:blue)),
                title:Text(username(row),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w800,fontSize:13)),
                subtitle:Text(walletMode?'ID: ${publicId(row)} • متاح: ${points(row['available_points'])} • محجوز: ${points(row['reserved_points'])}':'ID: ${publicId(row)} • ${row['display_name']??'—'}',
                  style:const TextStyle(color:muted,fontSize:10)),
                trailing:Column(mainAxisAlignment:MainAxisAlignment.center,crossAxisAlignment:CrossAxisAlignment.end,children:[
                  Text(deleted?'محذوف':blocked?'محظور':'نشط',style:TextStyle(color:deleted?yellow:blocked?const Color(0xFFF87171):green,fontSize:10,fontWeight:FontWeight.w800)),
                  const Icon(Icons.chevron_left,color:muted,size:17),
                ]),
              ));
          }));
      })),
    ]));
  }

  void openProfile(Map<String,dynamic> user) {
    setState((){
      selectedUser=Map<String,dynamic>.from(user);
      profileTab='overview';
      profileFuture=loadProfile(user['id'].toString());
      screen='profile';
    });
  }

  void openResumeProfile(Map<String,dynamic> user) {
    setState((){
      selectedUser=Map<String,dynamic>.from(user);
      profileFuture=loadProfile(user['id'].toString());
      screen='resume';
    });
  }

  Widget _resumeSectionPage(List<Map<String,dynamic>> sections,int index) {
    final section=sections[index];
    return Scaffold(
      appBar:AppBar(title:Text(section['title'] as String),backgroundColor:const Color(0xFF17243A),foregroundColor:Colors.white),
      body:Builder(builder:(context)=>SafeArea(child:ListView(padding:const EdgeInsets.all(14),children:[
        Row(children:[
          Icon(section['icon'] as IconData,color:blue,size:22),const SizedBox(width:9),
          Expanded(child:Text(section['title'] as String,style:const TextStyle(color:Colors.white,fontSize:17,fontWeight:FontWeight.w900))),
          Text((index+1).toString()+'/17',style:const TextStyle(color:muted,fontSize:11)),
        ]),
        const SizedBox(height:12),
        _detailCard(section['title'] as String,List<String>.from(section['lines'] as List)),
        const SizedBox(height:16),
        Row(children:[
          Expanded(child:OutlinedButton.icon(
            onPressed:index==0?null:()=>Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder:(_)=>_resumeSectionPage(sections,index-1))),
            icon:const Icon(Icons.arrow_forward),label:const Text('السابق'))),
          const SizedBox(width:10),
          Expanded(child:OutlinedButton.icon(
            onPressed:index==sections.length-1?null:()=>Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder:(_)=>_resumeSectionPage(sections,index+1))),
            icon:const Icon(Icons.arrow_back),label:const Text('التالي'))),
        ]),
      ]))),
    );
  }


  Widget resumePage() {
    return Container(color:bg,child:FutureBuilder<Map<String,dynamic>>(future:profileFuture,builder:(context,snapshot){
      if(snapshot.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
      if(snapshot.hasError)return Center(child:Text('تعذر تحميل سيرة المستخدم: ${snapshot.error}',style:const TextStyle(color:muted)));
      final data=snapshot.data??{};
      final profile=data['profile'] is Map?Map<String,dynamic>.from(data['profile']):<String,dynamic>{};
      final wallet=data['wallet'] is Map?Map<String,dynamic>.from(data['wallet']):<String,dynamic>{};
      final control=data['control'] is Map?Map<String,dynamic>.from(data['control']):<String,dynamic>{};
      List<Map<String,dynamic>> rows(String key)=>data[key] is List?List<Map<String,dynamic>>.from(data[key] as List):<Map<String,dynamic>>[];
      final tasks=rows('tasks'), referrals=rows('referrals'), transactions=rows('transactions');
      final redemptions=rows('redemptions'), verifications=rows('verifications');
      final restrictions=rows('restrictions'), securityBlocks=rows('security_blocks');
      final devices=rows('devices'), support=rows('support_tickets');
      final achievements=rows('achievements'), adminActions=rows('admin_actions'), documents=rows('documents');
      final status=control['account_status']?.toString()??'active';
      String val(dynamic x)=>x==null||x.toString().trim().isEmpty?'—':x.toString();
      List<String> mapped(List<Map<String,dynamic>> source,String Function(Map<String,dynamic>) fn,String empty)=>
        source.isEmpty?<String>[empty]:source.take(40).map(fn).toList();
      final timeline=<String>[
        if(profile['created_at']!=null)'إنشاء الحساب • '+_formatAdminDate(profile['created_at']),
        ...tasks.where((x)=>x['completed_at']!=null).map((x)=>'إنجاز مهمة: '+val(x['title_ar'])+' • '+_formatAdminDate(x['completed_at'])),
        ...referrals.where((x)=>x['created_at']!=null).map((x)=>'إحالة: '+val(x['referred_username']??x['referred_public_id'])+' • '+_formatAdminDate(x['created_at'])),
        ...transactions.where((x)=>x['created_at']!=null).map((x)=>'حركة مالية: '+val(x['transaction_type'])+' • '+_formatAdminDate(x['created_at'])),
        ...restrictions.where((x)=>x['created_at']!=null).map((x)=>'قيد خدمة: '+val(x['service_key'])+' • '+_formatAdminDate(x['created_at'])),
      ];
      final sections=<Map<String,dynamic>>[
        {'title':'بطاقة الهوية الرقمية','icon':Icons.badge_outlined,'lines':[
          'الاسم: '+username(profile),'رقم المستخدم: '+publicId(profile),'المعرّف الداخلي: '+val(profile['id']),
          'الشارة: '+val(control['badge']),'التوثيق: '+(verifications.isEmpty?'لا توجد بيانات توثيق':val(verifications.first['status']))]},
        {'title':'المعلومات الشخصية','icon':Icons.person_outline,'lines':[
          'الاسم الأول: '+val(profile['first_name']),'اسم العائلة: '+val(profile['last_name']),
          'اسم العرض: '+val(profile['display_name']),'البريد الإلكتروني: '+val(profile['email']),
          'الهاتف: '+val(profile['phone']),'الدولة: '+val(profile['country']),'المدينة: '+val(profile['city']),
          'اللغة: '+val(profile['preferred_language'])]},
        {'title':'بيانات التسجيل والانضمام','icon':Icons.how_to_reg_outlined,'lines':[
          'تاريخ التسجيل: '+_formatAdminDate(profile['created_at']),'آخر تحديث: '+_formatAdminDate(profile['updated_at']),
          'رمز الإحالة: '+val(profile['referral_code']),'آخر ظهور: '+val(profile['last_seen_at'])]},
        {'title':'الحالة العامة للحساب','icon':Icons.verified_user_outlined,'lines':[
          'حالة الحساب: '+val(status),'سبب التقييد: '+val(control['block_reason']),
          'انتهاء التقييد: '+val(control['blocked_until']),'المحفظة: '+(control['wallet_frozen']==true?'مجمّدة':'غير مجمّدة'),
          'سبب التجميد: '+val(control['wallet_freeze_reason']),'الشارة: '+val(control['badge'])]},
        {'title':'سجل النشاط والاستخدام','icon':Icons.timeline_outlined,'lines':[
          'المهام المسجلة: '+tasks.length.toString(),'الإحالات: '+referrals.length.toString(),
          'المعاملات: '+transactions.length.toString(),
          ...mapped(tasks,(x)=>val(x['title_ar'])+' • '+val(x['status'])+' • '+_formatAdminDate(x['completed_at']),'لا توجد أنشطة مهام مسجلة.')]},
        {'title':'الأجهزة والبصمة الرقمية','icon':Icons.devices_outlined,'lines':mapped(devices,(x)=>val(x['device_name']??x['device_type'])+' • '+val(x['platform'])+' • '+val(x['last_seen_at']),'لا تتوفر سجلات أجهزة في مصدر بيانات الملف الحالي.')},
        {'title':'سجل المهام والعروض','icon':Icons.task_alt_outlined,'lines':mapped(tasks,(x)=>val(x['company'])+' • '+val(x['title_ar'])+' • '+val(x['task_type'])+' • '+val(x['status'])+' • '+val(x['awarded_points'])+' نقطة','لا توجد مهام أو عروض مسجلة.')},
        {'title':'السجل المالي والمحفظة','icon':Icons.account_balance_wallet_outlined,'lines':[
          'الرصيد المتاح: '+points(wallet['available_points'])+' نقطة','الرصيد المحجوز: '+points(wallet['reserved_points'])+' نقطة',
          ...mapped(transactions,(x)=>val(x['transaction_type'])+' • '+val(x['points'])+' نقطة • '+_formatAdminDate(x['created_at']),'لا توجد معاملات مالية.'),
          ...mapped(redemptions,(x)=>'استبدال: '+val(x['title_ar'])+' • '+val(x['points_spent'])+' نقطة • '+val(x['status']),'لا توجد طلبات استبدال.')]},
        {'title':'سجل الإحالات والعلاقات','icon':Icons.group_outlined,'lines':mapped(referrals,(x)=>val(x['referred_username']??x['referred_public_id'])+' • '+val(x['status'])+' • '+_formatAdminDate(x['created_at']),'لا توجد إحالات مسجلة.')},
        {'title':'سجل الإنجازات والمكافآت','icon':Icons.emoji_events_outlined,'lines':[
          'الشارة الحالية: '+val(control['badge']),
          ...mapped(achievements,(x)=>val(x['title']??x['name'])+' • '+val(x['status'])+' • '+val(x['points'])+' نقطة','لا تتوفر سجلات إنجازات مستقلة في مصدر البيانات الحالي.')]},
        {'title':'سجل الأمان والمخاطر','icon':Icons.shield_outlined,'lines':mapped(securityBlocks,(x)=>val(x['reason'])+' • '+val(x['status'])+' • '+_formatAdminDate(x['created_at']),'لا توجد سجلات حظر أمني ضمن بيانات الملف الحالية.')},
        {'title':'سجل المخالفات والقيود','icon':Icons.gavel_outlined,'lines':mapped(restrictions,(x)=>val(x['service_key'])+' • '+val(x['reason'])+' • '+(x['revoked_at']==null?'ساري/غير محدد':'مرفوع'),'لا توجد قيود خدمات مسجلة.')},
        {'title':'سجل التواصل والدعم','icon':Icons.support_agent_outlined,'lines':mapped(support,(x)=>val(x['subject'])+' • '+val(x['status'])+' • '+_formatAdminDate(x['created_at']),'لا تتوفر تذاكر دعم ضمن مصدر بيانات الملف الحالي.')},
        {'title':'الملاحظات الإدارية','icon':Icons.sticky_note_2_outlined,'lines':['الملاحظة الحالية: '+val(control['admin_note']),'آخر تحديث: '+val(control['updated_at'])]},
        {'title':'سجل القرارات والإجراءات الإدارية','icon':Icons.fact_check_outlined,'lines':mapped(adminActions,(x)=>val(x['action'])+' • '+val(x['details'])+' • '+_formatAdminDate(x['created_at']),'لا تتوفر قائمة إجراءات إدارية تاريخية في مصدر الملف الحالي.')},
        {'title':'الوثائق والمرفقات','icon':Icons.folder_open_outlined,'lines':[
          ...mapped(documents,(x)=>val(x['name']??x['file_name'])+' • '+val(x['status']),'لا توجد مرفقات مسجلة.'),
          ...verifications.map((x)=>'طلب تحقق: '+val(x['status'])+' • '+val(x['review_reason']))]},
        {'title':'التسلسل الزمني الكامل للمستخدم','icon':Icons.history_outlined,'lines':timeline.isEmpty?<String>['لا تتوفر أحداث زمنية مسجلة.']:timeline},
      ];
      return ListView(padding:const EdgeInsets.fromLTRB(14,12,14,24),children:[
        Row(children:[
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            const Text('سيرة المستخدم',style:TextStyle(color:Colors.white,fontSize:18,fontWeight:FontWeight.w900)),
            Text(username(profile)+' • '+publicId(profile),style:const TextStyle(color:muted,fontSize:11)),
          ])),
          IconButton(onPressed:()=>setState(()=>screen='accounts'),icon:const Icon(Icons.arrow_forward,color:Colors.white)),
        ]),
        Container(padding:const EdgeInsets.all(13),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(13),border:Border.all(color:const Color(0xFF34445B))),
          child:Row(children:[
            const CircleAvatar(radius:23,backgroundColor:Color(0x223B82F6),child:Icon(Icons.person,color:blue,size:24)),
            const SizedBox(width:10),
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(username(profile),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w900,fontSize:14)),
              Text('رقم المستخدم: '+publicId(profile),style:const TextStyle(color:muted,fontSize:10)),
            ])),
            Column(crossAxisAlignment:CrossAxisAlignment.end,children:[
              Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:5),decoration:BoxDecoration(
                color:status=='active'?green.withOpacity(.13):yellow.withOpacity(.13),borderRadius:BorderRadius.circular(20)),
                child:Text(status=='active'?'نشط':status=='blocked'?'محظور':'محذوف',
                  style:TextStyle(color:status=='active'?green:yellow,fontSize:10,fontWeight:FontWeight.w800))),
              const SizedBox(height:5),
              if((control['badge']??'').toString().isNotEmpty)Text(control['badge'].toString(),style:const TextStyle(color:blue,fontSize:10,fontWeight:FontWeight.w700)),
            ]),
          ]),
        ),
        const SizedBox(height:12),
        GridView.builder(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),
          gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:3,crossAxisSpacing:8,mainAxisSpacing:8,childAspectRatio:1.02),
          itemCount:sections.length,itemBuilder:(context,index){
            final section=sections[index];
            return Material(color:panel,borderRadius:BorderRadius.circular(10),child:InkWell(
              borderRadius:BorderRadius.circular(10),
              onTap:()=>Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>_resumeSectionPage(sections,index))),
              child:Padding(padding:const EdgeInsets.all(9),child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
                Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
                  Text((index+1).toString().padLeft(2,'0'),style:const TextStyle(color:blue,fontSize:12,fontWeight:FontWeight.w900)),
                  Icon(section['icon'] as IconData,color:muted,size:17)]),
                Text(section['title'] as String,maxLines:3,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontSize:10,fontWeight:FontWeight.w800,height:1.25)),
                const Align(alignment:Alignment.bottomLeft,child:Icon(Icons.chevron_left,color:muted,size:15)),
              ])),
            ));
          }),
        const SizedBox(height:10),
        SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:()=>setState(()=>screen='actions'),
          icon:const Icon(Icons.tune,size:18),label:const Text('إجراءات المستخدم'),
          style:FilledButton.styleFrom(backgroundColor:blue,foregroundColor:bg))),
      ]);
    }));
  }


  Widget profilePage() {
    final user=selectedUser!;
    return Container(color:bg,child:FutureBuilder<Map<String,dynamic>>(future:profileFuture,builder:(context,snapshot){
      if(snapshot.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
      if(snapshot.hasError)return Center(child:Text('تعذر تحميل ملف المستخدم: ${snapshot.error}',style:const TextStyle(color:muted)));
      final data=snapshot.data??{};
      final profile=data['profile'] is Map?Map<String,dynamic>.from(data['profile']):<String,dynamic>{};
      final wallet=data['wallet'] is Map?Map<String,dynamic>.from(data['wallet']):<String,dynamic>{};
      final control=data['control'] is Map?Map<String,dynamic>.from(data['control']):<String,dynamic>{};
      final tasks=data['tasks'] is List?List<Map<String,dynamic>>.from(data['tasks']):<Map<String,dynamic>>[];
      final referrals=data['referrals'] is List?List<Map<String,dynamic>>.from(data['referrals']):<Map<String,dynamic>>[];
      final transactions=data['transactions'] is List?List<Map<String,dynamic>>.from(data['transactions']):<Map<String,dynamic>>[];
      final redemptions=data['redemptions'] is List?List<Map<String,dynamic>>.from(data['redemptions']):<Map<String,dynamic>>[];
      final verifications=data['verifications'] is List?List<Map<String,dynamic>>.from(data['verifications']):<Map<String,dynamic>>[];
      final restrictions=data['restrictions'] is List?List<Map<String,dynamic>>.from(data['restrictions']):<Map<String,dynamic>>[];
      final securityBlocks=data['security_blocks'] is List?List<Map<String,dynamic>>.from(data['security_blocks']):<Map<String,dynamic>>[];
      final accountStatus=control['account_status']?.toString()??'active';
      return ListView(padding:const EdgeInsets.only(bottom:24),children:[
        Padding(padding:const EdgeInsets.fromLTRB(14,12,14,10),child:Row(children:[
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            const Text('ملف المستخدم',style:TextStyle(color:Colors.white,fontSize:17,fontWeight:FontWeight.w900)),
            Text('${username(profile)} • ${publicId(profile)}',style:const TextStyle(color:muted,fontSize:11)),
          ])),
          IconButton(onPressed:()=>setState(()=>screen='accounts'),icon:const Icon(Icons.arrow_forward,color:Colors.white)),
        ])),
        Padding(padding:const EdgeInsets.symmetric(horizontal:14),child:Container(
          padding:const EdgeInsets.all(13),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(14),border:Border.all(color:const Color(0xFF34445B))),
          child:Row(children:[
            const CircleAvatar(radius:23,backgroundColor:Color(0x223B82F6),child:Icon(Icons.person,color:blue,size:24)),
            const SizedBox(width:10),
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(username(profile),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w900,fontSize:14)),
              Text('رقم المستخدم: ${publicId(profile)}',style:const TextStyle(color:muted,fontSize:10)),
            ])),
            Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:5),decoration:BoxDecoration(
              color:accountStatus=='active'?green.withOpacity(.13):yellow.withOpacity(.13),borderRadius:BorderRadius.circular(20)),
              child:Text(accountStatus=='active'?'نشط':accountStatus=='blocked'?'محظور':'محذوف',
                style:TextStyle(color:accountStatus=='active'?green:yellow,fontSize:10,fontWeight:FontWeight.w800))),
          ]),
        )),
        const SizedBox(height:10),
        Padding(padding:const EdgeInsets.symmetric(horizontal:14),child:Row(children:[
          for(final item in [('overview','نظرة عامة',Icons.dashboard_outlined),('account','الحساب',Icons.person_outline),('activity','النشاط',Icons.timeline_outlined),('wallet','المحفظة',Icons.account_balance_wallet_outlined)])
            Expanded(child:Padding(padding:const EdgeInsetsDirectional.only(end:5),child:OutlinedButton(
              onPressed:()=>setState(()=>profileTab=item.$1),
              style:OutlinedButton.styleFrom(
                backgroundColor:profileTab==item.$1?blue.withOpacity(.18):panel,
                foregroundColor:profileTab==item.$1?Colors.white:muted,
                side:BorderSide(color:profileTab==item.$1?blue:const Color(0xFF34445B)),
                padding:const EdgeInsets.symmetric(horizontal:3,vertical:10),
                shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(10)),
              ),
              child:Column(mainAxisSize:MainAxisSize.min,children:[
                Icon(item.$3,size:16),const SizedBox(height:3),
                Text(item.$2,style:const TextStyle(fontSize:9,fontWeight:FontWeight.w700)),
              ]),
            ))),
        ])),
        const SizedBox(height:10),
        Padding(padding:const EdgeInsets.symmetric(horizontal:14),child:_profileTabContent(
          profileTab,profile,wallet,control,tasks,referrals,transactions,redemptions,verifications,restrictions,securityBlocks)),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
          child: SizedBox(width: double.infinity, child: FilledButton.icon(
            onPressed: () => setState(() => screen = 'actions'),
            icon: const Icon(Icons.tune, size: 18),
            label: const Text('إجراءات المستخدم', style: TextStyle(fontWeight: FontWeight.w800)),
            style: FilledButton.styleFrom(backgroundColor: blue, foregroundColor: bg,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6))),
          )),
        ),
      ]);
    }));
  }

  Widget _profileTabContent(String tab,Map<String,dynamic> profile,Map<String,dynamic> wallet,
    Map<String,dynamic> control,List<Map<String,dynamic>> tasks,List<Map<String,dynamic>> referrals,
    List<Map<String,dynamic>> transactions,List<Map<String,dynamic>> redemptions,
    List<Map<String,dynamic>> verifications,List<Map<String,dynamic>> restrictions,List<Map<String,dynamic>> securityBlocks) {
    if(tab=='overview')return Column(children:[
      Row(children:[
        Expanded(child:_profileMetric('المهام',tasks.length.toString(),blue)),
        const SizedBox(width:7),Expanded(child:_profileMetric('الإحالات',referrals.length.toString(),purple)),
        const SizedBox(width:7),Expanded(child:_profileMetric('طلبات الاستبدال',redemptions.length.toString(),yellow)),
      ]),
      const SizedBox(height:8),
      Row(children:[
        Expanded(child:_profileMetric('الرصيد المتاح',points(wallet['available_points']),green)),
        const SizedBox(width:7),Expanded(child:_profileMetric('الرصيد المحجوز',points(wallet['reserved_points']),blue)),
        const SizedBox(width:7),Expanded(child:_profileMetric('إجمالي الحركات',transactions.length.toString(),purple)),
      ]),
      const SizedBox(height:9),
      _detailCard('الحالة والإدارة',[
        'الحساب: ${control['account_status']??'نشط'}',
        if((control['block_reason']??'').toString().isNotEmpty) 'سبب الحظر: ${control['block_reason']}',
        if(control['blocked_until']!=null) 'ينتهي الحظر: ${control['blocked_until']}',
        'المحفظة: ${control['wallet_frozen']==true?'مجمّدة':'نشطة'}',
        if((control['wallet_freeze_reason']??'').toString().isNotEmpty) 'سبب تجميد الرصيد: ${control['wallet_freeze_reason']}',
        'الشارة: ${control['badge']??'بدون شارة'}',
        'تاريخ التسجيل: ${profile['created_at']??'—'}',
      ]),
      if((control['admin_note']??'').toString().isNotEmpty)_detailCard('ملاحظة المشرف',[control['admin_note'].toString()]),
    ]);
    if(tab=='account')return Column(children:[
      _detailCard('بيانات الحساب',[
        'اسم المستخدم: ${username(profile)}','رقم المستخدم: ${publicId(profile)}',
        'الاسم: ${profile['first_name']??'—'} ${profile['last_name']??''}',
        'الهاتف: ${profile['phone']??'—'}','المدينة: ${profile['city']??'—'}',
        'اللغة: ${profile['preferred_language']??'—'}','رمز الإحالة: ${profile['referral_code']??'—'}',
      ]),
      _detailCard('طلبات التحقق',verifications.isEmpty?['لا توجد طلبات تحقق مسجلة.']:
        verifications.map((v)=>'${v['status']} • ${v['created_at']} • ${v['review_reason']??'—'}').toList()),
      _detailCard('قيود الخدمات',restrictions.isEmpty?['لا توجد قيود مسجلة.']:
        restrictions.map((r)=>'${r['service_key']} • ${r['reason']} • ${r['revoked_at']==null?'ساري/قد يكون منتهياً':'مرفوع'}').toList()),
    ]);
    if(tab=='activity')return Column(children:[
      _detailCard('إنجازات المهام',tasks.isEmpty?['لا توجد إنجازات.']:
        tasks.take(40).map((t)=>'${t['company']??'Reward'} • ${t['title_ar']??'مهمة'} • النوع: ${t['task_type']??'—'} • الحالة: ${t['status']} • التاريخ: ${t['completed_at']} • المكافأة: ${t['awarded_points']??0} • المخصوم: ${t['reversed_points']??0} • السبب: ${t['review_reason']??'—'}').toList()),
      _detailCard('الإحالات',referrals.isEmpty?['لا توجد إحالات.']:
        referrals.take(30).map((r)=>'${r['referred_username']??r['referred_public_id']??'مستخدم'} • ${r['status']}').toList()),
    ]);
    return Column(children:[
      Row(children:[
        Expanded(child:_profileMetric('متاح',points(wallet['available_points']),green)),
        const SizedBox(width:8),Expanded(child:_profileMetric('محجوز',points(wallet['reserved_points']),yellow)),
        const SizedBox(width:8),Expanded(child:_profileMetric('مجمّد',control['wallet_frozen']==true?'نعم':'لا',purple)),
      ]),
      const SizedBox(height:8),
      _detailCard('سجل المعاملات',transactions.isEmpty?['لا توجد معاملات.']:
        transactions.take(40).map((t)=>'${t['transaction_type']} • ${t['points']} نقطة • ${t['created_at']}').toList()),
      _detailCard('طلبات الاستبدال',redemptions.isEmpty?['لا توجد طلبات.']:
        redemptions.map((r)=>'${r['title_ar']??'مكافأة'} • ${r['points_spent']} نقطة • ${r['status']}').toList()),
    ]);
  }

  Widget _profileMetric(String title,String value,Color accent)=>Container(
    padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(12),border:Border.all(color:const Color(0xFF34445B))),
    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(value,style:TextStyle(color:accent,fontWeight:FontWeight.w900,fontSize:17),maxLines:1,overflow:TextOverflow.ellipsis),
      const SizedBox(height:3),Text(title,style:const TextStyle(color:muted,fontSize:9),maxLines:2),
    ]));

  Widget _detailCard(String title,List<String> lines)=>Container(
    width:double.infinity,margin:const EdgeInsets.only(bottom:8),padding:const EdgeInsets.all(12),
    decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(13),border:Border.all(color:const Color(0xFF34445B))),
    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(title,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w800,fontSize:12)),
      const Divider(color:Color(0xFF34445B),height:15),
      ...lines.map((line)=>Padding(padding:const EdgeInsets.only(bottom:6),child:Text(line,style:const TextStyle(color:muted,fontSize:10,height:1.4)))),
    ]));

  Widget actionButton(String title,IconData icon,Color color,VoidCallback onTap)=>Padding(
    padding:const EdgeInsets.only(bottom:7),
    child:OutlinedButton.icon(
      onPressed:onTap,icon:Icon(icon,size:17,color:color),
      label:Align(alignment:Alignment.centerRight,child:Text(title,style:const TextStyle(fontSize:11))),
      style:OutlinedButton.styleFrom(
        foregroundColor:Colors.white,backgroundColor:const Color(0xFF1D2A3D),
        side:const BorderSide(color:Color(0xFF34445B)),
        alignment:Alignment.centerRight,padding:const EdgeInsets.symmetric(horizontal:11,vertical:11),
        shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(10)),
      ),
    ));

  Widget actionGroup(String title,IconData icon,List<Widget> children)=>Container(
    margin:const EdgeInsets.only(bottom:10),padding:const EdgeInsets.all(12),
    decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(13),border:Border.all(color:const Color(0xFF34445B))),
    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[Icon(icon,color:blue,size:18),const SizedBox(width:7),Text(title,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w900,fontSize:12))]),
      const Divider(color:Color(0xFF34445B),height:18),
      ...children,
    ]));

  Widget actionsPage() {
    final user=selectedUser!;
    final id=user['id'].toString();
    return Container(color:bg,child:ListView(padding:const EdgeInsets.fromLTRB(14,10,14,24),children:[
      pageHeader('إجراءات المستخدم',subtitle:'${username(user)} • ${publicId(user)}',onBack:()=>setState(()=>screen='profile')),
      Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(13),border:Border.all(color:const Color(0xFF34445B))),
        child:Row(children:[const Icon(Icons.person_pin,color:blue,size:22),const SizedBox(width:8),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(username(user),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w900)),
          Text('رقم المستخدم: ${publicId(user)}',style:const TextStyle(color:muted,fontSize:10)),
        ]))])),
      const SizedBox(height:10),
      actionGroup('الحساب والتوثيق',Icons.verified_user_outlined,[
        actionButton('تعديل بيانات الحساب',Icons.edit_outlined,blue,_editUser),
        actionButton('مراجعة طلب التحقق (قبول / رفض)',Icons.fact_check_outlined,green,_reviewVerification),
        actionButton('حظر استخدام الحساب (مع السماح بالدخول)',Icons.block,yellow,()=>_accountAction('block_account')),
        actionButton('رفع حظر الحساب',Icons.lock_open_outlined,green,()=>_accountAction('unblock_account')),
        actionButton('حذف الحساب مع حفظ السجلات',Icons.delete_forever_outlined,const Color(0xFFF87171),_deleteAccount),
      ]),
      actionGroup('القيود والصلاحيات',Icons.security_outlined,[
        actionButton('تقييد مهمة أو الاستبيانات أو العروض أو خدمة محددة',Icons.rule_outlined,yellow,_serviceRestriction),
        actionButton('رفع قيد عن خدمة',Icons.remove_moderator_outlined,green,_removeServiceRestriction),
        actionButton('تقييد جميع خدمات التطبيق',Icons.no_accounts_outlined,const Color(0xFFF87171),_restrictAll),
      ]),
      actionGroup('المحفظة والاستبدال',Icons.account_balance_wallet_outlined,[
        actionButton('إضافة أو خصم نقاط',Icons.add_card_outlined,green,_adjustWallet),
        actionButton('تجميد كامل الرصيد',Icons.ac_unit_outlined,yellow,()=>_walletFreeze(true)),
        actionButton('إلغاء تجميد كامل الرصيد',Icons.wb_sunny_outlined,green,()=>_walletFreeze(false)),
        actionButton('تجميد مبلغ محدد',Icons.lock_clock_outlined,yellow,_freezePartial),
        actionButton('إلغاء تجميد مبلغ محدد',Icons.lock_open_outlined,green,_unfreezePartial),
        actionButton('مراجعة طلبات الاستبدال (قبول / رفض)',Icons.redeem_outlined,blue,_manageRedemptions),
      ]),
      actionGroup('المكافآت والتواصل',Icons.card_giftcard_outlined,[
        actionButton('تعيين شارة موثّق / VIP / مؤثر / وكيل',Icons.workspace_premium_outlined,yellow,_setBadge),
        actionButton('إضافة أو تعديل ملاحظة إدارية',Icons.sticky_note_2_outlined,purple,_setNote),
      ]),
      actionGroup('الأمان والحماية',Icons.shield_outlined,[
        actionButton('تسجيل حظر جهاز',Icons.phonelink_lock_outlined,yellow,()=>_blockIdentifier('device')),
        actionButton('تسجيل حظر عنوان IP',Icons.language_outlined,yellow,()=>_blockIdentifier('ip')),
        actionButton('رفع حظر جهاز أو IP',Icons.lock_open_outlined,green,_unblockIdentifier),
        const Text('ملاحظة: حظر IP يُطبّق على طلبات العروض المتصلة عند مطابقة عنوان الشبكة. حظر الجهاز يحتاج أن يرسل تطبيق المستخدم معرف الجهاز الثابت؛ ولا يمنع هذا الإجراء تسجيل الدخول العام بحد ذاته.',style:TextStyle(color:muted,fontSize:10,height:1.4)),
      ]),
      actionGroup('السجل والتصدير',Icons.history_outlined,[
        actionButton('عرض سجل إجراءات هذا المستخدم',Icons.history,blue,_showAudit),
        actionButton('تصدير بيانات المستخدم بصيغة CSV (نسخ)',Icons.file_download_outlined,green,_exportUser),
      ]),
    ]));
  }

  Future<bool> confirm(String title,String message,{String yes='تأكيد'}) async {
    return await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(title),content:Text(message),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(yes)),
      ],
    ))??false;
  }

  Future<bool> runUserAction(String action,{Map<String,dynamic> payload=const {}}) async {
    try {
      await Supabase.instance.client.rpc('admin_user_action_v2',params:{
        'p_user_id':selectedUser!['id'],'p_action':action,'p_payload':payload,
      });
      if (mounted) {
        toast('تم تنفيذ الإجراء وتسجيله في سجل العمليات.');
        refreshAll();
      }
      return true;
    } catch(e) {
      if (mounted) toast('تعذر تنفيذ الإجراء: $e');
      return false;
    }
  }

  Future<void> _editUser() async {
    final data=(await profileFuture)['profile'] as Map;
    final first=TextEditingController(text:data['first_name']?.toString()??'');
    final last=TextEditingController(text:data['last_name']?.toString()??'');
    final phone=TextEditingController(text:data['phone']?.toString()??'');
    final city=TextEditingController(text:data['city']?.toString()??'');
    final postal=TextEditingController(text:data['postal_code']?.toString()??'');
    final ok=await showAdminPage<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('تعديل بيانات المستخدم'),
      content:SizedBox(width:430,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        TextField(controller:first,decoration:const InputDecoration(labelText:'الاسم الشخصي')),
        TextField(controller:last,decoration:const InputDecoration(labelText:'النسب')),
        TextField(controller:phone,keyboardType:TextInputType.phone,decoration:const InputDecoration(labelText:'الهاتف')),
        TextField(controller:city,decoration:const InputDecoration(labelText:'المدينة')),
        TextField(controller:postal,decoration:const InputDecoration(labelText:'الرمز البريدي')),
      ]))),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('حفظ'))],
    ))??false;
    if(ok){
      if(first.text.trim().isEmpty || last.text.trim().isEmpty) {
        toast('يرجى إدخال الاسم الشخصي والنسب.');
      } else try{
        await Supabase.instance.client.rpc('admin_update_user_profile',params:{
          'p_user_id':selectedUser!['id'],'p_first_name':first.text.trim(),'p_last_name':last.text.trim(),
          'p_phone':phone.text.trim(),'p_city':city.text.trim(),'p_postal_code':postal.text.trim(),
        });
        toast('تم تحديث بيانات الحساب.');refreshAll();
      }catch(e){toast('تعذر تعديل البيانات: $e');}
    }
    first.dispose();last.dispose();phone.dispose();city.dispose();postal.dispose();
  }

  Future<void> _adjustWallet() async {
    final amount=TextEditingController();
    final reason=TextEditingController();
    String? operation;
    String deductionReason='task';
    String? selectedRecordId;
    List<Map<String,dynamic>> taskRows=[];
    List<Map<String,dynamic>> referralRows=[];
    var availableBalance=0;
    try {
      final profile=await profileFuture;
      final wallet=Map<String,dynamic>.from(profile['wallet'] as Map? ?? const {});
      availableBalance=int.tryParse(wallet['available_points']?.toString()??'0')??0;
      taskRows=List<Map<String,dynamic>>.from(profile['tasks'] as List? ?? const [])
        .where((t)=>(['approved','rejected','credited','reversed'].contains(t['status'])) &&
          ((int.tryParse(t['awarded_points']?.toString()??'0')??0)-
           (int.tryParse(t['reversed_points']?.toString()??'0')??0))>0).toList();
      final raw=await Supabase.instance.client.rpc('admin_list_user_referrals',params:{'p_user_id':selectedUser!['id']});
      referralRows=List<Map<String,dynamic>>.from(raw as List)
        .where((r)=>(int.tryParse(r['awarded_points']?.toString()??'0')??0)-
          (int.tryParse(r['reversed_points']?.toString()??'0')??0)>0).toList();
    } catch (_) {}

    final ok=await showAdminPage<bool>(context:context,builder:(ctx)=>StatefulBuilder(
      builder:(ctx,setForm)=>AlertDialog(
        title:const Text('إدارة نقاط المستخدم'),
        content:SizedBox(width:460,child:SingleChildScrollView(child:Column(
          mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Text('الرصيد المتاح حالياً: '+availableBalance.toString()+' نقطة',
              style:const TextStyle(color:Color(0xFFCBD5E1),fontWeight:FontWeight.w700)),
            const SizedBox(height:10),
            Row(children:[
              Expanded(child:ElevatedButton.icon(
                onPressed:()=>setForm(()=>operation='add'),
                icon:const Icon(Icons.add_circle_outline),label:const Text('إضافة نقاط'),
                style:ElevatedButton.styleFrom(backgroundColor:const Color(0xFF16834A),foregroundColor:Colors.white,
                  padding:const EdgeInsets.symmetric(vertical:13),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(5))))),
              const SizedBox(width:8),
              Expanded(child:ElevatedButton.icon(
                onPressed:()=>setForm(()=>operation='deduct'),
                icon:const Icon(Icons.remove_circle_outline),label:const Text('خصم نقاط'),
                style:ElevatedButton.styleFrom(backgroundColor:const Color(0xFFB4232F),foregroundColor:Colors.white,
                  padding:const EdgeInsets.symmetric(vertical:13),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(5))))),
            ]),
            if(operation=='deduct'&&availableBalance<=0)
              const Padding(padding:EdgeInsets.only(top:8),child:Text('لا يوجد رصيد متاح للخصم حالياً.',style:TextStyle(color:Color(0xFFFBBF24),fontSize:11))),
            if(operation!=null) ...[
              const SizedBox(height:12),
              Container(padding:const EdgeInsets.all(10),
                decoration:BoxDecoration(color:const Color(0xFF172337),border:Border.all(color:const Color(0xFF52627A)),borderRadius:BorderRadius.circular(5)),
                child:Text(operation=='add'?'عملية إضافة نقاط':'عملية خصم نقاط',
                  style:TextStyle(color:operation=='add'?const Color(0xFF34D399):const Color(0xFFF87171),fontWeight:FontWeight.w800))),
              if(operation=='deduct') ...[
                const SizedBox(height:8),
                DropdownButtonFormField<String>(
                  value:deductionReason,decoration:const InputDecoration(labelText:'سبب الخصم'),
                  items:const[
                    DropdownMenuItem(value:'task',child:Text('مهمة لا تستوفي الشروط')),
                    DropdownMenuItem(value:'referral',child:Text('إحالة غير مستحقة')),
                    DropdownMenuItem(value:'provider',child:Text('مكافأة عرض غير مستحقة')),
                    DropdownMenuItem(value:'other',child:Text('سبب آخر')),
                  ],
                  onChanged:(v)=>setForm((){deductionReason=v??'other';selectedRecordId=null;amount.clear();}),
                ),
                if(deductionReason=='task'||deductionReason=='provider') ...[
                  const SizedBox(height:8),
                  if(taskRows.where((t)=>deductionReason=='provider'?t['record_type']=='provider':t['record_type']!='provider').isEmpty)
                    const Text('لا توجد سجلات مكافآت قابلة للخصم.',style:TextStyle(color:Color(0xFFFBBF24),fontSize:11))
                  else DropdownButtonFormField<String>(
                    value:selectedRecordId,isExpanded:true,
                    decoration:InputDecoration(labelText:deductionReason=='task'?'سجل المهام':'سجل العروض والشركات'),
                    items:taskRows.where((t)=>deductionReason=='provider'?t['record_type']=='provider':t['record_type']!='provider').map((t){
                      final outstanding=(int.tryParse(t['awarded_points']?.toString()??'0')??0)-(int.tryParse(t['reversed_points']?.toString()??'0')??0);
                      return DropdownMenuItem<String>(value:t['id'].toString(),
                        child:Text((t['company']??'Reward').toString()+' • '+(t['title_ar']??'مهمة').toString()+' • '+outstanding.toString()+' نقطة',maxLines:2,overflow:TextOverflow.ellipsis));
                    }).toList(),
                    onChanged:(v)=>setForm((){
                      selectedRecordId=v;
                      final rows=taskRows.where((t)=>t['id'].toString()==v);
                      if(rows.isNotEmpty){
                        final t=rows.first;
                        final outstanding=(int.tryParse(t['awarded_points']?.toString()??'0')??0)-(int.tryParse(t['reversed_points']?.toString()??'0')??0);
                        amount.text=math.min(outstanding,availableBalance).toString();
                      }
                    }),
                  ),
                  if(selectedRecordId!=null)
                    Padding(padding:const EdgeInsets.only(top:6),child:Text(
                      'سيكون الحد الأقصى للخصم '+math.min(
                        (int.tryParse(taskRows.firstWhere((t)=>t['id'].toString()==selectedRecordId)['awarded_points']?.toString()??'0')??0)-
                        (int.tryParse(taskRows.firstWhere((t)=>t['id'].toString()==selectedRecordId)['reversed_points']?.toString()??'0')??0),
                        availableBalance).toString()+' نقطة حسب الرصيد المتاح.',
                      style:const TextStyle(color:Color(0xFFFBBF24),fontSize:10))),
                ],
                if(deductionReason=='referral') ...[
                  const SizedBox(height:8),
                  if(referralRows.isEmpty)
                    const Text('لا توجد مكافآت إحالة قابلة للخصم.',style:TextStyle(color:Color(0xFFFBBF24),fontSize:11))
                  else DropdownButtonFormField<String>(
                    value:selectedRecordId,isExpanded:true,decoration:const InputDecoration(labelText:'سجل الإحالات'),
                    items:referralRows.map((r){
                      final outstanding=(int.tryParse(r['awarded_points']?.toString()??'0')??0)-(int.tryParse(r['reversed_points']?.toString()??'0')??0);
                      return DropdownMenuItem<String>(value:r['referral_id'].toString(),
                        child:Text((r['relationship']=='inviter'?'صاحب الدعوة':'المدعو')+' • '+(r['referral_status']??'').toString()+' • '+outstanding.toString()+' نقطة',maxLines:2,overflow:TextOverflow.ellipsis));
                    }).toList(),
                    onChanged:(v)=>setForm((){
                      selectedRecordId=v;
                      final rows=referralRows.where((r)=>r['referral_id'].toString()==v);
                      if(rows.isNotEmpty){
                        final r=rows.first;
                        final outstanding=(int.tryParse(r['awarded_points']?.toString()??'0')??0)-(int.tryParse(r['reversed_points']?.toString()??'0')??0);
                        amount.text=math.min(outstanding,availableBalance).toString();
                      }
                    }),
                  ),
                ],
              ],
              const SizedBox(height:8),
              TextField(controller:amount,keyboardType:TextInputType.number,
                decoration:InputDecoration(labelText:operation=='add'?'عدد النقاط المراد إضافتها':'عدد النقاط المراد خصمها')),
              const SizedBox(height:8),
              TextField(controller:reason,maxLines:3,
                decoration:InputDecoration(labelText:operation=='add'?'سبب الإضافة':'توضيح سبب الخصم')),
            ],
          ],
        ))),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),
          if(operation!=null) FilledButton(
            onPressed:()=>Navigator.pop(ctx,true),
            style:FilledButton.styleFrom(backgroundColor:operation=='add'?const Color(0xFF16834A):const Color(0xFFB4232F)),
            child:Text(operation=='add'?'تأكيد الإضافة':'تأكيد الخصم')),
        ],
      ),
    ))??false;

    if(ok){
      final value=int.tryParse(amount.text.trim());
      if(operation==null) toast('اختر إضافة النقاط أو خصمها أولاً.');
      else if(value==null||value<=0||reason.text.trim().length<5) toast('أدخل مبلغاً موجباً وسبباً لا يقل عن 5 أحرف.');
      else if(operation=='deduct'&&value>availableBalance) toast('المبلغ يتجاوز الرصيد المتاح ('+availableBalance.toString()+' نقطة).');
      else if(operation=='deduct'&&deductionReason!='other'&&selectedRecordId==null) toast('اختر السجل المرتبط بالخصم.');
      else {
        try{
          if(operation=='deduct'&&deductionReason=='task'){
            final task=taskRows.firstWhere((t)=>t['id'].toString()==selectedRecordId);
            final outstanding=(int.tryParse(task['awarded_points']?.toString()??'0')??0)-(int.tryParse(task['reversed_points']?.toString()??'0')??0);
            await Supabase.instance.client.rpc('admin_revoke_task_reward',params:{
              'p_completion_id':selectedRecordId,'p_points':value,'p_reason':reason.text.trim()});
            toast(value<outstanding?'تم خصم '+value.toString()+' نقطة؛ المتبقي '+(outstanding-value).toString()+' نقطة.':'تم خصم مكافأة المهمة بالكامل وإشعار المستخدم.');
          } else if(operation=='deduct'&&deductionReason=='provider'){
            final task=taskRows.firstWhere((t)=>t['id'].toString()==selectedRecordId);
            await Supabase.instance.client.rpc('admin_revoke_provider_reward',params:{
              'p_provider_key':task['provider_key'],'p_event_id':selectedRecordId,'p_points':value,'p_reason':reason.text.trim()});
            toast('تم استرجاع نقاط العرض وإشعار المستخدم.');
          } else if(operation=='deduct'&&deductionReason=='referral'){
            final referral=referralRows.firstWhere((r)=>r['referral_id'].toString()==selectedRecordId);
            final outstanding=(int.tryParse(referral['awarded_points']?.toString()??'0')??0)-(int.tryParse(referral['reversed_points']?.toString()??'0')??0);
            await Supabase.instance.client.rpc('admin_revoke_referral_reward',params:{
              'p_referral_id':selectedRecordId,'p_user_id':selectedUser!['id'],'p_points':value,'p_reason':reason.text.trim()});
            toast(value<outstanding?'تم خصم '+value.toString()+' نقطة من مكافأة الإحالة؛ المتبقي '+(outstanding-value).toString()+' نقطة.':'تم استرجاع مكافأة الإحالة بالكامل وإشعار المستخدم.');
          } else {
            await Supabase.instance.client.rpc('admin_adjust_user_wallet_v2',params:{
              'p_user_id':selectedUser!['id'],'p_points':operation=='add'?value:-value,'p_reason':reason.text.trim()});
            toast(operation=='add'?'تمت إضافة النقاط وإشعار المستخدم داخل التطبيق.':'تم خصم النقاط وإشعار المستخدم داخل التطبيق.');
          }
          refreshAll();
        }catch(e){toast('تعذر تنفيذ العملية: '+e.toString());}
      }
    }
    amount.dispose();reason.dispose();
  }

  Future<void> _walletFreeze(bool freeze) async {
    final reason=TextEditingController();
    final ok=await showAdminPage<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(freeze?'تجميد كامل الرصيد':'إلغاء تجميد كامل الرصيد'),
      content:Column(mainAxisSize:MainAxisSize.min,children:[
        Text(freeze?'سيتم منع استخدام المحفظة بالكامل حتى رفع التجميد.':'سيتم السماح باستخدام المحفظة مجدداً.'),
        const SizedBox(height:10),
        TextField(controller:reason,maxLines:3,decoration:const InputDecoration(labelText:'سبب الإجراء (إلزامي)')),
      ]),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(freeze?'تجميد':'رفع التجميد')),
      ],
    ))??false;
    if(ok){
      if(reason.text.trim().length<5) toast('سبب الإجراء يجب ألا يقل عن 5 أحرف.');
      else await runUserAction(freeze?'wallet_freeze':'wallet_unfreeze',payload:{'reason':reason.text.trim()});
    }
    reason.dispose();
  }

  Future<void> _freezePartial() async {
    final amount=TextEditingController();
    final reason=TextEditingController();
    final ok=await showAdminPage<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('تجميد مبلغ محدد'),
      content:Column(mainAxisSize:MainAxisSize.min,children:[
        TextField(controller:amount,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'عدد النقاط المراد تجميدها')),
        const SizedBox(height:8),
        TextField(controller:reason,maxLines:3,decoration:const InputDecoration(labelText:'سبب التجميد')),
      ]),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('تجميد المبلغ')),
      ],
    ))??false;
    if(ok){
      final value=int.tryParse(amount.text.trim());
      if(value==null||value<=0||reason.text.trim().length<5) toast('أدخل مبلغاً موجباً وسبباً لا يقل عن 5 أحرف.');
      else try{
        await Supabase.instance.client.rpc('admin_freeze_wallet_amount',params:{
          'p_user_id':selectedUser!['id'],'p_points':value,'p_reason':reason.text.trim(),
        });
        toast('تم تجميد المبلغ وإشعار المستخدم داخل التطبيق.');refreshAll();
      }catch(e){toast('تعذر تجميد المبلغ: $e');}
    }
    amount.dispose();reason.dispose();
  }

  Future<void> _unfreezePartial() async {
    final reason=TextEditingController();
    List<Map<String,dynamic>> freezes=[];
    try{
      final raw=await Supabase.instance.client.rpc('admin_list_user_wallet_freezes',params:{'p_user_id':selectedUser!['id']});
      freezes=List<Map<String,dynamic>>.from(raw as List);
    }catch(e){toast('تعذر تحميل مبالغ التجميد: $e');return;}
    if(freezes.isEmpty){toast('لا توجد مبالغ مجمدة جزئياً لهذا المستخدم.');return;}
    String? selectedId=freezes.first['id'].toString();
    final ok=await showAdminPage<bool>(context:context,builder:(ctx)=>StatefulBuilder(
      builder:(ctx,setForm)=>AlertDialog(
        title:const Text('إلغاء تجميد مبلغ'),
        content:Column(mainAxisSize:MainAxisSize.min,children:[
          DropdownButtonFormField<String>(
            value:selectedId,isExpanded:true,decoration:const InputDecoration(labelText:'المبلغ المجمد'),
            items:freezes.map((f)=>DropdownMenuItem<String>(
              value:f['id'].toString(),
              child:Text(f['frozen_points'].toString()+' نقطة • '+f['reason'].toString(),maxLines:2,overflow:TextOverflow.ellipsis),
            )).toList(),onChanged:(v)=>setForm(()=>selectedId=v),
          ),
          const SizedBox(height:8),
          TextField(controller:reason,maxLines:3,decoration:const InputDecoration(labelText:'سبب إلغاء التجميد')),
        ]),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),
          FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('إعادة المبلغ')),
        ],
      ),
    ))??false;
    if(ok){
      if(selectedId==null||reason.text.trim().length<5) toast('حدد المبلغ واكتب سبباً لا يقل عن 5 أحرف.');
      else try{
        await Supabase.instance.client.rpc('admin_unfreeze_wallet_amount',params:{
          'p_freeze_id':selectedId,'p_reason':reason.text.trim(),
        });
        toast('تمت إعادة المبلغ إلى الرصيد المتاح وإشعار المستخدم.');refreshAll();
      }catch(e){toast('تعذر إلغاء التجميد: $e');}
    }
    reason.dispose();
  }

  // Account blocking is app-level only; it must never disable Supabase sign-in.
  Future<void> _accountAction(String action) async {
    final isBlock=action=='block_account';
    String mode='temporary';
    String unit='h';
    final duration=TextEditingController(text:'24');
    final reason=TextEditingController();
    final ok=await showAdminPage<bool>(context:context,builder:(ctx)=>StatefulBuilder(
      builder:(ctx,setForm)=>AlertDialog(
        title:Text(isBlock?'حظر الحساب':'رفع حظر الحساب'),
        content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
          if(isBlock) const Padding(padding:EdgeInsets.only(bottom:10),child:Text(
            'هذا الحظر لا يمنع تسجيل الدخول. سيظهر للمستخدم تنبيه أمني مع إمكانية تقديم طعن عبر مركز الدعم، بينما تتوقف خدمات التطبيق.',
            style:TextStyle(fontSize:12,color:Colors.orange),)),
          if(isBlock) ...[
            DropdownButtonFormField<String>(
              value:mode,decoration:const InputDecoration(labelText:'نوع الحظر'),
              items:const[
                DropdownMenuItem(value:'temporary',child:Text('حظر محدد المدة')),
                DropdownMenuItem(value:'permanent',child:Text('حظر دائم حتى رفعه')),
              ],onChanged:(v)=>setForm(()=>mode=v??'temporary'),
            ),
            if(mode=='temporary') ...[
              const SizedBox(height:8),
              Row(children:[
                Expanded(child:TextField(controller:duration,keyboardType:TextInputType.number,
                  decoration:const InputDecoration(labelText:'المدة'))),
                const SizedBox(width:8),
                Expanded(child:DropdownButtonFormField<String>(
                  value:unit,decoration:const InputDecoration(labelText:'الوحدة'),
                  items:const[
                    DropdownMenuItem(value:'h',child:Text('ساعات')),
                    DropdownMenuItem(value:'d',child:Text('أيام')),
                  ],onChanged:(v)=>setForm(()=>unit=v??'h'),
                )),
              ]),
            ],
          ],
          const SizedBox(height:8),
          TextField(controller:reason,maxLines:3,decoration:InputDecoration(
            labelText:isBlock?'سبب الحظر':'سبب رفع الحظر')),
        ])),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),
          FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(isBlock?'متابعة الحظر':'رفع الحظر')),
        ],
      ),
    ))??false;
    if(!ok){duration.dispose();reason.dispose();return;}
    final reasonText=reason.text.trim();
    final value=int.tryParse(duration.text.trim());
    if(reasonText.length<5||(isBlock&&mode=='temporary'&&(value==null||value<=0||value>36500))){
      toast(isBlock?'أدخل سبباً صحيحاً ومدة بين 1 و36500.':'سبب رفع الحظر يجب ألا يقل عن 5 أحرف.');
      duration.dispose();reason.dispose();return;
    }
    if(!await confirm(isBlock?'تأكيد حظر الحساب':'تأكيد رفع الحظر',
      isBlock?(mode=='permanent'?'سيبقى الحساب محظوراً حتى رفع الحظر يدوياً.':'سيُرفع الحظر تلقائياً بعد المدة المحددة.'):'سيتم السماح للمستخدم بتسجيل الدخول مجدداً.')){
      duration.dispose();reason.dispose();return;
    }
    try{
      final body=<String,dynamic>{'user_id':selectedUser!['id'],'action':action,'reason':reasonText};
      if(isBlock){
        final hours=mode=='permanent'?876000:(unit=='d'?value!*24:value!);
        body['duration']=mode=='permanent'?'876000h':value.toString()+unit;
        if(mode=='temporary') body['blocked_until']=DateTime.now().toUtc().add(Duration(hours:hours)).toIso8601String();
      }
      final response=await Supabase.instance.client.functions.invoke('admin-user-account',body:body);
      final data=response.data;
      if(response.status>=400 || (data is Map && data['success']!=true)) throw Exception(data.toString());
      toast(isBlock?'تم حظر الحساب وإشعار المستخدم داخل التطبيق.':'تم رفع الحظر وإشعار المستخدم داخل التطبيق.');
      refreshAll();
    }catch(e){toast('تعذر تغيير حالة الحساب: $e');}
    duration.dispose();reason.dispose();
  }

  Future<void> _deleteAccount() async {
    final ok=await confirm('حذف حساب المستخدم',
      'سيتم إيقاف وصول الحساب وإخفاء بياناته الشخصية مع الاحتفاظ بالسجلات المالية والإدارية المرتبطة به. هذا حذف منطقي وليس محواً تاريخياً للسجلات.',
      yes:'حذف الحساب');
    if(!ok)return;
    try{
      await Supabase.instance.client.functions.invoke('admin-user-account',body:{
        'user_id':selectedUser!['id'],'action':'delete_account',
      });
      toast('تم تعطيل الحساب وإخفاء بياناته الشخصية مع حفظ السجلات.');
      refreshAll();
    }catch(e){toast('تعذر حذف الحساب: $e');}
  }

  // Includes independent switches for offers, store, top-ups, withdrawals, and referrals.
  Future<void> _serviceRestriction() async {
    final selected = <String>{'tasks'};
    final duration = TextEditingController(text: '24');
    final reason = TextEditingController();
    const options = <(String, String)>[
      ('app','جميع خدمات التطبيق'), ('tasks','جميع المهام'), ('surveys','الاستبيانات'),
      ('offers','العروض'), ('offerwall','Offerwall.GG'), ('cpx_research','CPX Research'),
      ('cpalead','CPAlead'), ('tplayad','TPlayAd'), ('store','المتجر بالكامل'),
      ('store:mobile_topup','شحن الهاتف'), ('store:game_topup','شحن الألعاب'),
      ('store:gift_card','بطاقات الهدايا'), ('store:voucher','القسائم'),
      ('store:subscription','الاشتراكات'), ('store:other','مكافآت رقمية أخرى'),
      ('topups','طلبات الشحن'), ('withdrawals','السحب من المحفظة'), ('referrals','الإحالات'),
      ('wallet','عمليات المحفظة والاستبدال'),
    ];
    final ok = await showAdminPage<bool>(context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setDialog) => AlertDialog(
        title: const Text('تقييد خدمة للمستخدم'),
        content: SizedBox(width: 430, child: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('اختر خدمة واحدة أو عدة خدمات'),
            const SizedBox(height: 8),
            Container(constraints: const BoxConstraints(maxHeight: 260),
              decoration: BoxDecoration(color: panel, border: Border.all(color: const Color(0xFF52627A)), borderRadius: BorderRadius.circular(5)),
              child: ListView(shrinkWrap: true, children: options.map((option) => CheckboxListTile(
                dense: true, value: selected.contains(option.$1), controlAffinity: ListTileControlAffinity.leading,
                title: Text(option.$2, style: const TextStyle(fontSize: 12)),
                onChanged: (value) => setDialog(() {
                  if (option.$1 == 'app' && value == true) { selected..clear()..add('app'); }
                  else {
                    selected.remove('app');
                    if (value == true) { selected.add(option.$1); } else { selected.remove(option.$1); }
                  }
                }),
              )).toList()),
            ),
            const SizedBox(height: 10),
            TextField(controller: duration, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'المدة بالساعات (فارغ أو 0 = دون نهاية)')),
            const SizedBox(height: 8),
            TextField(controller: reason, maxLines: 2, decoration: const InputDecoration(labelText: 'سبب التقييد')),
          ],
        ))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('تطبيق التقييد')),
        ],
      )),
    ) ?? false;
    if (ok && selected.isNotEmpty) {
      if (reason.text.trim().length < 5) {
        toast('سبب التقييد يجب ألا يقل عن 5 أحرف.');
        duration.dispose();
        reason.dispose();
        return;
      }
      final hours = int.tryParse(duration.text.trim());
      final ends = hours == null || hours <= 0 ? null : DateTime.now().toUtc().add(Duration(hours: hours)).toIso8601String();
      var allSucceeded = true;
      for (final service in selected.toList()) {
        final ok = await runUserAction('service_restrict', payload: {'service_key': service, 'reason': reason.text.trim(), 'ends_at': ends});
        allSucceeded = allSucceeded && ok;
      }
      if (mounted) toast(allSucceeded ? 'تم تطبيق قيود الخدمات المحددة.' : 'فشل تطبيق قيد واحد أو أكثر؛ راجع الرسائل أعلاه.');
    } else if (ok) { toast('اختر خدمة واحدة على الأقل.'); }
    duration.dispose();
    reason.dispose();
  }

  Future<void> _removeServiceRestriction() async {
    final selected = <String>{};
    const options = <(String, String)>[
      ('app','جميع خدمات التطبيق'), ('tasks','جميع المهام'), ('surveys','الاستبيانات'),
      ('offers','العروض'), ('offerwall','Offerwall.GG'), ('cpx_research','CPX Research'),
      ('cpalead','CPAlead'), ('tplayad','TPlayAd'), ('store','المتجر بالكامل'),
      ('store:mobile_topup','شحن الهاتف'), ('store:game_topup','شحن الألعاب'),
      ('store:gift_card','بطاقات الهدايا'), ('store:voucher','القسائم'),
      ('store:subscription','الاشتراكات'), ('store:other','مكافآت رقمية أخرى'),
      ('topups','طلبات الشحن'), ('withdrawals','السحب من المحفظة'), ('referrals','الإحالات'),
      ('wallet','عمليات المحفظة والاستبدال'),
    ];
    final ok = await showAdminPage<bool>(context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setDialog) => AlertDialog(
        title: const Text('رفع القيود عن الخدمات'),
        content: SizedBox(width: 430, child: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('حدد خدمة واحدة أو عدة خدمات لرفع القيود عنها'),
            const SizedBox(height: 8),
            Container(constraints: const BoxConstraints(maxHeight: 280),
              decoration: BoxDecoration(color: panel, border: Border.all(color: const Color(0xFF52627A)), borderRadius: BorderRadius.circular(5)),
              child: ListView(shrinkWrap: true, children: options.map((option) => CheckboxListTile(
                dense: true, value: selected.contains(option.$1), controlAffinity: ListTileControlAffinity.leading,
                title: Text(option.$2, style: const TextStyle(fontSize: 12)),
                onChanged: (value) => setDialog(() {
                  if (option.$1 == 'app' && value == true) { selected..clear()..add('app'); }
                  else {
                    selected.remove('app');
                    if (value == true) { selected.add(option.$1); } else { selected.remove(option.$1); }
                  }
                }),
              )).toList()),
            ),
          ],
        ))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('رفع القيود المحددة')),
        ],
      )),
    ) ?? false;
    if (ok && selected.isNotEmpty) {
      var allSucceeded = true;
      for (final service in selected.toList()) {
        final ok = await runUserAction('service_unrestrict', payload: {'service_key': service});
        allSucceeded = allSucceeded && ok;
      }
      if (mounted) toast(allSucceeded ? 'تم رفع القيود المحددة.' : 'تعذر رفع قيد واحد أو أكثر.');
    } else if (ok) { toast('حدد خدمة واحدة على الأقل.'); }
  }

  // The app-wide service restriction excludes sign-in and the in-app support/appeal flow.
  Future<void> _restrictAll() async {
    final reason=TextEditingController();
    final ok=await showAdminPage<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('تقييد جميع الخدمات'),
      content:Column(mainAxisSize:MainAxisSize.min,children:[
        const Text('سيتم تعطيل العروض والمهام والاستبيانات والمتجر والسحب وعمليات المحفظة، مع بقاء تسجيل الدخول ومركز الدعم وتقديم الطعن متاحة.'),
        const SizedBox(height:10),
        TextField(controller:reason,maxLines:3,decoration:const InputDecoration(labelText:'سبب التقييد')),
      ]),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('تقييد'))],
    ))??false;
    if(ok) {
      if(reason.text.trim().length<5) toast('سبب التقييد يجب ألا يقل عن 5 أحرف.');
      else await runUserAction('service_restrict',payload:{'service_key':'app','reason':reason.text.trim(),'ends_at':null});
    }
    reason.dispose();
  }

  Future<void> _reviewVerification() async {
    final data=await profileFuture;
    final rows=data['verifications'] is List?List<Map<String,dynamic>>.from(data['verifications']):<Map<String,dynamic>>[];
    final pending=rows.where((r)=>r['status']=='pending').toList();
    if(pending.isEmpty){toast('لا يوجد طلب تحقق معلق لهذا المستخدم.');return;}
    final request=pending.first;
    String? frontUrl,backUrl;
    if(request['images_deleted_at']==null){
      try{
        final storage=Supabase.instance.client.storage.from('identity-documents');
        final frontPath=request['front_image_path']?.toString()??'';
        final backPath=request['back_image_path']?.toString()??'';
        if(frontPath.isNotEmpty)frontUrl=await storage.createSignedUrl(frontPath,300);
        if(backPath.isNotEmpty)backUrl=await storage.createSignedUrl(backPath,300);
      }catch(e){toast('تعذر فتح صور وثائق الهوية: $e');}
    }
    String status='approved';
    final reason=TextEditingController();
    final ok=await showAdminPage<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setDialog)=>AlertDialog(
      title:const Text('مراجعة توثيق الهوية'),
      content:SizedBox(width:520,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        Text('تاريخ الطلب: ${request['created_at']}'),
        if(request['images_deleted_at']!=null)
          const Padding(padding:EdgeInsets.all(12),child:Text('تم حذف صور الوثائق وفق سياسة الاحتفاظ؛ لا يمكن معاينتها الآن.')),
        if(frontUrl!=null)Column(children:[
          const Text('الوجه الأمامي',style:TextStyle(fontWeight:FontWeight.w700)),
          const SizedBox(height:5),ClipRRect(borderRadius:BorderRadius.circular(10),child:Image.network(frontUrl!,height:170,fit:BoxFit.contain)),
        ]),
        if(backUrl!=null)Column(children:[
          const SizedBox(height:8),const Text('الوجه الخلفي',style:TextStyle(fontWeight:FontWeight.w700)),
          const SizedBox(height:5),ClipRRect(borderRadius:BorderRadius.circular(10),child:Image.network(backUrl!,height:170,fit:BoxFit.contain)),
        ]),
        DropdownButtonFormField<String>(value:status,decoration:const InputDecoration(labelText:'القرار'),
          items:const[
            DropdownMenuItem(value:'approved',child:Text('قبول التوثيق')),
            DropdownMenuItem(value:'rejected',child:Text('رفض التوثيق')),
          ],onChanged:(v)=>setDialog(()=>status=v??'approved')),
        TextField(controller:reason,maxLines:3,decoration:const InputDecoration(labelText:'سبب الرفض / ملاحظة')),
      ]))),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('حفظ القرار')),
      ],
    )))??false;
    if(ok) {
      if(status=='rejected' && reason.text.trim().length<3) {
        toast('سبب الرفض يجب ألا يقل عن 3 أحرف.');
      } else {
        await runUserAction('verification_review',payload:{
          'verification_id':request['id'],'status':status,'reason':reason.text.trim(),
        });
      }
    }
    reason.dispose();
  }

  Future<void> _manageRedemptions() async {
    final data=await profileFuture;
    final rows=data['redemptions'] is List?List<Map<String,dynamic>>.from(data['redemptions']):<Map<String,dynamic>>[];
    final pending=rows.where((r)=>r['status']=='pending').toList();
    if(pending.isEmpty){toast('لا توجد طلبات استبدال معلقة.');return;}
    final chosen=await showAdminPage<Map<String,dynamic>>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('طلبات الاستبدال المعلقة'),
      content:SizedBox(width:430,child:Column(mainAxisSize:MainAxisSize.min,children:pending.map((r)=>ListTile(
        title:Text(r['title_ar']?.toString()??'مكافأة'),
        subtitle:Text('${r['points_spent']} نقطة • ${r['created_at']}'),
        onTap:()=>Navigator.pop(ctx,r),
      )).toList())),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('إغلاق'))],
    ));
    if(chosen==null)return;
    final action=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('قرار طلب الاستبدال'),
      content:Text(chosen['title_ar']?.toString()??'طلب استبدال'),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('إلغاء')),
        TextButton(onPressed:()=>Navigator.pop(ctx,'reject'),child:const Text('رفض وإرجاع النقاط')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,'approve'),child:const Text('قبول')),
      ],
    ));
    if(action==null)return;
    final note=TextEditingController();
    if(action=='reject'){
      final ok=await showAdminPage<bool>(context:context,builder:(ctx)=>AlertDialog(
        title:const Text('سبب الرفض'),
        content:TextField(controller:note,maxLines:3,decoration:const InputDecoration(labelText:'ملاحظة الرفض')),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),
          FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('تأكيد الرفض'))],
      ))??false;
      if(!ok){note.dispose();return;}
    }
    try{
      await Supabase.instance.client.rpc('admin_process_reward_redemption',params:{
        'p_redemption_id':chosen['id'],'p_action':action,'p_admin_note':note.text.trim().isEmpty?null:note.text.trim(),
      });
      toast('تم تحديث طلب الاستبدال.');refreshAll();
    }catch(e){toast('تعذر معالجة طلب الاستبدال: $e');}
    note.dispose();
  }

  Future<void> _setBadge() async {
    String badge='none';
    final ok=await showAdminPage<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setDialog)=>AlertDialog(
      title:const Text('تعيين شارة المستخدم'),
      content:DropdownButtonFormField<String>(value:badge,decoration:const InputDecoration(labelText:'النوع'),
        items:const[
          DropdownMenuItem(value:'none',child:Text('بدون شارة')),
          DropdownMenuItem(value:'verified',child:Text('موثّق')),
          DropdownMenuItem(value:'vip',child:Text('VIP')),
          DropdownMenuItem(value:'influencer',child:Text('مؤثر')),
          DropdownMenuItem(value:'agent',child:Text('وكيل')),
        ],onChanged:(v)=>setDialog(()=>badge=v??'none')),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('حفظ الشارة'))],
    )))??false;
    if(ok)await runUserAction('badge_set',payload:{'badge':badge});
  }

  Future<void> _setNote() async {
    final data=await profileFuture;
    final control=data['control'] is Map?Map<String,dynamic>.from(data['control']):<String,dynamic>{};
    final note=TextEditingController(text:control['admin_note']?.toString()??'');
    final ok=await showAdminPage<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('ملاحظة إدارية'),
      content:TextField(controller:note,maxLines:5,maxLength:2000,decoration:const InputDecoration(labelText:'ملاحظة داخلية لا تظهر للمستخدم')),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('حفظ'))],
    ))??false;
    if(ok)await runUserAction('note_set',payload:{'note':note.text.trim()});
    note.dispose();
  }

  Future<void> _blockIdentifier(String type) async {
    final identifier=TextEditingController(),reason=TextEditingController();
    final ok=await showAdminPage<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(type=='ip'?'تسجيل حظر عنوان IP':'تسجيل حظر جهاز'),
      content:SizedBox(width:430,child:Column(mainAxisSize:MainAxisSize.min,children:[
        TextField(controller:identifier,decoration:InputDecoration(labelText:type=='ip'?'عنوان IP':'معرّف الجهاز')),
        TextField(controller:reason,maxLines:2,decoration:const InputDecoration(labelText:'سبب الحظر')),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('تسجيل الحظر'))],
    ))??false;
    if(ok) {
      if(identifier.text.trim().length<3 || identifier.text.trim().length>255 || reason.text.trim().length<5) {
        toast('أدخل معرفاً صحيحاً وسبب حظر لا يقل عن 5 أحرف.');
      } else {
        await runUserAction('identifier_block',payload:{
          'identifier_type':type,'identifier':identifier.text.trim(),'reason':reason.text.trim(),
        });
      }
    }
    identifier.dispose();reason.dispose();
  }

  Future<void> _unblockIdentifier() async {
    final data=await profileFuture;
    final rows=data['security_blocks'] is List?List<Map<String,dynamic>>.from(data['security_blocks']):<Map<String,dynamic>>[];
    final active=rows.where((r)=>r['revoked_at']==null).toList();
    if(active.isEmpty){toast('لا توجد قيود جهاز أو IP نشطة.');return;}
    final chosen=await showAdminPage<Map<String,dynamic>>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('اختيار الحظر المراد رفعه'),
      content:SizedBox(width:430,child:Column(mainAxisSize:MainAxisSize.min,children:active.map((r)=>ListTile(
        title:Text('${r['identifier_type']} • ${r['identifier_hint']}'),
        subtitle:Text(r['reason']?.toString()??''),
        onTap:()=>Navigator.pop(ctx,r),
      )).toList())),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('إلغاء'))],
    ));
    if(chosen!=null)await runUserAction('identifier_unblock',payload:{'block_id':chosen['id']});
  }

  Future<void> _showAudit() async {
    try{
      final raw=await Supabase.instance.client.rpc('admin_list_audit_logs',params:{'p_limit':500});
      final rows=List<Map<String,dynamic>>.from(raw as List).where((r)=>r['target_id']?.toString()==selectedUser!['id'].toString()).toList();
      if(!mounted)return;
      pushAdminDetailPage(context, title: 'سجل إجراءات المستخدم', children: [
        if(rows.isEmpty) const ListTile(title: Text('لا توجد عمليات إدارية مسجلة لهذا المستخدم.')),
        ...rows.map((r)=>Card(child: ListTile(
          title:Text(r['action']?.toString()??'إجراء'),
          subtitle:Text('${r['created_at']} • ${r['actor_role']}'),
          trailing:const Icon(Icons.history,color:Color(0xFF60A5FA),size:17),
        ))),
      ]);
    }catch(e){toast('تعذر تحميل سجل العمليات: $e');}
  }

  Future<void> _exportUser() async {
    try{
      final data=await profileFuture;
      final rows=<List<String>>[['section','field','value']];
      void addMap(String section,dynamic raw){
        if(raw is Map)for(final e in raw.entries){rows.add([section,e.key,e.value?.toString()??'']);}
      }
      addMap('profile',data['profile']);addMap('wallet',data['wallet']);addMap('control',data['control']);
      for(final key in ['transactions','tasks','referrals','redemptions','verifications','restrictions','special_tasks']){
        final list=data[key];if(list is List)for(final item in list){if(item is Map)addMap(key,item);}
      }
      String csvField(String value)=>'"'+value.replaceAll('"','""').replaceAll('\n',' ')+'"';
      final csv=rows.map((r)=>r.map(csvField).join(',')).join('\n');
      await Clipboard.setData(ClipboardData(text:csv));
      toast('تم نسخ بيانات CSV. يمكنك لصقها في ملف جداول.');
    }catch(e){toast('تعذر تجهيز التصدير: $e');}
  }

  Widget riskPage() {
    return Container(color:bg,child:FutureBuilder<Map<String,dynamic>>(future:riskFuture,builder:(context,snapshot){
      if(snapshot.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
      if(snapshot.hasError)return Center(child:Text('تعذر تحميل مركز المخاطر: ${snapshot.error}',style:const TextStyle(color:muted)));
      final data=snapshot.data??{};
      final items=data['items'] is List?List<Map<String,dynamic>>.from(data['items']):<Map<String,dynamic>>[];
      return ListView(padding:const EdgeInsets.all(14),children:[
        pageHeader('مركز المخاطر',subtitle:'إشارات للمراجعة البشرية وليست حكماً تلقائياً',onBack:()=>setState(()=>screen='hub')),
        _profileMetric('إشارات تحتاج مراجعة',points(data['total']),yellow),
        const SizedBox(height:10),
        if(items.isEmpty)_detailCard('الحالة',['لا توجد إشارات مطابقة حالياً. هذا لا يثبت خلو جميع الحسابات من المخاطر.']),
        ...items.map((item)=>Card(color:panel,child:ListTile(
          title:Text(item['reason']?.toString()??'إشارة مخاطر',style:const TextStyle(color:Colors.white,fontSize:12)),
          subtitle:Text('${item['provider']??'—'} • ${item['processing_status']??'—'} • ${item['created_at']??'—'}',style:const TextStyle(color:muted,fontSize:10)),
          trailing:Text(points(item['recent_count']),style:const TextStyle(color:yellow,fontWeight:FontWeight.w900)),
          onTap:(){
            final id=item['user_id']?.toString();
            if(id!=null)Supabase.instance.client.rpc('admin_list_users',params:{'p_search':null,'p_status':'all','p_limit':500}).then((raw){
              final list=List<Map<String,dynamic>>.from(raw as List);
              final match=list.where((u)=>u['id'].toString()==id).toList();
              if(match.isNotEmpty&&mounted)openProfile(match.first);
            });
          },
        ))),
      ]);
    }));
  }

  @override
  Widget build(BuildContext context) {
    if(!{'owner','admin'}.contains(widget.role))return const Center(child:Text('لا تملك صلاحية إدارة المستخدمين.'));
    switch(screen){
      case 'accounts':return userList(false);
      case 'resumeUsers':return userList(false,resumeMode:true);
      case 'resume':return selectedUser==null?hub():resumePage();
      case 'wallets':return userList(true);
      case 'risk':return riskPage();
      case 'profile':return selectedUser==null?hub():profilePage();
      case 'actions':return selectedUser==null?hub():actionsPage();
      default:return hub();
    }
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
        Text(title, style: const TextStyle(color: const Color(0xFF94A3B8))),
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

    final ok = await showAdminPage<bool>(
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
    final ok = await showAdminPage<bool>(context: context, builder: (ctx) => AlertDialog(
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
    final ok = await showAdminPage<bool>(context: context, builder: (ctx) => AlertDialog(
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
    final ok = await showAdminPage<bool>(context: context, builder: (ctx) => AlertDialog(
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
              onTap: () => pushAdminDetailPage(context, title: title, children: [
                ...row.entries.where((e) => e.key != 'payload' && !(widget.section.table == 'profiles' && e.key == 'id')).map((e) => Card(
                  child: ListTile(
                    title: Text(_fieldLabel(e.key)),
                    subtitle: SelectableText(_displayAdminValue(e.key, e.value)),
                  ),
                )),
              ]),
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
    final ok = await showAdminPage<bool>(context: context, builder: (ctx) =>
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
              onTap: () => pushAdminDetailPage(context, title: r['subject']?.toString() ?? 'تذكرة دعم', children: [
                Card(child: Padding(padding: const EdgeInsets.all(14), child: Text(r['message']?.toString() ?? ''))),
                if (r['admin_reply'] != null) Card(child: ListTile(title: const Text('آخر رد'), subtitle: Text(r['admin_reply'].toString()))),
                const SizedBox(height: 12),
                FilledButton.icon(onPressed: () { Navigator.pop(context); reply(r); },
                  icon: const Icon(Icons.reply), label: const Text('الرد وتحديث الحالة')),
              ])),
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
    final ok = await showAdminPage<bool>(context: context, builder: (ctx) => AlertDialog(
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
            onTap: () => pushAdminDetailPage(context, title: name, children: r.entries.map((e) => Card(
              child: ListTile(title: Text(_fieldLabel(e.key)),
                subtitle: SelectableText(e.value?.toString() ?? '—')),
            )).toList())));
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
    final ok = await showAdminPage<bool>(context: context, builder: (ctx) =>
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
    final rows = await Supabase.instance.client.from('reward_store_categories').select('category_key,title_ar,is_enabled').order('title_ar');
    return List<Map<String,dynamic>>.from(rows);
  }

  Future<void> toggleStoreCategory(Map<String,dynamic> category) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await Supabase.instance.client.rpc('admin_update_reward_store_category', params: {
        'p_category_key': category['category_key'],
        'p_is_enabled': category['is_enabled'] != true,
      });
      toast(category['is_enabled'] == true ? 'تم إيقاف التصنيف.' : 'تم تفعيل التصنيف.');
      if (mounted) setState(() => version++);
    } catch (e) {
      toast('تعذر تغيير حالة التصنيف: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> toggleRewardStore(bool enabled) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await Supabase.instance.client.rpc('admin_update_reward_store_settings', params: {
        'p_store_enabled': enabled,
      });
      toast(enabled ? 'تم تشغيل متجر المكافآت.' : 'تم إيقاف متجر المكافآت.');
      if (mounted) setState(() => version++);
    } catch (e) {
      toast('تعذر تغيير حالة المتجر: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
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
    final editableCategories = categories.where((c) => c['is_enabled'] == true || c['category_key'] == item?['category']).toList();
    if (editableCategories.isEmpty) { toast('لا توجد فئات مفعّلة للمكافآت.'); return; }
    final title = TextEditingController(text: item?['title_ar']?.toString() ?? '');
    final description = TextEditingController(text: item?['description_ar']?.toString() ?? '');
    final points = TextEditingController(text: item?['points_cost']?.toString() ?? '500');
    final stock = TextEditingController(text: item?['stock_quantity']?.toString() ?? '');
    bool active = item?['is_active'] == true;
    bool saving = false;
    String? errorMessage;
    String category = editableCategories.any((c) => c['category_key'] == item?['category'])
        ? item!['category'].toString() : editableCategories.first['category_key'].toString();
    XFile? pickedImage;
    Uint8List? previewBytes;
    String? imageUrl = item?['image_url']?.toString();

    try {
      final ok = await showAdminPage<bool>(context: context,
        builder: (ctx) => StatefulBuilder(builder: (ctx, setDialog) => AlertDialog(
          title: Text(item == null ? 'إضافة مكافأة رقمية' : 'تعديل المكافأة'),
          content: SizedBox(width: 440, child: SingleChildScrollView(child: Column(
            mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (errorMessage != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.red.withOpacity(.10), borderRadius: BorderRadius.circular(8)),
                  child: Text(errorMessage!, style: const TextStyle(color: Colors.redAccent)),
                ),
              TextField(controller: title, maxLength: 100, decoration: const InputDecoration(labelText: 'اسم المكافأة بالعربية')),
              TextField(controller: description, maxLines: 3, maxLength: 1000, decoration: const InputDecoration(labelText: 'وصف المكافأة وتفاصيلها')),
              DropdownButtonFormField<String>(
                value: category,
                decoration: const InputDecoration(labelText: 'فئة المكافأة'),
                items: editableCategories.map((c) => DropdownMenuItem<String>(value: c['category_key'].toString(), child: Text(c['title_ar']?.toString() ?? c['category_key'].toString()))).toList(),
                onChanged: saving ? null : (v) { if (v != null) setDialog(() => category = v); },
              ),
              const SizedBox(height: 12),
              const Align(alignment: Alignment.centerRight, child: Text('صورة المكافأة', style: TextStyle(fontWeight: FontWeight.w600))),
              const SizedBox(height: 8),
              Container(height: 150, decoration: BoxDecoration(color: const Color(0xFF1D2A3D), borderRadius: BorderRadius.circular(12)), alignment: Alignment.center,
                child: previewBytes != null
                  ? ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(previewBytes!, fit: BoxFit.contain, width: double.infinity, height: 150))
                  : (imageUrl != null && imageUrl!.isNotEmpty)
                    ? ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.network(imageUrl!, fit: BoxFit.contain, width: double.infinity, height: 150, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined, size: 42)))
                    : const Icon(Icons.image_outlined, size: 42, color: Color(0xFF94A3B8))),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: saving ? null : () async {
                  try {
                    final selected = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 1400);
                    if (selected != null) {
                      final bytes = await selected.readAsBytes();
                      setDialog(() { pickedImage = selected; previewBytes = bytes; errorMessage = null; });
                    }
                  } catch (e) {
                    setDialog(() => errorMessage = 'تعذر اختيار الصورة: $e');
                  }
                },
                icon: const Icon(Icons.photo_library_outlined), label: const Text('اختيار صورة من الهاتف'),
              ),
              TextField(controller: points, enabled: !saving, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'تكلفة المكافأة بالنقاط')),
              TextField(controller: stock, enabled: !saving, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الكمية (اتركها فارغة لمخزون غير محدود)')),
              const SizedBox(height: 8),
              const ListTile(contentPadding: EdgeInsets.zero, leading: Icon(Icons.lock_outline), title: Text('مكافأة رقمية — تسليم يدوي'), subtitle: Text('يتم إدخال رمز أو رابط التسليم عند معالجة طلب المستخدم.')),
              SwitchListTile(contentPadding: EdgeInsets.zero, value: active, title: const Text('نشر المكافأة للمستخدمين'), onChanged: saving ? null : (v) => setDialog(() => active = v)),
            ]))),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.of(ctx, rootNavigator: true).pop(false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: saving ? null : () async {
                final parsedPoints = int.tryParse(points.text.trim());
                final parsedStock = stock.text.trim().isEmpty ? null : int.tryParse(stock.text.trim());
                if (title.text.trim().length < 2 || title.text.trim().length > 100 || parsedPoints == null || parsedPoints <= 0 ||
                    (stock.text.trim().isNotEmpty && (parsedStock == null || parsedStock < 0))) {
                  setDialog(() => errorMessage = 'تحقق من الاسم والتكلفة والكمية قبل الحفظ.');
                  return;
                }
                setDialog(() { saving = true; errorMessage = null; });
                if (mounted) setState(() => busy = true);
                try {
                  String? savedImageUrl = imageUrl;
                  if (pickedImage != null) {
                    final ext = pickedImage!.name.split('.').last.toLowerCase();
                    if (!{'jpg','jpeg','png','webp'}.contains(ext)) {
                      throw Exception('صيغة الصورة غير مدعومة. استخدم JPG أو PNG أو WEBP.');
                    }
                    final mime = ext == 'png' ? 'image/png' : ext == 'webp' ? 'image/webp' : 'image/jpeg';
                    final path = 'catalog/${DateTime.now().microsecondsSinceEpoch}.$ext';
                    final bytes = await pickedImage!.readAsBytes();
                    await Supabase.instance.client.storage.from('reward-products').uploadBinary(
                      path, bytes, fileOptions: FileOptions(contentType: mime, upsert: false),
                    );
                    savedImageUrl = Supabase.instance.client.storage.from('reward-products').getPublicUrl(path);
                  }
                  await Supabase.instance.client.rpc('admin_upsert_reward_catalog_v2', params: {
                    'p_id': item?['id'], 'p_title_ar': title.text.trim(), 'p_description_ar': description.text.trim(),
                    'p_points_cost': parsedPoints, 'p_stock_quantity': parsedStock, 'p_image_url': savedImageUrl,
                    'p_is_active': active, 'p_category': category,
                  });
                  if (!ctx.mounted) return;
                  Navigator.of(ctx, rootNavigator: true).pop(true);
                } catch (e) {
                  if (ctx.mounted) setDialog(() => errorMessage = 'تعذر حفظ المكافأة: $e');
                } finally {
                  if (mounted) setState(() => busy = false);
                  if (ctx.mounted) setDialog(() => saving = false);
                }
              },
              child: saving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('حفظ المكافأة'),
            ),
          ],
        )));
      if (ok == true && mounted) {
        toast('تم حفظ المكافأة بنجاح.');
        setState(() => version++);
      }
    } finally {
      title.dispose(); description.dispose(); points.dispose(); stock.dispose();
    }
  }

  Future<void> addProductWizard(List<Map<String,dynamic>> categories) async {
    const products = <String, List<Map<String,String>>>{
      'gift_card': [
        {'name':'PayPal','slug':'paypal','packs':'5,10,20,25,30,35','currency':'USD'},
        {'name':'Google Play','slug':'googleplay','packs':'5,10,20,50','currency':'USD'},
        {'name':'Apple','slug':'apple','packs':'5,10,20,50','currency':'USD'},
        {'name':'PlayStation','slug':'playstation','packs':'10,20,50','currency':'USD'},
        {'name':'Steam','slug':'steam','packs':'5,10,20,50','currency':'USD'},
      ],
      'mobile_topup': [
        {'name':'Orange','slug':'orange','packs':'5,10,20,50','currency':'DH'},
        {'name':'inwi','slug':'inwi','packs':'5,10,20,50','currency':'DH'},
        {'name':'IAM','slug':'iam','packs':'5,10,20,50','currency':'DH'},
      ],
      'game_topup': [
        {'name':'PUBG Mobile','slug':'pubg','packs':'60 UC,325 UC,660 UC,1800 UC','currency':''},
        {'name':'Free Fire','slug':'garena','packs':'100 Diamonds,310 Diamonds,520 Diamonds','currency':''},
        {'name':'Roblox','slug':'roblox','packs':'400 Robux,800 Robux,1700 Robux','currency':''},
        {'name':'Mobile Legends','slug':'mobilelegends','packs':'86 Diamonds,172 Diamonds,257 Diamonds','currency':''},
      ],
      'subscription': [
        {'name':'Netflix','slug':'netflix','packs':'شهر واحد,3 أشهر,6 أشهر','currency':''},
        {'name':'Spotify','slug':'spotify','packs':'شهر واحد,3 أشهر,12 شهراً','currency':''},
        {'name':'YouTube Premium','slug':'youtube','packs':'شهر واحد,3 أشهر,12 شهراً','currency':''},
        {'name':'Canva Pro','slug':'canva','packs':'شهر واحد,3 أشهر,12 شهراً','currency':''},
      ],
    };
    const categoryNames = {
      'gift_card':'بطاقات الهدايا', 'mobile_topup':'تعبئة الهاتف',
      'game_topup':'شحن الألعاب', 'subscription':'الاشتراكات',
    };
    final available = categories.where((c) => c['is_enabled'] == true && products.containsKey(c['category_key']?.toString())).toList();
    if (available.isEmpty) { toast('لا توجد فئات مفعّلة متوافقة مع معالج إضافة المنتجات.'); return; }
    String category = available.first['category_key'].toString();
    String productName = products[category]!.first['name']!;
    List<Map<String,TextEditingController>> packs = [];
    bool saving = false;
    String? errorMessage;
    void resetPacks(String product) {
      final item = products[category]!.firstWhere((p) => p['name'] == product);
      for (final row in packs) { row['name']!.dispose(); row['points']!.dispose(); row['stock']!.dispose(); }
      packs = [item['packs']!.split(',').first].map((name) => {
        'name': TextEditingController(text: name),
        'points': TextEditingController(),
        'stock': TextEditingController(),
      }).toList();
    }
    resetPacks(productName);
    try {
      final ok = await showAdminPage<bool>(context: context, builder: (ctx) =>
        StatefulBuilder(builder: (ctx, setDialog) => AlertDialog(
          title: const Text('إضافة منتج وباقاته'),
          content: SizedBox(width: 520, child: SingleChildScrollView(child: Column(
            mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (errorMessage != null)
                Container(padding: const EdgeInsets.all(10), margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(color: Colors.red.withOpacity(.10), borderRadius: BorderRadius.circular(8)),
                  child: Text(errorMessage!, style: const TextStyle(color: Colors.redAccent))),
              const Text('1. اختر القسم', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 7),
              DropdownButtonFormField<String>(
                value: category,
                items: available.map((c) => DropdownMenuItem(
                  value: c['category_key'].toString(),
                  child: Text(c['title_ar']?.toString() ?? categoryNames[c['category_key']] ?? c['category_key'].toString()),
                )).toList(),
                onChanged: saving ? null : (value) {
                  if (value == null) return;
                  setDialog(() { category = value; productName = products[category]!.first['name']!; resetPacks(productName); errorMessage = null; });
                },
              ),
              const SizedBox(height: 15),
              const Text('2. اختر المنتج', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Wrap(spacing: 7, runSpacing: 7, children: products[category]!.map((p) => ChoiceChip(
                avatar: Image.network('https://cdn.simpleicons.org/${p['slug']}', width: 20, height: 20,
                  errorBuilder: (_, __, ___) => const Icon(Icons.card_giftcard, size: 17)),
                label: Text(p['name']!), selected: productName == p['name'],
                onSelected: saving ? null : (_) => setDialog(() { productName = p['name']!; resetPacks(productName); errorMessage = null; }),
              )).toList()),
              const SizedBox(height: 15),
              Row(children: [
                const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('3. باقات المنتج', style: TextStyle(fontWeight: FontWeight.w800)),
                  Text('حدد نقاط ومخزون كل باقة بشكل مستقل.', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                ])),
                TextButton.icon(
                  onPressed: saving ? null : () => setDialog(() => packs.add({
                    'name': TextEditingController(), 'points': TextEditingController(), 'stock': TextEditingController(),
                  })),
                  icon: const Icon(Icons.add, size: 17), label: const Text('إضافة باقة'),
                ),
              ]),
              const SizedBox(height: 8),
              ...List.generate(packs.length, (i) {
                final row = packs[i];
                return Card(margin: const EdgeInsets.only(bottom: 8), child: Padding(padding: const EdgeInsets.all(10), child: Column(children: [
                  Row(children: [
                    Expanded(child: Text('الباقة ${i + 1}', style: const TextStyle(fontWeight: FontWeight.w700))),
                    IconButton(tooltip: 'حذف الباقة',
                      onPressed: saving || packs.length == 1 ? null : () => setDialog(() {
                        final removed = packs.removeAt(i);
                        for (final c in removed.values) { c.dispose(); }
                      }),
                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent)),
                  ]),
                  TextField(controller: row['name'], enabled: !saving, decoration: const InputDecoration(labelText: 'اسم / قيمة الباقة')),
                  const SizedBox(height: 8),
                  TextField(controller: row['points'], enabled: !saving, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'النقاط المطلوبة')),
                  const SizedBox(height: 8),
                  TextField(controller: row['stock'], enabled: !saving, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المخزون (فارغ = غير محدود)')),
                ])));
              }),
              const SizedBox(height: 8),
              Row(children: [
                Image.network('https://cdn.simpleicons.org/${products[category]!.firstWhere((p) => p['name'] == productName)['slug']}', width: 25, height: 25,
                  errorBuilder: (_, __, ___) => const Icon(Icons.image_outlined)),
                const SizedBox(width: 8),
                const Expanded(child: Text('سيُضاف شعار المنتج تلقائياً لكل باقة.', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)))),
              ]),
            ],
          ))),
          actions: [
            TextButton(onPressed: saving ? null : () => Navigator.of(ctx, rootNavigator: true).pop(false), child: const Text('إلغاء')),
            FilledButton(
              onPressed: saving ? null : () async {
                final product = products[category]!.firstWhere((p) => p['name'] == productName);
                for (final row in packs) {
                  final points = int.tryParse(row['points']!.text.trim());
                  final stockText = row['stock']!.text.trim();
                  final stock = stockText.isEmpty ? null : int.tryParse(stockText);
                  if (row['name']!.text.trim().isEmpty || points == null || points <= 0 ||
                      (stockText.isNotEmpty && (stock == null || stock < 0))) {
                    setDialog(() => errorMessage = 'تحقق من اسم كل باقة والنقاط والمخزون.');
                    return;
                  }
                }
                setDialog(() { saving = true; errorMessage = null; });
                if (mounted) setState(() => busy = true);
                try {
                  for (final row in packs) {
                    final packName = row['name']!.text.trim();
                    final currency = product['currency']!.isEmpty ? '' : ' ${product['currency']}';
                    await Supabase.instance.client.rpc('admin_upsert_reward_catalog_v2', params: {
                      'p_id': null,
                      'p_title_ar': '${product['name']} - $packName$currency',
                      'p_description_ar': '${categoryNames[category] ?? category} · ${product['name']} · $packName',
                      'p_points_cost': int.parse(row['points']!.text.trim()),
                      'p_stock_quantity': row['stock']!.text.trim().isEmpty ? null : int.parse(row['stock']!.text.trim()),
                      'p_image_url': 'https://cdn.simpleicons.org/${product['slug']}',
                      'p_is_active': true, 'p_category': category,
                    });
                  }
                  if (!ctx.mounted) return;
                  Navigator.of(ctx, rootNavigator: true).pop(true);
                } catch (e) {
                  if (ctx.mounted) setDialog(() => errorMessage = 'تعذر حفظ الباقات. قد تكون بعض الباقات السابقة قد حُفظت بالفعل. التفاصيل: $e');
                } finally {
                  if (mounted) setState(() => busy = false);
                  if (ctx.mounted) setDialog(() => saving = false);
                }
              },
              child: saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('حفظ المنتج والباقات'),
            ),
          ],
        )));
      if (ok == true && mounted) { toast('تمت إضافة المنتج وباقاته.'); setState(() => version++); }
    } finally {
      for (final row in packs) { for (final c in row.values) { c.dispose(); } }
    }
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
    final ok = await showAdminPage<bool>(context: context, builder: (ctx) => AlertDialog(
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
    bool storeEnabled = true;
    String? settingsError;
    try {
      final settings = await Supabase.instance.client.from('reward_store_settings').select('store_enabled').eq('id', 1).maybeSingle();
      storeEnabled = settings == null ? true : settings['store_enabled'] == true;
    } catch (error) { settingsError = error.toString(); }
    return {'catalog': catalog, 'categories': categories, 'redemptions': redemptions, 'categoriesError': categoriesError, 'redemptionsError': redemptionsError, 'storeEnabled': storeEnabled, 'settingsError': settingsError};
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
      final settingsError = data['settingsError'] as String?;
      final storeEnabled = data['storeEnabled'] == true;
      return ListView(padding: const EdgeInsets.all(14), children: [
        if (settingsError != null) Card(color: Colors.orange.withOpacity(.10), child: Padding(padding: const EdgeInsets.all(12), child: Text('تعذر تحميل إعدادات المتجر: $settingsError'))),
        Card(child: SwitchListTile(
          value: storeEnabled,
          onChanged: busy ? null : toggleRewardStore,
          title: const Text('تشغيل متجر المكافآت', style: TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(storeEnabled ? 'المتجر متاح للمستخدمين.' : 'المتجر متوقف ولن تظهر عناصره للمستخدمين.'),
          secondary: Icon(storeEnabled ? Icons.storefront : Icons.storefront_outlined, color: storeEnabled ? Colors.green : Colors.orange),
        )),
        const Padding(padding: EdgeInsets.fromLTRB(4, 12, 4, 4), child: Text('تصنيفات المتجر', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
        ...categories.map((c) => Card(child: SwitchListTile(
          value: c['is_enabled'] == true,
          onChanged: busy ? null : (_) => toggleStoreCategory(c),
          title: Text(c['title_ar']?.toString() ?? c['category_key']?.toString() ?? ''),
          subtitle: Text(c['category_key']?.toString() ?? ''),
        ))),
        if (categoriesError != null) Card(color: Colors.orange.withOpacity(.10), child: Padding(padding: const EdgeInsets.all(12), child: Text('تعذر تحميل فئات المكافآت: $categoriesError'))),
        if (redemptionsError != null) Card(color: Colors.orange.withOpacity(.10), child: Padding(padding: const EdgeInsets.all(12), child: Text('تعذر تحميل طلبات الاستبدال، لكن يمكنك إدارة الكتالوج. التفاصيل: $redemptionsError'))),
        SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: busy ? null : () => addProductWizard(categories), icon: const Icon(Icons.add), label: const Text('إضافة منتج وباقاته'))),
        const SizedBox(height: 8),
        OutlinedButton.icon(onPressed: busy ? null : () => editReward(null, categories), icon: const Icon(Icons.add_box_outlined), label: const Text('إضافة مكافأة منفردة')),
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
          color: const Color(0xFF263449),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(text, style: const TextStyle(fontSize: 12, color: Color(0xFFF8FAFC))),
      );
}

void _showAuditDetails(BuildContext context, Map<String, dynamic> row) {
  final details = row['details'];
  final detailMap = details is Map
      ? Map<String, dynamic>.from(details)
      : <String, dynamic>{};
  final createdAt = _formatAdminDate(row['created_at']);
  pushAdminDetailPage(context, title: _auditActionLabel(row['action']?.toString()), children: [
    Card(child: Column(children: [
      _auditDetailRow('منفذ العملية', _roleLabel(row['actor_role']?.toString())),
      _auditDetailRow('نوع العنصر', _auditTargetLabel(row['target_type']?.toString())),
      if (createdAt.isNotEmpty) _auditDetailRow('التاريخ والوقت', createdAt),
      if (row['actor_user_id'] != null) _auditDetailRow('معرّف المشرف', row['actor_user_id'].toString(), selectable: true),
      if (row['target_id'] != null) _auditDetailRow('معرّف العنصر', row['target_id'].toString(), selectable: true),
    ])),
    if (detailMap.isNotEmpty) ...[
      const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Text('تفاصيل العملية', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
      ...detailMap.entries.map((entry) => Card(child: _auditDetailRow(
        _fieldLabel(entry.key), _auditValueLabel(entry.key, entry.value),
        selectable: entry.key.toLowerCase().contains('id'),
      ))),
    ] else if (details != null)
      Card(child: _auditDetailRow('التفاصيل', details.toString(), selectable: true)),
  ]);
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
  const AnalyticsCenterPage({super.key, this.initialSection});
  final String? initialSection;
  @override
  State<AnalyticsCenterPage> createState() => _AnalyticsCenterPageState();
}

class _AnalyticsCenterPageState extends State<AnalyticsCenterPage> {
  static const bg = Color(0xFF111827), panel = Color(0xFF263449);
  static const muted = Color(0xFFCBD5E1), blue = Color(0xFF60A5FA);
  static const green = Color(0xFF34D399), yellow = Color(0xFFFBBF24);
  static const purple = Color(0xFFC084FC);
  static const sections = ['المستخدمون','العروض والشركات','الإحالات','المهام','التحديات','المالية','المتجر','سلوك المستخدم'];
  static const providers = ['CPX Research','CPAlead','Offerwall.GG','TPlayAd'];
  String range = '7d', chartType = 'أعمدة';
  String? selectedSection;
  bool compare = true;
  DateTimeRange? customRange;
  late Future<Map<String,dynamic>> future;

  @override
  void initState() { super.initState(); selectedSection = widget.initialSection; future = fetch(); }

  DateTimeRange bounds() {
    final now = DateTime.now(), today = DateTime(now.year,now.month,now.day);
    DateTime start, end = now;
    switch(range) {
      case 'today': start=today; end=today.add(const Duration(days:1)); break;
      case 'yesterday': start=today.subtract(const Duration(days:1)); end=today; break;
      case '30d': start=now.subtract(const Duration(days:30)); break;
      case 'month': start=DateTime(now.year,now.month,1); break;
      case 'lastMonth': start=DateTime(now.year,now.month-1,1); end=DateTime(now.year,now.month,1); break;
      case 'year': start=DateTime(now.year,1,1); break;
      case 'custom':
        start=customRange==null?now.subtract(const Duration(days:7)):DateTime(customRange!.start.year,customRange!.start.month,customRange!.start.day);
        if(customRange!=null) end=DateTime(customRange!.end.year,customRange!.end.month,customRange!.end.day).add(const Duration(days:1));
        break;
      default: start=now.subtract(const Duration(days:7));
    }
    return DateTimeRange(start:start.toUtc(),end:end.toUtc());
  }

  Future<Map<String,dynamic>> summary(DateTimeRange period) async {
    final v=await Supabase.instance.client.rpc('admin_analytics_summary',params:{
      'p_start':period.start.toIso8601String(),'p_end':period.end.toIso8601String(),
    });
    return Map<String,dynamic>.from(v as Map);
  }

  Future<Map<String,dynamic>> fetch() async {
    final current=bounds(), duration=current.end.difference(current.start);
    final previous=DateTimeRange(start:current.start.subtract(duration),end:current.start);
    final values=await Future.wait([
      summary(current), summary(previous),
      referralPoints(current), referralPoints(previous),
    ]);
    return {'current':values[0],'previous':values[1],
      'referral_points':values[2],'previous_referral_points':values[3]};
  }

  Future<num> referralPoints(DateTimeRange period) async {
    try {
      final rows=await Supabase.instance.client.from('wallet_transactions').select('points')
        .eq('transaction_type','referral_reward')
        .gte('created_at',period.start.toIso8601String())
        .lt('created_at',period.end.toIso8601String());
      return (rows as List).fold<num>(0,(sum,row)=>sum+((row['points'] as num?)??0));
    } catch (_) {
      return 0;
    }
  }

  void reload()=>setState(()=>future=fetch());
  Future<void> pickRange() async {
    final now=DateTime.now();
    final picked=await showDateRangePicker(context:context,firstDate:DateTime(2020),lastDate:now,
      initialDateRange:customRange??DateTimeRange(start:now.subtract(const Duration(days:6)),end:now),
      helpText:'اختر فترة التحليل',saveText:'تطبيق',cancelText:'إلغاء');
    if(picked==null||!mounted)return;
    setState(() { customRange=picked; range='custom'; future=fetch(); });
  }

  Map<String,dynamic> obj(dynamic v)=>v is Map?Map<String,dynamic>.from(v):<String,dynamic>{};
  num val(dynamic m,String k){final v=m is Map?m[k]:null;return v is num?v:num.tryParse(v?.toString()??'')??0;}
  String number(num v)=>v.toStringAsFixed(0);
  String money(dynamic v)=>'\$'+val({'v':v},'v').toStringAsFixed(2);
  List<Map<String,dynamic>> providerRows(dynamic raw) {
    final found=<String,Map<String,dynamic>>{};
    if(raw is List) for(final item in raw.whereType<Map>()) {final r=Map<String,dynamic>.from(item);found[r['provider']?.toString()??'']=r;}
    return providers.map((name)=>found[name]??{'provider':name,'events':0,'completed':0,'rejected':0,'gross_usd':0,'user_points':0,'app_share_points':0}).toList();
  }
  num providerSum(dynamic raw,String key)=>providerRows(raw).fold<num>(0,(s,r)=>s+val(r,key));

  List<Map<String,dynamic>> metrics(String section,Map<String,dynamic> data) {
    final u=obj(data['users']), f=obj(data['finance']), t=obj(data['tasks']), r=obj(data['referrals']), s=obj(data['store']);
    switch(section) {
      case 'المستخدمون': return [
        {'l':'إجمالي الحسابات','v':val(u,'total')},
        {'l':'النشطون خلال الفترة','v':val(u,'active_period')},
        {'l':'الحسابات الجديدة','v':val(u,'new')}];
      case 'العروض والشركات': return [
        {'l':'إجمالي المشاركات والأحداث','v':providerSum(data['providers'],'events')},
        {'l':'التحويلات المكتملة','v':providerSum(data['providers'],'completed')},
        {'l':'المرفوضة أو غير المكتملة','v':providerSum(data['providers'],'rejected')},
        {'l':'الإيرادات المكتملة بالدولار','v':providerSum(data['providers'],'gross_usd'),'money':true},
        {'l':'نقاط مكافآت المستخدمين','v':providerSum(data['providers'],'user_points')},
        {'l':'حصة التطبيق بالنقاط','v':providerSum(data['providers'],'app_share_points')}];
      case 'الإحالات': return [
        {'l':'إجمالي الإحالات','v':val(r,'total')},{'l':'الإحالات الناجحة والمؤهلة','v':val(r,'qualified')},
        {'l':'الإحالات التي صُرفت مكافآتها','v':val(r,'rewarded')},
        {'l':'مكافآت الإحالة بالنقاط','v':data['referral_points'] is num ? data['referral_points'] : 0}];
      case 'المهام': return [
        {'l':'إجمالي الإنجازات','v':val(t,'total_completions')},{'l':'إنجازات مقبولة','v':val(t,'approved')},
        {'l':'قيد المراجعة','v':val(t,'pending')},{'l':'مرفوضة','v':val(t,'rejected')}];
      case 'المالية': return [
        {'l':'إيرادات المزودين المكتملة','v':val(f,'gross_usd'),'money':true},
        {'l':'مكافآت المستخدمين بالنقاط','v':val(f,'user_reward_points')},
        {'l':'حصة التطبيق بالنقاط المسجلة','v':val(f,'app_share_points_recorded')},
        {'l':'النقاط المتاحة في المحافظ','v':val(f,'wallet_available_points')},
        {'l':'النقاط المحجوزة','v':val(f,'wallet_reserved_points')},
        {'l':'متوسط الإيراد لكل مستخدم نشط','v':val(f,'revenue_per_active_user_usd'),'money':true}];
      case 'المتجر': return [
        {'l':'إجمالي طلبات الاستبدال','v':val(s,'redemptions')},{'l':'طلبات قيد الانتظار','v':val(s,'pending')},
        {'l':'تم التسليم','v':val(s,'fulfilled')},{'l':'مرفوضة','v':val(s,'rejected')}];
      case 'سلوك المستخدم': return [
        {'l':'نشطون خلال الفترة','v':val(u,'active_period')},{'l':'النشطون يومياً','v':val(u,'dau_at_end')},
        {'l':'النشطون خلال 30 يوماً','v':val(u,'mau_at_end')},{'l':'غير النشطين لأكثر من 30 يوماً','v':val(u,'inactive_30d')}];
      default:return [];
    }
  }

  Widget title(String text,{String? subtitle})=>Padding(padding:const EdgeInsets.only(top:18,bottom:9),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text(text,style:const TextStyle(color:Colors.white,fontSize:16,fontWeight:FontWeight.w800)),
    if(subtitle!=null)Padding(padding:const EdgeInsets.only(top:3),child:Text(subtitle,style:const TextStyle(color:muted,fontSize:11,height:1.4))),
  ]));

  Widget metricCard(String label,dynamic value,{bool isMoney=false,Color color=blue})=>Container(
    padding:const EdgeInsets.all(11),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(13),border:Border.all(color:const Color(0xFF34445B))),
    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Icon(Icons.analytics_outlined,color:color,size:19),const SizedBox(height:8),
      Text(isMoney?money(value):number(value is num?value:0),style:const TextStyle(color:Colors.white,fontSize:19,fontWeight:FontWeight.w800),maxLines:1,overflow:TextOverflow.ellipsis),
      const SizedBox(height:4),Text(label,style:const TextStyle(color:muted,fontSize:10,height:1.3)),
    ]));

  Widget chart(List<Map<String,dynamic>> rows,{double height=175})=>Container(
    padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(14),border:Border.all(color:const Color(0xFF34445B))),
    child:Column(children:[
      SizedBox(height:height,width:double.infinity,child:CustomPaint(painter:_AnalyticsOverviewPainter(
        values:rows.map((r)=>(r['v'] as num? ?? 0).toDouble()).toList(),type:chartType,
        colors:const [blue,green,yellow,purple,Color(0xFFF472B6),Color(0xFF2DD4BF),Color(0xFF93C5FD),Color(0xFFFCA5A5)]))),
      const SizedBox(height:8),Wrap(alignment:WrapAlignment.center,spacing:12,runSpacing:6,children:[
        for(var i=0;i<rows.length;i++)Row(mainAxisSize:MainAxisSize.min,children:[
          Container(width:8,height:8,decoration:BoxDecoration(shape:BoxShape.circle,color:const [blue,green,yellow,purple,Color(0xFFF472B6),Color(0xFF2DD4BF),Color(0xFF93C5FD),Color(0xFFFCA5A5)][i%8])),
          const SizedBox(width:4),Text(rows[i]['l'].toString(),style:const TextStyle(color:muted,fontSize:10)),
        ]),
      ]),
    ]));

  Widget periodControl()=>Container(
    padding:const EdgeInsets.symmetric(horizontal:10),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(12)),
    child:Row(children:[
      const Icon(Icons.calendar_month_outlined,color:blue,size:19),const SizedBox(width:7),
      Expanded(child:DropdownButtonHideUnderline(child:DropdownButton<String>(value:range,isExpanded:true,dropdownColor:panel,style:const TextStyle(color:Colors.white,fontSize:12),
        items:const[
          DropdownMenuItem(value:'today',child:Text('اليوم')),DropdownMenuItem(value:'yesterday',child:Text('أمس')),
          DropdownMenuItem(value:'7d',child:Text('آخر 7 أيام')),DropdownMenuItem(value:'30d',child:Text('آخر 30 يوماً')),
          DropdownMenuItem(value:'month',child:Text('هذا الشهر')),DropdownMenuItem(value:'lastMonth',child:Text('الشهر الماضي')),
          DropdownMenuItem(value:'year',child:Text('هذه السنة')),DropdownMenuItem(value:'custom',child:Text('فترة مخصصة'))],
        onChanged:(v){if(v==null)return;if(v=='custom'){pickRange();}else{setState(() { range=v; future=fetch(); });}}))),
      if(range=='custom')IconButton(onPressed:pickRange,icon:const Icon(Icons.edit_calendar,color:blue)),
    ]));

  Widget overview(Map<String,dynamic> data) {
    final u=obj(data['users']),f=obj(data['finance']),t=obj(data['tasks']),r=obj(data['referrals']);
    final completed=providerSum(data['providers'],'completed');
    final cards=[
      {'l':'إجمالي الحسابات','v':val(u,'total'),'c':blue},{'l':'المستخدمون النشطون','v':val(u,'active_period'),'c':green},
      {'l':'الحسابات الجديدة','v':val(u,'new'),'c':purple},{'l':'إيرادات المزودين','v':val(f,'gross_usd'),'c':green,'money':true},
      {'l':'التحويلات المكتملة','v':completed,'c':blue},{'l':'إنجازات المهام','v':val(t,'total_completions'),'c':yellow},
      {'l':'إجمالي الإحالات','v':val(r,'total'),'c':purple},{'l':'حصة التطبيق بالنقاط','v':val(f,'app_share_points_recorded'),'c':yellow},
    ];
    final daily=data['daily'] is List?List<Map<String,dynamic>>.from(data['daily'] as List):<Map<String,dynamic>>[];
    final dailyRows=daily.map((r)=>{'l':r['day']?.toString().substring(5)??'','v':val(r,'gross_usd')}).toList();
    return ListView(padding:const EdgeInsets.fromLTRB(14,14,14,28),children:[
      Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(16),border:Border.all(color:const Color(0xFF3B506B))),
        child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[Icon(Icons.insights_rounded,color:blue,size:25),SizedBox(width:9),Expanded(child:Text('مركز تحليلات منصة Reward',style:TextStyle(color:Colors.white,fontSize:18,fontWeight:FontWeight.w900)))]),
          SizedBox(height:5),Text('لوحة متابعة أداء المنصة ومؤشراتها الرئيسية.',style:TextStyle(color:muted,fontSize:11)),
        ])),
      periodControl(),
      title('نظرة عامة على الأرقام'),
      GridView.builder(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),itemCount:cards.length,
        gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,crossAxisSpacing:9,mainAxisSpacing:9,childAspectRatio:1.55),
        itemBuilder:(context,i)=>metricCard(cards[i]['l'].toString(),cards[i]['v'],isMoney:cards[i]['money']==true,color:cards[i]['c'] as Color)),
      title('مخطط أداء المنصة',subtitle:'الإيرادات المكتملة المسجلة خلال الفترة المختارة.'),
      chart(dailyRows.isEmpty?[{'l':'لا توجد بيانات','v':0}]:dailyRows,height:150),
      title('قسم التحليلات',subtitle:'اضغط على أي قسم لفتح صفحة التحليل التفصيلي.'),
      GridView.builder(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),itemCount:sections.length,
        gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,crossAxisSpacing:9,mainAxisSpacing:9,childAspectRatio:2.2),
        itemBuilder:(context,i)=>Material(color:panel,borderRadius:BorderRadius.circular(13),child:InkWell(borderRadius:BorderRadius.circular(13),
          onTap:()=>setState(() { selectedSection=sections[i]; chartType='أعمدة'; }),
          child:Container(padding:const EdgeInsets.all(11),decoration:BoxDecoration(borderRadius:BorderRadius.circular(13),border:Border.all(color:const Color(0xFF34445B))),
            child:Row(children:[Icon(const [Icons.people_alt_outlined,Icons.campaign_outlined,Icons.group_add_outlined,Icons.task_alt_outlined,Icons.emoji_events_outlined,Icons.account_balance_outlined,Icons.storefront_outlined,Icons.insights_outlined][i],
              color:const [blue,green,purple,yellow,Color(0xFFF472B6),green,blue,purple][i],size:21),const SizedBox(width:8),
              Expanded(child:Text(sections[i],style:const TextStyle(color:Colors.white,fontSize:12,fontWeight:FontWeight.w700))),
              const Icon(Icons.chevron_left,color:muted,size:18)]))))),
    ]);
  }

  Widget details(Map<String,dynamic> current,Map<String,dynamic> previous) {
    final section=selectedSection!,rows=metrics(section,current),old=metrics(section,previous);
    final oldMap={for(final r in old)r['l'].toString():r['v'] as num? ?? 0};
    final providerData=section=='العروض والشركات'?providerRows(current['providers']):<Map<String,dynamic>>[];
    return ListView(padding:const EdgeInsets.fromLTRB(14,10,14,28),children:[
      Row(children:[IconButton(onPressed:()=>setState(()=>selectedSection=null),icon:const Icon(Icons.arrow_back,color:blue)),
        Expanded(child:Text('تحليل '+section,style:const TextStyle(color:Colors.white,fontSize:19,fontWeight:FontWeight.w900)))]),
      periodControl(),
      title('نظرة عامة على '+section),
      if(section=='التحديات')
        Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(12)),
          child:const Text('لا يوجد حالياً مؤشر مستقل يفصل التحديات عن إنجازات المهام في قاعدة البيانات؛ لذلك لا نعرض أرقاماً تقديرية.',style:TextStyle(color:muted,height:1.5)))
      else
        GridView.builder(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),itemCount:rows.length,
          gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,crossAxisSpacing:9,mainAxisSpacing:9,childAspectRatio:1.55),
          itemBuilder:(context,i)=>metricCard(rows[i]['l'].toString(),rows[i]['v'],isMoney:rows[i]['money']==true,color:const [blue,green,yellow,purple][i%4])),
      if(section!='التحديات')...[
        title('المخطط التفصيلي'),
        Container(padding:const EdgeInsets.symmetric(horizontal:12),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(11)),
          child:Row(children:[const Expanded(child:Text('نوع المخطط',style:TextStyle(color:muted,fontSize:12))),
            DropdownButtonHideUnderline(child:DropdownButton<String>(value:chartType,dropdownColor:panel,style:const TextStyle(color:Colors.white,fontSize:12),
              items:const[DropdownMenuItem(value:'أعمدة',child:Text('أعمدة')),DropdownMenuItem(value:'خطي',child:Text('خطي')),DropdownMenuItem(value:'دائري',child:Text('دائري'))],
              onChanged:(v){if(v!=null)setState(()=>chartType=v);} ))])),
        const SizedBox(height:8),chart(rows,height:190),
        if(section=='العروض والشركات')...[
          title('تفصيل الشركات الأربع'),
          ...providerData.map((r)=>Container(margin:const EdgeInsets.only(bottom:7),padding:const EdgeInsets.all(12),
            decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(12)),
            child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(r['provider'].toString(),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w800)),
              const SizedBox(height:7),Wrap(spacing:12,runSpacing:6,children:[
                Text('المشاركات: '+number(val(r,'events')),style:const TextStyle(color:muted,fontSize:11)),
                Text('المكتملة: '+number(val(r,'completed')),style:const TextStyle(color:green,fontSize:11)),
                Text('المرفوضة: '+number(val(r,'rejected')),style:const TextStyle(color:yellow,fontSize:11)),
                Text('العائد: '+money(r['gross_usd']),style:const TextStyle(color:blue,fontSize:11)),
              ]),
            ]))),
        ],
        title('مقارنة الفترات السابقة'),
        SwitchListTile(contentPadding:const EdgeInsets.symmetric(horizontal:10),tileColor:panel,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12)),
          title:const Text('عرض مقارنة الفترة الحالية بالسابقة',style:TextStyle(color:Colors.white,fontSize:12)),
          subtitle:const Text('الفترة السابقة مساوية للحالية في المدة.',style:TextStyle(color:muted,fontSize:10)),
          value:compare,onChanged:(v)=>setState(()=>compare=v)),
        if(compare)...[
          const SizedBox(height:7),
          ...rows.map((r){final now=r['v'] as num? ?? 0,was=oldMap[r['l']]??0;return Container(margin:const EdgeInsets.only(bottom:6),padding:const EdgeInsets.all(10),
            decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(9)),
            child:Row(children:[Expanded(child:Text(r['l'].toString(),style:const TextStyle(color:muted,fontSize:10))),
              Text('السابق '+number(was),style:const TextStyle(color:muted,fontSize:10)),const SizedBox(width:8),
              Text('الحالي '+number(now),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w700,fontSize:10))]));}),
        ],
        title('جدول تفاصيل البيانات'),
        Container(decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(12),border:Border.all(color:const Color(0xFF34445B))),
          child:SingleChildScrollView(scrollDirection:Axis.horizontal,child:DataTable(
            headingTextStyle:const TextStyle(color:blue,fontSize:11,fontWeight:FontWeight.w800),
            dataTextStyle:const TextStyle(color:Colors.white,fontSize:11),
            columns:[const DataColumn(label:Text('المؤشر')),if(compare)const DataColumn(label:Text('السابق')),const DataColumn(label:Text('الحالي')),if(compare)const DataColumn(label:Text('الفرق'))],
            rows:rows.map((r){final now=r['v'] as num? ?? 0,was=oldMap[r['l']]??0;return DataRow(cells:[
              DataCell(Text(r['l'].toString())),if(compare)DataCell(Text(number(was))),
              DataCell(Text(r['money']==true?money(now):number(now))),
              if(compare)DataCell(Text((now-was>=0?'+':'')+number(now-was))),
            ]);}).toList(),
          ))),
      ],
    ]);
  }

  @override
  Widget build(BuildContext context)=>Container(color:bg,child:FutureBuilder<Map<String,dynamic>>(future:future,builder:(context,snapshot){
    if(snapshot.connectionState==ConnectionState.waiting&&!snapshot.hasData)return const Center(child:CircularProgressIndicator());
    if(snapshot.hasError)return Center(child:Padding(padding:const EdgeInsets.all(22),child:Column(mainAxisSize:MainAxisSize.min,children:[
      const Icon(Icons.query_stats_outlined,color:yellow,size:42),const SizedBox(height:10),
      const Text('تعذر تحميل مركز التحليلات',style:TextStyle(color:Colors.white,fontSize:17,fontWeight:FontWeight.bold)),
      const SizedBox(height:6),const Text('تعذر قراءة ملخص التحليلات من قاعدة البيانات. تحقق من صلاحيات الحساب والاتصال.',textAlign:TextAlign.center,style:TextStyle(color:muted)),
      const SizedBox(height:12),FilledButton.icon(onPressed:reload,icon:const Icon(Icons.refresh),label:const Text('إعادة المحاولة')),
    ])));
    final payload=snapshot.data??<String,dynamic>{};
    final current=obj(payload['current']), previous=obj(payload['previous']);
    current['referral_points']=payload['referral_points'];
    previous['referral_points']=payload['previous_referral_points'];
    return selectedSection==null?overview(current):details(current,previous);
  }));
}

class _AnalyticsOverviewPainter extends CustomPainter {
  const _AnalyticsOverviewPainter({required this.values,required this.type,required this.colors});
  final List<double> values; final String type; final List<Color> colors;
  @override
  void paint(Canvas canvas,Size size) {
    if(values.isEmpty||size.width<=0||size.height<=0)return;
    final total=values.fold<double>(0,(a,b)=>a+(b>0?b:0));
    if(type=='دائري') {
      final rect=Rect.fromCenter(center:Offset(size.width/2,size.height/2),width:size.height*.75,height:size.height*.75);
      if(total<=0){canvas.drawCircle(rect.center,rect.width/2,Paint()..color=const Color(0xFF40516A)..style=PaintingStyle.stroke..strokeWidth=22);return;}
      var start=-math.pi/2;
      for(var i=0;i<values.length;i++){final v=values[i]>0?values[i]:0;if(v<=0)continue;final sweep=v/total*math.pi*2;
        canvas.drawArc(rect,start,sweep,true,Paint()..color=colors[i%colors.length]);start+=sweep;}
      return;
    }
    final max=values.fold<double>(0,(a,b)=>a>b?a:b),top=8.0,bottom=size.height-10,chartH=bottom-top;
    final grid=Paint()..color=const Color(0xFF40516A)..strokeWidth=.7;
    for(var i=0;i<4;i++){final y=top+chartH*i/3;canvas.drawLine(Offset(0,y),Offset(size.width,y),grid);}
    final slot=size.width/values.length;
    if(type=='خطي'){
      final points=<Offset>[];
      for(var i=0;i<values.length;i++){final ratio=max<=0?0:values[i]/max;points.add(Offset(slot*(i+.5),bottom-chartH*ratio));}
      if(points.length>1){final path=Path()..moveTo(points.first.dx,points.first.dy);for(final p in points.skip(1)){path.lineTo(p.dx,p.dy);}
        canvas.drawPath(path,Paint()..color=const Color(0xFF60A5FA)..style=PaintingStyle.stroke..strokeWidth=3..strokeCap=StrokeCap.round);}
      for(final p in points){canvas.drawCircle(p,4,Paint()..color=const Color(0xFF34D399));}
    }else{
      final width=(slot*.56).clamp(4.0,30.0).toDouble();
      for(var i=0;i<values.length;i++){final ratio=max<=0?0:values[i]/max,barH=(chartH*ratio).clamp(0.0,chartH).toDouble(),left=i*slot+(slot-width)/2;
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(left,bottom-barH,width,barH),const Radius.circular(5)),Paint()..color=colors[i%colors.length]);}
    }
  }
  @override
  bool shouldRepaint(covariant _AnalyticsOverviewPainter old)=>old.values!=values||old.type!=type||old.colors!=colors;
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
                      style: TextStyle(color: const Color(0xFF94A3B8))),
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
                          style: const TextStyle(color: const Color(0xFF94A3B8), fontSize: 12)),
                        if (item['recent_count'] != null)
                          Text('عدد العمليات في النافذة الزمنية: ${item['recent_count']}',
                            style: const TextStyle(color: const Color(0xFF94A3B8), fontSize: 12)),
                      ]),
                    ),
                  );
                }),
              const SizedBox(height: 10),
              const Text('قد تكون بعض الإشارات نشاطًا مشروعًا. راجع تفاصيل الحساب وسجل عملياته قبل اتخاذ أي إجراء.',
                style: TextStyle(color: const Color(0xFF94A3B8), fontSize: 12, height: 1.5)),
            ],
          );
      },
    );
  }
}
