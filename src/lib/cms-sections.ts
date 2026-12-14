// Landing-page section catalogue: types, order and default bilingual content.
// Content deliberately makes no regulatory, award, leverage or cost claims:
// the operator adds verified facts from the admin panel.

export type Link = { label: string; href: string };
export type Card = { icon: string; title: string; body: string; href?: string; linkLabel?: string; image?: string };

export const SECTION_TYPES = [
  "hero", "promotions", "why", "news", "products", "steps", "funding",
  "platforms", "education", "security", "about", "partners", "support", "custom",
] as const;
export type SectionType = (typeof SECTION_TYPES)[number];

/** Anchor ids used by the header menu. */
export const SECTION_ANCHORS: Record<string, string> = {
  products: "products", platforms: "platforms", steps: "accounts", education: "guide",
  partners: "partners", about: "about", support: "support", funding: "funding",
};

type Lang = Record<string, unknown>;
export type SectionDefault = { key: string; type: SectionType; ar: Lang; en: Lang };

const A = "/assets";

export const DEFAULT_SECTIONS: SectionDefault[] = [
  {
    key: "hero", type: "hero",
    ar: {
      eyebrow: "بوابة عملاء احترافية",
      title: "الأسواق العالمية بين يديك، بوضوح كامل",
      subtitle: "تعرّف على منتجات التداول عبر الإنترنت، وتابع حسابك وعملياتك المالية من الهاتف والتابلت والكمبيوتر في مكان واحد آمن.",
      ctaPrimary: { label: "ابدأ التداول", href: "#accounts" },
      ctaSecondary: { label: "فتح حساب", href: "/register" },
      ctaLogin: "تسجيل الدخول",
      image: `${A}/hero/hero-markets.svg`, imageAlt: "هاتف يعرض رسمًا بيانيًا لسوق العملات مع عملات وسبائك ذهب",
      badges: ["متابعة الحساب لحظيًا", "سجل عمليات كامل", "حماية بالتحقق بخطوتين"],
    },
    en: {
      eyebrow: "A professional client portal",
      title: "Global markets in your hands, with full clarity",
      subtitle: "Explore online trading products, and follow your account and financial transactions from your phone, tablet or computer in one secure place.",
      ctaPrimary: { label: "Start trading", href: "#accounts" },
      ctaSecondary: { label: "Open account", href: "/register" },
      ctaLogin: "Sign in",
      image: `${A}/hero/hero-markets.svg`, imageAlt: "Phone showing a currency chart with coins and gold bars",
      badges: ["Live account overview", "Complete transaction history", "Two-factor protection"],
    },
  },
  {
    key: "promotions", type: "promotions",
    ar: { eyebrow: "العروض", title: "العروض والمكافآت", subtitle: "تُعرض هنا العروض المعتمدة والسارية فقط، مع شروطها وأحكامها كاملة.", image: `${A}/sections/promo.svg` },
    en: { eyebrow: "Offers", title: "Promotions and rewards", subtitle: "Only approved, currently valid offers are shown here, with their full terms and conditions.", image: `${A}/sections/promo.svg` },
  },
  {
    key: "why", type: "why",
    ar: {
      eyebrow: "لماذا نحن", title: "لماذا تختار منصتنا؟", subtitle: "ثلاثة أسباب تجعل تجربتك أوضح وأكثر ثقة.",
      cards: [
        { icon: "/assets/icons/costs.svg", title: "تكاليف التداول", body: "رسوم الحسابات وفروق الأسعار والعمولات معروضة بشفافية حسب الخدمات المتاحة فعليًا.", linkLabel: "اطّلع على التفاصيل", href: "#funding" },
        { icon: "/assets/icons/tech.svg", title: "تكنولوجيا متطورة", body: "معلومات عن منصات TradingView وMetaTrader 4 وMetaTrader 5 وأدوات التحليل والرسوم البيانية، مع توضيح المتاح منها.", linkLabel: "المنصات", href: "#platforms" },
        { icon: "/assets/icons/support.svg", title: "الدعم وخدمة العملاء", body: "فريق دعم وخبراء ولغات متعددة ومصادر تعليمية لمساعدتك في كل خطوة.", linkLabel: "تواصل معنا", href: "#support" },
      ],
    },
    en: {
      eyebrow: "Why us", title: "Why choose our platform?", subtitle: "Three reasons for a clearer, more confident experience.",
      cards: [
        { icon: "/assets/icons/costs.svg", title: "Trading costs", body: "Account fees, spreads and commissions shown transparently for the services actually offered.", linkLabel: "See the details", href: "#funding" },
        { icon: "/assets/icons/tech.svg", title: "Advanced technology", body: "Information on TradingView, MetaTrader 4 and MetaTrader 5, analysis tools and charting, with what is available made clear.", linkLabel: "Platforms", href: "#platforms" },
        { icon: "/assets/icons/support.svg", title: "Support and service", body: "Support staff, experts, several languages and learning resources to help you at every step.", linkLabel: "Contact us", href: "#support" },
      ],
    },
  },
  {
    key: "news", type: "news",
    ar: { eyebrow: "الأخبار والفرص", title: "أخبار الأسواق والفرص المالية", subtitle: "الأسواق والشركات العالمية والمنتجات الجديدة والتكنولوجيا والذكاء الاصطناعي.", moreLabel: "اعرف المزيد" },
    en: { eyebrow: "News and opportunities", title: "Market news and opportunities", subtitle: "Markets, global companies, new products, technology and artificial intelligence.", moreLabel: "Learn more" },
  },
  {
    key: "products", type: "products",
    ar: { eyebrow: "المنتجات", title: "منتجات التداول عبر الإنترنت", subtitle: "مئات الأدوات في فئات متعددة. اختر الفئة لعرض تفاصيلها.", image: `${A}/sections/products.svg`, detailsLabel: "عرض التفاصيل" },
    en: { eyebrow: "Products", title: "Online trading products", subtitle: "Many instruments across several asset classes. Pick a class to see its details.", image: `${A}/sections/products.svg`, detailsLabel: "View details" },
  },
  {
    key: "steps", type: "steps",
    ar: {
      eyebrow: "الحسابات", title: "افتح حسابك في ثلاث خطوات", subtitle: "عملية واضحة من التسجيل حتى الوصول إلى الخدمات.",
      steps: [
        { icon: "", image: `${A}/steps/step-1.svg`, title: "الخطوة 1: إعداد الحساب", body: "أنشئ حسابك وأدخل بياناتك وأكّد بريدك الإلكتروني، ثم يراجع فريقنا الحساب ويفعّله." },
        { icon: "", image: `${A}/steps/step-2.svg`, title: "الخطوة 2: التمويل", body: "قدّم طلب إيداع عبر وسائل الدفع المتاحة فعليًا وتابع حالته حتى التنفيذ." },
        { icon: "", image: `${A}/steps/step-3.svg`, title: "الخطوة 3: بدء التداول", body: "انتقل إلى منصات التداول الخارجية المعتمدة المرتبطة بخدماتنا عند توفرها." },
      ],
      cta: { label: "فتح حساب", href: "/register" },
    },
    en: {
      eyebrow: "Accounts", title: "Open your account in three steps", subtitle: "A clear path from sign-up to accessing the services.",
      steps: [
        { icon: "", image: `${A}/steps/step-1.svg`, title: "Step 1: Set up your account", body: "Create your account, enter your details and confirm your e-mail; our team then reviews and activates it." },
        { icon: "", image: `${A}/steps/step-2.svg`, title: "Step 2: Fund it", body: "Submit a deposit request through the payment methods actually available and follow it until it is executed." },
        { icon: "", image: `${A}/steps/step-3.svg`, title: "Step 3: Start trading", body: "Go to the approved external trading platforms linked to our services, where available." },
      ],
      cta: { label: "Open account", href: "/register" },
    },
  },
  {
    key: "funding", type: "funding",
    ar: {
      eyebrow: "التمويل", title: "إدارة الأموال بسهولة", subtitle: "وسائل الإيداع والسحب المتاحة، وأوقات المعالجة لكل وسيلة.",
      body: "تُقدَّم طلبات الإيداع والسحب من لوحة العميل، ويراجعها الفريق المالي قبل تنفيذها. لا يتغير الرصيد إلا بعد تنفيذ العملية فعليًا.",
      note: "ظهور شعار وسيلة دفع لا يعني وجود تكامل مباشر معها؛ الوسائل المفعّلة فقط هي المتاحة للطلبات.",
      image: `${A}/sections/funding.svg`,
    },
    en: {
      eyebrow: "Funding", title: "Manage your money with ease", subtitle: "Available deposit and withdrawal methods, with processing times for each.",
      body: "Deposit and withdrawal requests are submitted from the client dashboard and reviewed by the finance team before execution. The balance only changes once the transaction is actually executed.",
      note: "A payment method's logo does not mean a direct integration exists; only enabled methods accept requests.",
      image: `${A}/sections/funding.svg`,
    },
  },
  {
    key: "platforms", type: "platforms",
    ar: { eyebrow: "المنصات", title: "منصات التداول", subtitle: "اختر المنصة التي تناسب أسلوبك. نوضح لكل منصة ما إذا كانت مرتبطة بخدماتنا فعليًا.", image: `${A}/sections/platforms.svg`, openLabel: "زيارة المنصة" },
    en: { eyebrow: "Platforms", title: "Trading platforms", subtitle: "Choose the platform that fits your style. Each one states whether it is actually connected to our services.", image: `${A}/sections/platforms.svg`, openLabel: "Visit platform" },
  },
  {
    key: "education", type: "education",
    ar: {
      eyebrow: "الدليل", title: "تعلّم التداول", subtitle: "مقالات وفيديوهات تعليمية من الأساسيات حتى إدارة المخاطر.",
      image: `${A}/sections/education.svg`,
      topics: ["تعلم التداول", "تحليل الأسواق المالية", "تحليل الرسوم البيانية", "إدارة المخاطر", "المصطلحات المالية"],
    },
    en: {
      eyebrow: "Guide", title: "Learn to trade", subtitle: "Articles and videos from the basics to risk management.",
      image: `${A}/sections/education.svg`,
      topics: ["Learn trading", "Market analysis", "Chart analysis", "Risk management", "Financial terms"],
    },
  },
  {
    key: "security", type: "security",
    ar: {
      eyebrow: "الأمان", title: "حماية حسابك وبياناتك", subtitle: "إجراءات حماية مطبّقة فعليًا في هذا النظام.",
      image: `${A}/sections/security.svg`,
      items: [
        { icon: "lock", title: "حماية الحسابات", body: "كلمات مرور مشفّرة بخوارزمية Argon2، وقفل مؤقت بعد المحاولات الفاشلة." },
        { icon: "smartphone", title: "التحقق بخطوتين", body: "رموز تطبيق المصادقة لكل دخول، وإلزامية لفريق الإدارة." },
        { icon: "user-check", title: "حماية البيانات الشخصية", body: "كل عميل يرى بياناته فقط، مع فصل كامل بين الحسابات." },
        { icon: "key-round", title: "تشفير البيانات", body: "أسرار المصادقة مشفّرة في قاعدة البيانات، والاتصال عبر HTTPS عند النشر." },
        { icon: "shield-check", title: "حماية العمليات المالية", body: "كل تغيير في الرصيد عملية موثقة، مع موافقة ثانية على العمليات الكبيرة وسجل تدقيق لا يمكن تعديله." },
        { icon: "badge-check", title: "التحقق من الهوية", body: "مراجعة بيانات العميل ووثائقه قبل تفعيل الحساب." },
      ],
    },
    en: {
      eyebrow: "Security", title: "Protecting your account and data", subtitle: "Protections that are actually implemented in this system.",
      image: `${A}/sections/security.svg`,
      items: [
        { icon: "lock", title: "Account protection", body: "Passwords hashed with Argon2, and a temporary lock after failed attempts." },
        { icon: "smartphone", title: "Two-factor authentication", body: "Authenticator-app codes at sign-in, mandatory for staff." },
        { icon: "user-check", title: "Personal data protection", body: "Each client sees only their own data, with full separation between accounts." },
        { icon: "key-round", title: "Data encryption", body: "Authentication secrets are encrypted in the database; traffic uses HTTPS when deployed." },
        { icon: "shield-check", title: "Financial operations protection", body: "Every balance change is a documented transaction, large ones need a second approval, and the audit log cannot be edited." },
        { icon: "badge-check", title: "Identity verification", body: "Client details and documents are reviewed before an account is activated." },
      ],
    },
  },
  {
    key: "about", type: "about",
    ar: {
      eyebrow: "من نحن", title: "نبذة عن الشركة",
      body: "أضف هنا نبذة عن الشركة المشغّلة للموقع من لوحة الإدارة.",
      vision: "أضف رؤية الشركة من لوحة الإدارة.", mission: "أضف رسالة الشركة من لوحة الإدارة.",
      services: ["بوابة عملاء لمتابعة الحسابات", "كشوف حساب PDF وExcel", "دعم بالعربية والإنجليزية"],
      image: `${A}/sections/about.svg`, team: [],
    },
    en: {
      eyebrow: "About us", title: "About the company",
      body: "Add an introduction to the company operating this website from the admin panel.",
      vision: "Add the company's vision from the admin panel.", mission: "Add the company's mission from the admin panel.",
      services: ["Client portal for following accounts", "PDF and Excel statements", "Support in Arabic and English"],
      image: `${A}/sections/about.svg`, team: [],
    },
  },
  {
    key: "partners", type: "partners",
    ar: {
      eyebrow: "الشركاء", title: "كن شريكًا لنا", subtitle: "برامج الإحالة والشراكات التجارية. أرسل طلبك وسيتواصل معك فريقنا.",
      image: `${A}/sections/partners.svg`,
      items: [
        { icon: "users", title: "برنامج الإحالة", body: "عرّف الآخرين بخدماتنا وفق شروط البرنامج المعتمدة." },
        { icon: "handshake", title: "الشراكات التجارية", body: "تعاون مع شركات ومؤسسات تقدم خدمات مكملة." },
        { icon: "briefcase", title: "الوسطاء المعرّفون", body: "نموذج شراكة للمحترفين الذين يقدمون عملاء جددًا." },
      ],
      formTitle: "طلب شراكة",
    },
    en: {
      eyebrow: "Partners", title: "Become a partner", subtitle: "Referral and business partnership programmes. Send your request and our team will contact you.",
      image: `${A}/sections/partners.svg`,
      items: [
        { icon: "users", title: "Referral programme", body: "Introduce others to our services under the approved programme terms." },
        { icon: "handshake", title: "Business partnerships", body: "Work with companies and institutions offering complementary services." },
        { icon: "briefcase", title: "Introducing brokers", body: "A partnership model for professionals who introduce new clients." },
      ],
      formTitle: "Partnership request",
    },
  },
  {
    key: "support", type: "support",
    ar: { eyebrow: "الدعم", title: "نحن هنا لمساعدتك", subtitle: "تواصل معنا عبر القناة التي تناسبك، أو تصفح الأسئلة الشائعة.", image: `${A}/sections/support.svg`, formTitle: "أرسل رسالة", faqTitle: "الأسئلة الشائعة" },
    en: { eyebrow: "Support", title: "We are here to help", subtitle: "Reach us through the channel that suits you, or browse the frequently asked questions.", image: `${A}/sections/support.svg`, formTitle: "Send a message", faqTitle: "Frequently asked questions" },
  },
];
