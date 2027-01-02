import { useCallback, useEffect, useMemo, useState, type FormEvent } from "react";
import { createClient, type Session } from "@supabase/supabase-js";
import {
  Activity, ArrowUpRight, Bell, ChartNoAxesCombined,
  CheckCircle2, ClipboardList, CreditCard,
  LayoutDashboard, LifeBuoy, LogOut, Menu, Plus, Search, Settings, ShieldCheck,
  Users, Wallet, X, Pencil, Trash2, RefreshCw, Package, Eye, EyeOff,
} from "lucide-react";

const supabase = createClient(
  import.meta.env.VITE_SUPABASE_URL || "https://bfehvjgegfomcosspueo.supabase.co",
  import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY || "sb_publishable_hjhicr61SMBvqKfVaB4oFg_i70pmsKS",
);

type Section = "dashboard" | "store" | "users" | "providers" | "tasks" | "wallet" | "payouts" | "referrals" | "finance" | "notifications" | "support" | "admins" | "audit" | "settings";
type RewardCategory = { category_key: string; title_ar: string; is_enabled: boolean };
type Reward = {
  id: string; title_ar: string; description_ar: string; points_cost: number;
  stock_quantity: number | null; image_url: string | null; is_active: boolean;
  category: string; delivery_mode: string; product_kind: string;
};

const navigation: { id: Section; label: string; icon: typeof LayoutDashboard }[] = [
  { id: "dashboard", label: "لوحة المعلومات", icon: LayoutDashboard },
  { id: "store", label: "البطاقات والقسائم والتعبئة", icon: Package },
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

type ProductOption = { name: string; slug: string; packs: string[]; currency: string };
const productCatalog: Record<string, ProductOption[]> = {
  gift_card: [
    { name: "PayPal", slug: "paypal", packs: ["5", "10", "20", "25", "30", "35"], currency: "USD" },
    { name: "Google Play", slug: "googleplay", packs: ["5", "10", "20", "50"], currency: "USD" },
    { name: "Apple", slug: "apple", packs: ["5", "10", "20", "50"], currency: "USD" },
    { name: "PlayStation", slug: "playstation", packs: ["10", "20", "50"], currency: "USD" },
    { name: "Steam", slug: "steam", packs: ["5", "10", "20", "50"], currency: "USD" },
  ],
  mobile_topup: [
    { name: "Orange", slug: "orange", packs: ["5", "10", "20", "50"], currency: "DH" },
    { name: "inwi", slug: "inwi", packs: ["5", "10", "20", "50"], currency: "DH" },
    { name: "IAM", slug: "iam", packs: ["5", "10", "20", "50"], currency: "DH" },
  ],
  game_topup: [
    { name: "PUBG Mobile", slug: "pubg", packs: ["60 UC", "325 UC", "660 UC", "1800 UC"], currency: "" },
    { name: "Free Fire", slug: "garena", packs: ["100 Diamonds", "310 Diamonds", "520 Diamonds"], currency: "" },
    { name: "Roblox", slug: "roblox", packs: ["400 Robux", "800 Robux", "1700 Robux"], currency: "" },
    { name: "Mobile Legends", slug: "mobilelegends", packs: ["86 Diamonds", "172 Diamonds", "257 Diamonds"], currency: "" },
  ],
  subscription: [
    { name: "Netflix", slug: "netflix", packs: ["شهر واحد", "3 أشهر", "6 أشهر"], currency: "" },
    { name: "Spotify", slug: "spotify", packs: ["شهر واحد", "3 أشهر", "12 شهراً"], currency: "" },
    { name: "YouTube Premium", slug: "youtube", packs: ["شهر واحد", "3 أشهر", "12 شهراً"], currency: "" },
    { name: "Canva Pro", slug: "canva", packs: ["شهر واحد", "3 أشهر", "12 شهراً"], currency: "" },
  ],
};
const productCategoryLabels: Record<string, string> = {
  gift_card: "بطاقات الهدايا", mobile_topup: "تعبئة الهاتف",
  game_topup: "شحن الألعاب", subscription: "الاشتراكات",
};
const brandLogoUrl = (slug: string) => `https://cdn.simpleicons.org/${slug}`;

function App() {
  const [active, setActive] = useState<Section>("dashboard");
  const [sidebarOpen, setSidebarOpen] = useState(false);
  const [search, setSearch] = useState("");
  const [session, setSession] = useState<Session | null>(null);
  const [authLoading, setAuthLoading] = useState(true);
  const [authorized, setAuthorized] = useState(false);
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [loginBusy, setLoginBusy] = useState(false);
  const [loginError, setLoginError] = useState("");
  const [rewards, setRewards] = useState<Reward[]>([]);
  const [categories, setCategories] = useState<RewardCategory[]>([]);
  const [storeEnabled, setStoreEnabled] = useState(true);
  const [dataBusy, setDataBusy] = useState(false);
  const [dataError, setDataError] = useState("");
  const [saving, setSaving] = useState(false);
  const [editing, setEditing] = useState<Reward | null>(null);
  const [formOpen, setFormOpen] = useState(false);
  const [productWizardOpen, setProductWizardOpen] = useState(false);
  const [wizardCategory, setWizardCategory] = useState("gift_card");
  const [wizardProduct, setWizardProduct] = useState("PayPal");
  const [wizardPacks, setWizardPacks] = useState<{ name: string; points: string; stock: string }[]>([{ name: "5", points: "", stock: "" }]);
  const [form, setForm] = useState({ title_ar: "", description_ar: "", points_cost: "500", stock_quantity: "", image_url: "", category: "gift_card", is_active: true });

  useEffect(() => {
    let alive = true;
    supabase.auth.getSession().then(({ data, error }) => {
      if (!alive) return;
      if (error) setLoginError(error.message);
      setSession(data.session);
      setAuthLoading(false);
    });
    const { data: listener } = supabase.auth.onAuthStateChange((_event, nextSession) => {
      setSession(nextSession);
      setAuthorized(false);
    });
    return () => { alive = false; listener.subscription.unsubscribe(); };
  }, []);

  useEffect(() => {
    let alive = true;
    async function verifyAdmin() {
      if (!session?.user) { setAuthorized(false); return; }
      const { data, error } = await supabase.from("admin_roles").select("role").eq("user_id", session.user.id).maybeSingle();
      if (!alive) return;
      if (error || !data) {
        setAuthorized(false);
        setLoginError("هذا الحساب ليس لديه صلاحية دخول لوحة الإدارة.");
        await supabase.auth.signOut();
        return;
      }
      setAuthorized(true);
      setLoginError("");
    }
    void verifyAdmin();
    return () => { alive = false; };
  }, [session]);

  const loadStore = useCallback(async () => {
    setDataBusy(true);
    setDataError("");
    const [rewardsResult, categoriesResult, settingsResult] = await Promise.all([
      supabase.from("reward_catalog").select("id,title_ar,description_ar,points_cost,stock_quantity,image_url,is_active,category,delivery_mode,product_kind").order("created_at", { ascending: false }),
      supabase.from("reward_store_categories").select("category_key,title_ar,is_enabled").order("title_ar"),
      supabase.from("reward_store_settings").select("store_enabled").eq("id", 1).maybeSingle(),
    ]);
    if (rewardsResult.error || categoriesResult.error || settingsResult.error) {
      setDataError(rewardsResult.error?.message || categoriesResult.error?.message || settingsResult.error?.message || "تعذر تحميل بيانات المتجر.");
    } else {
      setRewards((rewardsResult.data || []) as Reward[]);
      setCategories((categoriesResult.data || []) as RewardCategory[]);
      setStoreEnabled(settingsResult.data?.store_enabled ?? true);
    }
    setDataBusy(false);
  }, []);

  useEffect(() => {
    if (authorized) void loadStore();
  }, [authorized, loadStore]);

  const activeCategoryCount = useMemo(() => categories.filter((item) => item.is_enabled).length, [categories]);

  async function signIn(event: FormEvent) {
    event.preventDefault();
    setLoginBusy(true);
    setLoginError("");
    const { error } = await supabase.auth.signInWithPassword({ email: email.trim(), password });
    if (error) setLoginError(error.message);
    setLoginBusy(false);
  }

  async function signOut() {
    await supabase.auth.signOut();
    setSession(null);
    setAuthorized(false);
  }

  function openCreate() {
    const firstCategory = ["gift_card", "mobile_topup", "game_topup", "subscription"].find((key) => categories.some((c) => c.category_key === key && c.is_enabled)) || "gift_card";
    const firstProduct = productCatalog[firstCategory]?.[0] || productCatalog.gift_card[0];
    setWizardCategory(firstCategory);
    setWizardProduct(firstProduct.name);
    setWizardPacks([{ name: firstProduct.packs[0], points: "", stock: "" }]);
    setProductWizardOpen(true);
  }

  function changeWizardCategory(category: string) {
    const product = productCatalog[category]?.[0] || productCatalog.gift_card[0];
    setWizardCategory(category);
    setWizardProduct(product.name);
    setWizardPacks([{ name: product.packs[0], points: "", stock: "" }]);
  }

  function changeWizardProduct(name: string) {
    const product = productCatalog[wizardCategory].find((item) => item.name === name)!;
    setWizardProduct(name);
    setWizardPacks([{ name: product.packs[0], points: "", stock: "" }]);
  }

  async function saveProductPacks(event: FormEvent) {
    event.preventDefault();
    const product = productCatalog[wizardCategory].find((item) => item.name === wizardProduct);
    if (!product || !wizardPacks.length) return;
    const invalid = wizardPacks.some((pack) => !pack.name.trim() || !Number.isSafeInteger(Number(pack.points)) || Number(pack.points) <= 0 || (pack.stock.trim() !== "" && (!Number.isSafeInteger(Number(pack.stock)) || Number(pack.stock) < 0)));
    if (invalid) { setDataError("أدخل اسم كل باقة وعدد نقاط صحيحاً، وتحقق من المخزون."); return; }
    setSaving(true);
    setDataError("");
    for (const pack of wizardPacks) {
      const title = `${product.name} - ${pack.name}${product.currency ? " " + product.currency : ""}`;
      const { error } = await supabase.rpc("admin_upsert_reward_catalog_v2", {
        p_id: null, p_title_ar: title,
        p_description_ar: `${productCategoryLabels[wizardCategory]} · ${product.name} · ${pack.name}`,
        p_points_cost: Number(pack.points),
        p_stock_quantity: pack.stock.trim() === "" ? null : Number(pack.stock),
        p_image_url: brandLogoUrl(product.slug), p_is_active: true, p_category: wizardCategory,
      });
      if (error) {
        setDataError(`تعذر حفظ باقة "${pack.name}". ${error.message} تم حفظ الباقات السابقة إن وُجدت.`);
        setSaving(false); await loadStore(); return;
      }
    }
    setSaving(false);
    setProductWizardOpen(false);
    await loadStore();
  }

  function openEdit(reward: Reward) {
    setEditing(reward);
    setForm({ title_ar: reward.title_ar, description_ar: reward.description_ar || "", points_cost: String(reward.points_cost), stock_quantity: reward.stock_quantity == null ? "" : String(reward.stock_quantity), image_url: reward.image_url || "", category: reward.category, is_active: reward.is_active });
    setFormOpen(true);
  }

  async function saveReward(event: React.FormEvent) {
    event.preventDefault();
    const points = Number(form.points_cost);
    const stock = form.stock_quantity.trim() === "" ? null : Number(form.stock_quantity);
    if (!form.title_ar.trim() || !Number.isSafeInteger(points) || points <= 0 || (stock !== null && (!Number.isSafeInteger(stock) || stock < 0))) {
      setDataError("تحقق من الاسم وتكلفة النقاط والكمية.");
      return;
    }
    setSaving(true);
    setDataError("");
    const { error } = await supabase.rpc("admin_upsert_reward_catalog_v2", {
      p_id: editing?.id ?? null,
      p_title_ar: form.title_ar.trim(),
      p_description_ar: form.description_ar.trim(),
      p_points_cost: points,
      p_stock_quantity: stock,
      p_image_url: form.image_url.trim() || null,
      p_is_active: form.is_active,
      p_category: form.category,
    });
    setSaving(false);
    if (error) { setDataError(error.message); return; }
    setFormOpen(false);
    await loadStore();
  }

  async function deleteReward(reward: Reward) {
    if (!window.confirm("هل تريد حذف هذا العنصر؟ إذا كان له سجل استبدال فسيتم إخفاؤه بدلاً من حذفه.")) return;
    setDataError("");
    const { error } = await supabase.rpc("admin_delete_reward_catalog", { p_id: reward.id });
    if (error) { setDataError(error.message); return; }
    await loadStore();
  }

  async function toggleCategory(category: RewardCategory) {
    setDataError("");
    const { error } = await supabase.rpc("admin_update_reward_store_category", { p_category_key: category.category_key, p_is_enabled: !category.is_enabled });
    if (error) setDataError(error.message);
    else await loadStore();
  }

  async function toggleStore() {
    setDataError("");
    const { error } = await supabase.rpc("admin_update_reward_store_settings", { p_store_enabled: !storeEnabled });
    if (error) setDataError(error.message);
    else await loadStore();
  }

  if (authLoading) return <div className="auth-screen"><div className="auth-card">جارٍ التحقق من الجلسة...</div></div>;
  if (!session || !authorized) return (
    <div className="auth-screen" dir="rtl">
      <form className="auth-card" onSubmit={signIn}>
        <div className="auth-logo">R</div>
        <span className="auth-kicker">REWARD ADMIN</span>
        <h1>تسجيل دخول المشرف</h1>
        <p>استخدم حساباً مسجلاً في Supabase ومضافاً إلى صلاحيات المشرفين.</p>
        <label>البريد الإلكتروني<input type="email" autoComplete="username" required value={email} onChange={(e) => setEmail(e.target.value)} placeholder="admin@example.com" /></label>
        <label>كلمة المرور<input type="password" autoComplete="current-password" required value={password} onChange={(e) => setPassword(e.target.value)} placeholder="كلمة المرور" /></label>
        {loginError && <div className="error-banner">{loginError}</div>}
        <button className="primary-button auth-submit" disabled={loginBusy}>{loginBusy ? "جارٍ تسجيل الدخول..." : "دخول آمن"}</button>
      </form>
    </div>
  );

  return (
    <div className="app-shell" dir="rtl">
      {sidebarOpen && <button className="sidebar-backdrop" aria-label="إغلاق القائمة" onClick={() => setSidebarOpen(false)} />}
      <aside className={`sidebar ${sidebarOpen ? "sidebar-open" : ""}`}>
        <div className="brand"><div className="brand-mark">R</div><div><strong>Reward</strong><span>ADMINISTRATION</span></div><button className="icon-button mobile-close" onClick={() => setSidebarOpen(false)} aria-label="إغلاق"><X size={18} /></button></div>
        <div className="workspace-label">مساحة العمل</div>
        <nav className="navigation" aria-label="القائمة الرئيسية">
          {navigation.map(({ id, label, icon: Icon }) => <button key={id} className={`nav-item ${active === id ? "active" : ""}`} onClick={() => { setActive(id); setSidebarOpen(false); }}><Icon size={18} strokeWidth={1.8} /><span>{label}</span></button>)}
        </nav>
        <div className="sidebar-bottom"><div className="secure-note"><ShieldCheck size={17} /><span>وصول إداري محمي</span></div><span className="version">Reward Admin · متصل بقاعدة البيانات</span></div>
      </aside>

      <main className="main-area">
        <header className="topbar">
          <div className="topbar-start"><button className="icon-button menu-button" onClick={() => setSidebarOpen(true)} aria-label="فتح القائمة"><Menu size={20} /></button><div className="breadcrumb"><span>Reward Admin</span><b>/</b><strong>{labels[active]}</strong></div></div>
          <div className="topbar-actions"><label className="search-box"><Search size={17} /><input value={search} onChange={(e) => setSearch(e.target.value)} placeholder="بحث في اللوحة..." /></label><button className="icon-button" onClick={() => void loadStore()} aria-label="تحديث البيانات"><RefreshCw size={17} /></button><div className="admin-chip"><div className="avatar">A</div><div><strong>{session.user.email}</strong><span>مشرف موثّق</span></div><button className="icon-button" onClick={signOut} title="تسجيل الخروج"><LogOut size={16} /></button></div></div>
        </header>

        <div className="page-content">
          <div className="page-heading"><div><div className="eyebrow">نظرة عامة</div><h1>{labels[active]}</h1><p>مركز إدارة ومتابعة تطبيق Reward.</p></div><div className="heading-status"><span className="status-dot online" /> متصل بقاعدة بيانات Reward</div></div>

          {active === "dashboard" ? (
            <>
              <section className="welcome-panel"><div className="welcome-copy"><span className="welcome-tag">REWARD CONTROL CENTER</span><h2>مرحباً بك في لوحة إدارة Reward</h2><p>تم تسجيل الدخول والتحقق من صلاحية المشرف. يمكنك إدارة عناصر المتجر من قسم البطاقات والقسائم والتعبئة.</p></div><div className="welcome-art"><div className="art-ring ring-one" /><div className="art-ring ring-two" /><div className="art-icon"><ChartNoAxesCombined size={35} /></div><span className="art-spark spark-one">✦</span><span className="art-spark spark-two">✧</span></div></section>
              <div className="section-title-row"><div><h2>الاتصال</h2><p>حالة الاتصال بخدمات Reward.</p></div><span className="period-pill">Supabase · متصل</span></div>
              <section className="stats-grid">
                {[{ title: "عناصر المتجر", value: String(rewards.length), icon: Package, tone: "blue" }, { title: "التصنيفات المفعلة", value: String(activeCategoryCount), icon: ClipboardList, tone: "violet" }, { title: "حالة المتجر", value: storeEnabled ? "مفتوح" : "متوقف", icon: Wallet, tone: "green" }, { title: "حساب المشرف", value: "موثّق", icon: ShieldCheck, tone: "orange" }].map(({ title, value, icon: Icon, tone }) => <article className="stat-card" key={title}><div className={`stat-icon ${tone}`}><Icon size={19} /></div><span className="stat-title">{title}</span><strong className="stat-value">{value}</strong><span className="stat-foot">بيانات مباشرة من النظام</span></article>)}
              </section>
            </>
          ) : active === "store" ? (
            <section className="panel store-panel">
              <div className="store-toolbar"><div><h2>إدارة البطاقات والقسائم والتعبئة</h2><p>تُحفظ التغييرات في قاعدة بيانات Reward وتظهر في تطبيق المستخدم وفق حالة النشر.</p></div><div className="toolbar-actions"><button className={`secondary-button ${storeEnabled ? "enabled" : "disabled"}`} onClick={() => void toggleStore()}>{storeEnabled ? <Eye size={16} /> : <EyeOff size={16} />}{storeEnabled ? "المتجر مفعّل" : "المتجر متوقف"}</button><button className="primary-button" onClick={openCreate}><Plus size={17} /> إضافة منتج</button></div></div>
              {dataError && <div className="error-banner">{dataError}</div>}
              <div className="category-grid">{categories.map((category) => <div className="category-card" key={category.category_key}><div><strong>{category.title_ar}</strong><small>{category.category_key}</small></div><button className={`toggle-pill ${category.is_enabled ? "on" : ""}`} onClick={() => void toggleCategory(category)}>{category.is_enabled ? "مفعّل" : "متوقف"}</button></div>)}</div>
              <div className="table-heading"><div><h3>عناصر المتجر</h3><span>{rewards.length} عنصر</span></div><button className="icon-button" onClick={() => void loadStore()} title="تحديث"><RefreshCw size={17} /></button></div>
              {dataBusy ? <div className="empty-state">جارٍ تحميل عناصر المتجر...</div> : rewards.length === 0 ? <div className="empty-state"><Package size={24} /><strong>لا توجد مكافآت بعد</strong><span>أضف أول بطاقة أو قسيمة أو تعبئة.</span></div> : (
                <div className="table-wrap"><table className="data-table"><thead><tr><th>العنصر</th><th>التصنيف</th><th>التكلفة بالنقاط</th><th>الكمية</th><th>الحالة</th><th>الإجراءات</th></tr></thead><tbody>
                  {rewards.filter((r) => !search || r.title_ar.toLowerCase().includes(search.toLowerCase())).map((reward) => <tr key={reward.id}><td><div className="reward-cell">{reward.image_url ? <img src={reward.image_url} alt="" /> : <div className="reward-placeholder"><Package size={17} /></div>}<div><strong>{reward.title_ar}</strong><small>{reward.description_ar || "بدون وصف"}</small></div></div></td><td>{categories.find((c) => c.category_key === reward.category)?.title_ar || reward.category}</td><td>{reward.points_cost.toLocaleString("ar-MA")}</td><td>{reward.stock_quantity == null ? "غير محدودة" : reward.stock_quantity}</td><td><span className={`state-pill ${reward.is_active ? "published" : "hidden"}`}>{reward.is_active ? "منشور" : "مخفي"}</span></td><td><div className="row-actions"><button onClick={() => openEdit(reward)} title="تعديل"><Pencil size={16} /></button><button className="danger-action" onClick={() => void deleteReward(reward)} title="حذف"><Trash2 size={16} /></button></div></td></tr>)}
                </tbody></table></div>
              )}
              {productWizardOpen && <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget && !saving) setProductWizardOpen(false); }}>
                <form className="reward-modal product-wizard" onSubmit={saveProductPacks}>
                  <div className="modal-heading"><div><h3>إضافة منتج جديد</h3><p>اختر القسم والمنتج ثم أضف باقاته ونقاط كل باقة.</p></div><button type="button" className="icon-button" onClick={() => setProductWizardOpen(false)}><X size={19} /></button></div>
                  <label>1. اختر القسم<select value={wizardCategory} onChange={(e) => changeWizardCategory(e.target.value)}>{categories.filter((cat) => cat.is_enabled && productCatalog[cat.category_key]).map((cat) => <option key={cat.category_key} value={cat.category_key}>{cat.title_ar}</option>)}</select></label>
                  <div className="wizard-products-title">2. اختر المنتج</div>
                  <div className="wizard-product-grid">{(productCatalog[wizardCategory] || []).map((product) => <button type="button" key={product.name} className={wizardProduct === product.name ? "wizard-product selected" : "wizard-product"} onClick={() => changeWizardProduct(product.name)}><img src={brandLogoUrl(product.slug)} alt="" onError={(e) => { e.currentTarget.style.display = "none"; }} /><span>{product.name}</span>{wizardProduct === product.name && <CheckCircle2 size={16} />}</button>)}</div>
                  <div className="wizard-packs-heading"><div><strong>3. باقات المنتج</strong><small>يمكن إضافة أكثر من باقة للمنتج نفسه.</small></div><button type="button" className="secondary-button" onClick={() => setWizardPacks((items) => [...items, { name: "", points: "", stock: "" }])}><Plus size={15} /> إضافة باقة</button></div>
                  <div className="wizard-pack-list">{wizardPacks.map((pack, index) => <div className="wizard-pack-row" key={index}><label>اسم / قيمة الباقة<input required value={pack.name} onChange={(e) => setWizardPacks((items) => items.map((item, i) => i === index ? { ...item, name: e.target.value } : item))} placeholder="مثال: 10 أو شهر واحد" /></label><label>النقاط المطلوبة<input type="number" min="1" step="1" required value={pack.points} onChange={(e) => setWizardPacks((items) => items.map((item, i) => i === index ? { ...item, points: e.target.value } : item))} placeholder="مثال: 1000" /></label><label>المخزون<input type="number" min="0" step="1" value={pack.stock} onChange={(e) => setWizardPacks((items) => items.map((item, i) => i === index ? { ...item, stock: e.target.value } : item))} placeholder="فارغ = غير محدود" /></label><button type="button" className="wizard-remove" disabled={wizardPacks.length === 1} onClick={() => setWizardPacks((items) => items.filter((_, i) => i !== index))} aria-label="حذف الباقة"><Trash2 size={16} /></button></div>)}</div>
                  <div className="wizard-logo-preview"><img src={brandLogoUrl(productCatalog[wizardCategory].find((item) => item.name === wizardProduct)?.slug || "gift")} alt="" onError={(e) => { e.currentTarget.style.display = "none"; }} /><span>سيُضاف شعار المنتج تلقائياً لكل باقة.</span></div>
                  <div className="modal-actions"><button type="button" className="secondary-button" onClick={() => setProductWizardOpen(false)}>إلغاء</button><button className="primary-button" disabled={saving}>{saving ? "جارٍ حفظ الباقات..." : "حفظ المنتج والباقات"}</button></div>
                </form>
              </div>}
              {formOpen && <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) setFormOpen(false); }}><form className="reward-modal" onSubmit={saveReward}><div className="modal-heading"><div><h3>{editing ? "تعديل المكافأة" : "إضافة مكافأة رقمية"}</h3><p>ستُحفظ مباشرة في قاعدة البيانات.</p></div><button type="button" className="icon-button" onClick={() => setFormOpen(false)}><X size={19} /></button></div><label>اسم المكافأة<input required minLength={2} maxLength={100} value={form.title_ar} onChange={(e) => setForm({ ...form, title_ar: e.target.value })} /></label><label>الوصف<textarea rows={3} value={form.description_ar} onChange={(e) => setForm({ ...form, description_ar: e.target.value })} /></label><div className="form-grid"><label>التصنيف<select value={form.category} onChange={(e) => setForm({ ...form, category: e.target.value })}>{categories.filter((c) => c.is_enabled || c.category_key === editing?.category).map((c) => <option key={c.category_key} value={c.category_key}>{c.title_ar}</option>)}</select></label><label>تكلفة النقاط<input type="number" min="1" step="1" required value={form.points_cost} onChange={(e) => setForm({ ...form, points_cost: e.target.value })} /></label><label>الكمية (اتركها فارغة لغير محدودة)<input type="number" min="0" step="1" value={form.stock_quantity} onChange={(e) => setForm({ ...form, stock_quantity: e.target.value })} /></label><label>رابط الصورة<input type="url" value={form.image_url} onChange={(e) => setForm({ ...form, image_url: e.target.value })} placeholder="https://..." /></label></div><label className="check-label"><input type="checkbox" checked={form.is_active} onChange={(e) => setForm({ ...form, is_active: e.target.checked })} /> نشر المكافأة في تطبيق المستخدم</label><div className="modal-actions"><button type="button" className="secondary-button" onClick={() => setFormOpen(false)}>إلغاء</button><button className="primary-button" disabled={saving}>{saving ? "جارٍ الحفظ..." : "حفظ التغييرات"}</button></div></form></div>}
            </section>
          ) : (
            <section className="panel section-placeholder"><div className="placeholder-icon"><ClipboardList size={25} /></div><h2>{labels[active]}</h2><p>هذا القسم لم يُربط بعد. تم تفعيل تسجيل دخول المشرف وربط إدارة المتجر بقاعدة البيانات أولاً.</p><span>قيد الربط</span></section>
          )}
          <footer className="footer-note">Reward Admin <span>•</span> لوحة مستقلة لإدارة تطبيق Reward</footer>
        </div>
      </main>
    </div>
  );
}

export default App;
