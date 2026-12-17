import { useState } from "react";
import {
  Activity, ArrowDownToLine, ArrowUpRight, Bell, ChartNoAxesCombined,
  CheckCircle2, ChevronDown, CircleDollarSign, ClipboardList, CreditCard,
  LayoutDashboard, LifeBuoy, Menu, Search, Settings, ShieldCheck,
  Users, Wallet, X,
} from "lucide-react";

type Section = "dashboard" | "users" | "providers" | "tasks" | "wallet" | "payouts" | "referrals" | "finance" | "notifications" | "support" | "admins" | "audit" | "settings";

const navigation: { id: Section; label: string; icon: typeof LayoutDashboard }[] = [
  { id: "dashboard", label: "لوحة المعلومات", icon: LayoutDashboard },
  { id: "users", label: "المستخدمون", icon: Users },
  { id: "providers", label: "مزودو العروض", icon: Activity },
  { id: "tasks", label: "المهام", icon: ClipboardList },
  { id: "wallet", label: "المحفظة والمعاملات", icon: Wallet },
  { id: "payouts", label: "طلبات الصرف", icon: CreditCard },
  { id: "referrals", label: "الإحالات والمؤثرون", icon: ArrowUpRight },
  { id: "finance", label: "المالية والتحليلات", icon: ChartNoAxesCombined },
  { id: "notifications", label: "الإشعارات", icon: Bell },
  { id: "support", label: "الدعم الفني", icon: LifeBuoy },
  { id: "admins", label: "المشرفون والصلاحيات", icon: ShieldCheck },
  { id: "audit", label: "سجل الإدارة", icon: CheckCircle2 },
  { id: "settings", label: "الإعدادات", icon: Settings },
];

const labels: Record<Section, string> = Object.fromEntries(navigation.map((item) => [item.id, item.label])) as Record<Section, string>;

function App() {
  const [active, setActive] = useState<Section>("dashboard");
  const [sidebarOpen, setSidebarOpen] = useState(false);
  const [search, setSearch] = useState("");

  return (
    <div className="app-shell" dir="rtl">
      {sidebarOpen && <button className="sidebar-backdrop" aria-label="إغلاق القائمة" onClick={() => setSidebarOpen(false)} />}
      <aside className={`sidebar ${sidebarOpen ? "sidebar-open" : ""}`}>
        <div className="brand">
          <div className="brand-mark">R</div>
          <div><strong>Reward</strong><span>ADMINISTRATION</span></div>
          <button className="icon-button mobile-close" onClick={() => setSidebarOpen(false)} aria-label="إغلاق"><X size={18} /></button>
        </div>
        <div className="workspace-label">مساحة العمل</div>
        <nav className="navigation" aria-label="القائمة الرئيسية">
          {navigation.map(({ id, label, icon: Icon }) => (
            <button key={id} className={`nav-item ${active === id ? "active" : ""}`} onClick={() => { setActive(id); setSidebarOpen(false); }}>
              <Icon size={18} strokeWidth={1.8} /><span>{label}</span>
              {id === "payouts" && <i className="nav-dot" />}
            </button>
          ))}
        </nav>
        <div className="sidebar-bottom">
          <div className="secure-note"><ShieldCheck size={17} /><span>وصول إداري محمي</span></div>
          <span className="version">Reward Admin · الإصدار 0.1</span>
        </div>
      </aside>

      <main className="main-area">
        <header className="topbar">
          <div className="topbar-start">
            <button className="icon-button menu-button" onClick={() => setSidebarOpen(true)} aria-label="فتح القائمة"><Menu size={20} /></button>
            <div className="breadcrumb"><span>Reward Admin</span><b>/</b><strong>{labels[active]}</strong></div>
          </div>
          <div className="topbar-actions">
            <label className="search-box"><Search size={17} /><input value={search} onChange={(e) => setSearch(e.target.value)} placeholder="بحث في اللوحة..." /></label>
            <button className="icon-button notification-button" aria-label="الإشعارات"><Bell size={19} /><i /></button>
            <div className="admin-chip"><div className="avatar">A</div><div><strong>وضع المعاينة</strong><span>لم يتم تسجيل الدخول</span></div><ChevronDown size={15} /></div>
          </div>
        </header>

        <div className="page-content">
          <div className="page-heading">
            <div><div className="eyebrow">نظرة عامة</div><h1>{labels[active]}</h1><p>مركز إدارة ومتابعة تطبيق Reward.</p></div>
            <div className="heading-status"><span className="status-dot" /> واجهة أولية · غير متصلة بالبيانات</div>
          </div>

          {active === "dashboard" ? (
            <>
              <section className="welcome-panel">
                <div className="welcome-copy"><span className="welcome-tag">REWARD CONTROL CENTER</span><h2>مرحباً بك في لوحة إدارة Reward</h2><p>هذه هي البنية الأولية للوحة. ستظهر المؤشرات والبيانات الفعلية بعد إعداد تسجيل دخول المشرف وربط مصادر البيانات بأمان.</p></div>
                <div className="welcome-art"><div className="art-ring ring-one" /><div className="art-ring ring-two" /><div className="art-icon"><ChartNoAxesCombined size={35} /></div><span className="art-spark spark-one">✦</span><span className="art-spark spark-two">✧</span></div>
              </section>

              <div className="section-title-row"><div><h2>المؤشرات الرئيسية</h2><p>ستُعرض هنا أرقام Supabase الحقيقية بعد الربط.</p></div><span className="period-pill">— لا توجد بيانات معروضة</span></div>
              <section className="stats-grid">
                {[
                  { title: "إجمالي المستخدمين", icon: Users, tone: "blue" },
                  { title: "النقاط الممنوحة", icon: Wallet, tone: "violet" },
                  { title: "طلبات الصرف", icon: ArrowDownToLine, tone: "orange" },
                  { title: "الإيرادات المسجلة", icon: CircleDollarSign, tone: "green" },
                ].map(({ title, icon: Icon, tone }) => <article className="stat-card" key={title}><div className={`stat-icon ${tone}`}><Icon size={19} /></div><span className="stat-title">{title}</span><strong className="stat-value">—</strong><span className="stat-foot">بانتظار ربط البيانات</span></article>)}
              </section>

              <div className="dashboard-grid">
                <section className="panel activity-panel"><div className="panel-heading"><div><h3>النشاط الأخير</h3><p>آخر الأحداث المسجلة في النظام</p></div><span className="panel-icon"><Activity size={18} /></span></div><div className="empty-state"><div className="empty-icon"><Activity size={22} /></div><strong>لا توجد بيانات للعرض بعد</strong><span>سيظهر سجل النشاط بعد ربط قاعدة البيانات.</span></div></section>
                <section className="panel quick-panel"><div className="panel-heading"><div><h3>حالة التجهيز</h3><p>مراحل إعداد لوحة الإدارة</p></div><span className="panel-icon"><CheckCircle2 size={18} /></span></div><div className="setup-list"><div><span className="setup-check done"><CheckCircle2 size={16} /></span><span>إنشاء هيكل المشروع</span><b>مكتمل</b></div><div><span className="setup-check done"><CheckCircle2 size={16} /></span><span>واجهة عربية متجاوبة</span><b>مكتمل</b></div><div><span className="setup-check pending" /><span>تأمين دخول المشرفين</span><b>التالي</b></div><div><span className="setup-check pending" /><span>ربط البيانات والصلاحيات</span><b>لاحقاً</b></div></div></section>
              </div>
            </>
          ) : (
            <section className="panel section-placeholder"><div className="placeholder-icon"><ClipboardList size={25} /></div><h2>{labels[active]}</h2><p>تم تجهيز مكان هذا القسم ضمن الهيكل العام. سنبني وظائفه بعد مراجعة البيانات والصلاحيات المطلوبة له.</p><span>قيد الإعداد</span></section>
          )}
          <footer className="footer-note">Reward Admin <span>•</span> لوحة مستقلة لإدارة تطبيق Reward</footer>
        </div>
      </main>
    </div>
  );
}

export default App;
