// Default collection content for a fresh installation (bilingual).
// Availability defaults to COMING_SOON / not integrated: the operator switches
// items on only when the service really exists.

const I = "/assets/products";

export const PRODUCTS = [
  { slug: "forex", icon: `${I}/forex.svg`, nameAr: "الفوركس", nameEn: "Forex",
    shortAr: "تداول أزواج العملات الرئيسية والثانوية.", shortEn: "Trade major and minor currency pairs.",
    detailAr: "سوق العملات الأجنبية هو أكبر سوق مالي في العالم من حيث حجم التداول. يتم التداول على أزواج مثل EUR/USD وGBP/USD، ويتأثر السعر بالبيانات الاقتصادية وقرارات البنوك المركزية والأحداث العالمية.",
    detailEn: "The foreign exchange market is the largest financial market in the world by volume. Pairs such as EUR/USD and GBP/USD are traded, and prices react to economic data, central bank decisions and world events." },
  { slug: "indices", icon: `${I}/indices.svg`, nameAr: "المؤشرات", nameEn: "Indices",
    shortAr: "تعرّض لأداء مجموعة من الأسهم في صفقة واحدة.", shortEn: "Exposure to a basket of shares in one position.",
    detailAr: "تقيس المؤشرات أداء مجموعة من الأسهم في سوق أو قطاع معين، مثل مؤشرات الأسواق الأمريكية والأوروبية والآسيوية الكبرى.",
    detailEn: "Indices measure the performance of a group of shares in a market or sector, such as the major US, European and Asian benchmarks." },
  { slug: "commodities", icon: `${I}/commodities.svg`, nameAr: "السلع", nameEn: "Commodities",
    shortAr: "الطاقة والمعادن والسلع الزراعية.", shortEn: "Energy, metals and agricultural goods.",
    detailAr: "تشمل السلع المنتجات الأساسية مثل الطاقة والمعادن والمنتجات الزراعية، وتتأثر أسعارها بالعرض والطلب العالميين.",
    detailEn: "Commodities include raw goods such as energy, metals and agricultural products, priced by global supply and demand." },
  { slug: "metals", icon: `${I}/metals.svg`, nameAr: "الذهب والفضة", nameEn: "Gold and silver",
    shortAr: "المعادن الثمينة كملاذ تقليدي.", shortEn: "Precious metals, a traditional safe haven.",
    detailAr: "يُنظر إلى الذهب والفضة تقليديًا كأدوات للتحوط في فترات عدم اليقين، وتتأثر أسعارهما بالدولار وأسعار الفائدة.",
    detailEn: "Gold and silver are traditionally seen as hedges in uncertain times; their prices respond to the US dollar and interest rates." },
  { slug: "oil", icon: `${I}/oil.svg`, nameAr: "النفط", nameEn: "Oil",
    shortAr: "خام برنت وغرب تكساس الوسيط.", shortEn: "Brent and WTI crude.",
    detailAr: "يُعد النفط من أكثر السلع تداولًا، وتتأثر أسعاره بقرارات الإنتاج والمخزونات والأوضاع الجيوسياسية.",
    detailEn: "Oil is among the most traded commodities; prices respond to output decisions, inventories and geopolitics." },
  { slug: "stocks", icon: `${I}/stocks.svg`, nameAr: "الأسهم", nameEn: "Stocks",
    shortAr: "أسهم شركات عالمية كبرى.", shortEn: "Shares of major global companies.",
    detailAr: "تمثل الأسهم حصصًا في الشركات المدرجة، وتتأثر أسعارها بنتائج الشركات والقطاع والاقتصاد.",
    detailEn: "Shares represent stakes in listed companies; prices follow company results, the sector and the economy." },
  { slug: "etfs", icon: `${I}/etfs.svg`, nameAr: "صناديق المؤشرات المتداولة", nameEn: "ETFs",
    shortAr: "سلال متنوعة من الأصول في أداة واحدة.", shortEn: "Diversified baskets in a single instrument.",
    detailAr: "صناديق المؤشرات المتداولة تتبع مؤشرًا أو قطاعًا أو سلعة، وتُتداول مثل الأسهم.",
    detailEn: "Exchange-traded funds track an index, sector or commodity and trade like shares." },
  { slug: "crypto", icon: `${I}/crypto.svg`, nameAr: "العملات الرقمية", nameEn: "Cryptocurrencies",
    shortAr: "أصول رقمية عالية التقلب.", shortEn: "Highly volatile digital assets.",
    detailAr: "العملات الرقمية أصول شديدة التقلب وقد لا تكون متاحة أو مسموحة في جميع الدول. تحقّق من القيود في بلدك.",
    detailEn: "Cryptocurrencies are very volatile and may not be available or permitted in every country. Check the rules where you live." },
  { slug: "options-cfds", icon: `${I}/options.svg`, nameAr: "عقود الفروقات للخيارات", nameEn: "Options CFDs",
    shortAr: "عقود فروقات مبنية على الخيارات.", shortEn: "CFDs based on options.",
    detailAr: "عقود الفروقات على الخيارات منتجات معقدة تتطلب فهمًا جيدًا للمخاطر قبل استخدامها.",
    detailEn: "Options CFDs are complex products that require a good understanding of the risks before use." },
];

export const PLATFORMS = [
  { slug: "tradingview", nameAr: "TradingView", nameEn: "TradingView", imageUrl: "/assets/platforms/tradingview.svg", url: "https://www.tradingview.com/",
    descAr: "منصة رسوم بيانية وتحليل شائعة على الويب والهاتف.", descEn: "A popular charting and analysis platform on web and mobile.",
    featuresAr: ["رسوم بيانية متقدمة", "مؤشرات فنية", "تنبيهات الأسعار"], featuresEn: ["Advanced charts", "Technical indicators", "Price alerts"] },
  { slug: "mt4", nameAr: "MetaTrader 4", nameEn: "MetaTrader 4", imageUrl: "/assets/platforms/mt4.svg", url: "https://www.metatrader4.com/",
    descAr: "منصة تداول معروفة للكمبيوتر والهاتف.", descEn: "A well-known trading platform for desktop and mobile.",
    featuresAr: ["تداول آلي", "أدوات تحليل", "تطبيق للهاتف"], featuresEn: ["Automated trading", "Analysis tools", "Mobile app"] },
  { slug: "mt5", nameAr: "MetaTrader 5", nameEn: "MetaTrader 5", imageUrl: "/assets/platforms/mt5.svg", url: "https://www.metatrader5.com/",
    descAr: "الجيل الأحدث من MetaTrader بأطر زمنية وأدوات أكثر.", descEn: "The newer MetaTrader generation with more timeframes and tools.",
    featuresAr: ["أطر زمنية إضافية", "تقويم اقتصادي", "عمق السوق"], featuresEn: ["More timeframes", "Economic calendar", "Market depth"] },
];

export const PAYMENT_METHODS = [
  { key: "visa", nameAr: "Visa", nameEn: "Visa", kind: "CARD", logoUrl: "/assets/payments/visa.svg" },
  { key: "mastercard", nameAr: "Mastercard", nameEn: "Mastercard", kind: "CARD", logoUrl: "/assets/payments/mastercard.svg" },
  { key: "apple-pay", nameAr: "Apple Pay", nameEn: "Apple Pay", kind: "WALLET", logoUrl: "/assets/payments/apple-pay.svg" },
  { key: "google-pay", nameAr: "Google Pay", nameEn: "Google Pay", kind: "WALLET", logoUrl: "/assets/payments/google-pay.svg" },
  { key: "bank-transfer", nameAr: "تحويل بنكي", nameEn: "Bank transfer", kind: "BANK", logoUrl: "/assets/payments/bank.svg", minAmount: "50", maxAmount: "1000000" },
  { key: "e-wallets", nameAr: "المحافظ الإلكترونية", nameEn: "Electronic wallets", kind: "WALLET", logoUrl: "/assets/payments/wallet.svg" },
  { key: "crypto", nameAr: "الدفع بالعملات الرقمية", nameEn: "Cryptocurrency payments", kind: "CRYPTO", logoUrl: "/assets/payments/crypto.svg" },
] as const;

const DRAFT_AR = "مسودة: يجب استبدال هذا النص بالوثيقة القانونية المعتمدة الخاصة بالشركة المشغّلة قبل النشر.";
const DRAFT_EN = "Draft: replace this text with the operating company's approved legal document before publishing.";

export const LEGAL = [
  { slug: "privacy", titleAr: "سياسة الخصوصية", titleEn: "Privacy policy" },
  { slug: "terms", titleAr: "الشروط والأحكام", titleEn: "Terms and conditions" },
  { slug: "risk", titleAr: "سياسة الإفصاح عن المخاطر", titleEn: "Risk disclosure policy" },
  { slug: "funds", titleAr: "سياسة الإيداع والسحب", titleEn: "Deposit and withdrawal policy" },
].map((d) => ({ ...d, bodyAr: DRAFT_AR, bodyEn: DRAFT_EN }));

export const FAQS = [
  { questionAr: "كيف أفتح حسابًا؟", questionEn: "How do I open an account?",
    answerAr: "اضغط «فتح حساب» وأدخل بياناتك وأكّد بريدك الإلكتروني. يراجع فريقنا الحساب ثم يفعّله.",
    answerEn: "Click “Open account”, enter your details and confirm your e-mail. Our team reviews the account and then activates it." },
  { questionAr: "متى يظهر الإيداع في رصيدي؟", questionEn: "When does a deposit show in my balance?",
    answerAr: "بعد أن يتحقق الفريق المالي من وصول المبلغ ويسجّل العملية. تقديم الطلب أو الموافقة عليه لا يغيّر الرصيد.",
    answerEn: "Once the finance team confirms the funds arrived and records the transaction. Submitting or approving a request does not change the balance." },
  { questionAr: "كيف أفعّل التحقق بخطوتين؟", questionEn: "How do I enable two-factor authentication?",
    answerAr: "من لوحة العميل > الأمان، امسح رمز QR بتطبيق مصادقة وأدخل الرمز المكوّن من 6 أرقام.",
    answerEn: "In the client dashboard > Security, scan the QR code with an authenticator app and enter the 6-digit code." },
  { questionAr: "هل يمكنني تنزيل كشف حسابي؟", questionEn: "Can I download my statement?",
    answerAr: "نعم، بصيغة PDF أو Excel أو طباعته مباشرة من سجل العمليات.",
    answerEn: "Yes, as PDF or Excel, or print it straight from the transaction history." },
];
