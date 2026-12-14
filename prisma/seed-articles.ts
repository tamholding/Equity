// General educational articles (factual, no product or performance claims).
const img = (n: string) => `/assets/education/${n}.svg`;

export const EDUCATION_ARTICLES = [
  {
    slug: "what-is-trading", kind: "EDUCATION" as const, category: "basics", imageUrl: img("basics"), isPublished: true, sortOrder: 1,
    titleAr: "ما هو التداول عبر الإنترنت؟", titleEn: "What is online trading?",
    excerptAr: "مقدمة مبسطة عن شراء الأدوات المالية وبيعها عبر الإنترنت.", excerptEn: "A simple introduction to buying and selling financial instruments online.",
    bodyAr: "التداول عبر الإنترنت هو شراء الأدوات المالية وبيعها من خلال منصة إلكترونية.\n\n## الأسواق الرئيسية\n- العملات (الفوركس)\n- المؤشرات\n- السلع والمعادن\n- الأسهم\n\n## قبل أن تبدأ\nافهم المنتج والتكاليف والمخاطر، وابدأ بمبالغ تستطيع تحمل خسارتها.",
    bodyEn: "Online trading means buying and selling financial instruments through an electronic platform.\n\n## Main markets\n- Currencies (forex)\n- Indices\n- Commodities and metals\n- Shares\n\n## Before you start\nUnderstand the product, its costs and its risks, and start with amounts you can afford to lose.",
  },
  {
    slug: "market-analysis", kind: "EDUCATION" as const, category: "analysis", imageUrl: img("analysis"), isPublished: true, sortOrder: 2,
    titleAr: "التحليل الأساسي والفني", titleEn: "Fundamental and technical analysis",
    excerptAr: "طريقتان رئيسيتان لفهم حركة الأسعار.", excerptEn: "Two main ways to understand price movements.",
    bodyAr: "## التحليل الأساسي\nيدرس العوامل الاقتصادية مثل أسعار الفائدة والتضخم ونتائج الشركات.\n\n## التحليل الفني\nيدرس حركة السعر السابقة عبر الرسوم البيانية والمؤشرات للبحث عن أنماط متكررة.\n\nلا تضمن أي طريقة نتائج مؤكدة.",
    bodyEn: "## Fundamental analysis\nStudies economic factors such as interest rates, inflation and company results.\n\n## Technical analysis\nStudies past price movement through charts and indicators, looking for recurring patterns.\n\nNeither method guarantees results.",
  },
  {
    slug: "reading-charts", kind: "EDUCATION" as const, category: "charts", imageUrl: img("charts"), isPublished: true, sortOrder: 3,
    titleAr: "قراءة الرسوم البيانية والشموع اليابانية", titleEn: "Reading charts and candlesticks",
    excerptAr: "كيف تقرأ سعر الافتتاح والإغلاق والأعلى والأدنى.", excerptEn: "How to read open, close, high and low.",
    bodyAr: "تعرض الشمعة اليابانية أربعة أسعار لفترة زمنية: الافتتاح والإغلاق والأعلى والأدنى.\n\n- جسم الشمعة: بين الافتتاح والإغلاق\n- الظلال: أعلى وأدنى سعر\n\nاختيار الإطار الزمني يغيّر الصورة كثيرًا، لذا قارن بين أكثر من إطار.",
    bodyEn: "A candlestick shows four prices for a period: open, close, high and low.\n\n- The body: between open and close\n- The wicks: the highest and lowest price\n\nThe timeframe changes the picture a lot, so compare more than one.",
  },
  {
    slug: "risk-management", kind: "EDUCATION" as const, category: "risk", imageUrl: img("risk"), isPublished: true, sortOrder: 4,
    titleAr: "أساسيات إدارة المخاطر", titleEn: "Risk management basics",
    excerptAr: "حجم الصفقة وأوامر وقف الخسارة والرافعة المالية.", excerptEn: "Position size, stop-loss orders and leverage.",
    bodyAr: "## حجم الصفقة\nحدد نسبة صغيرة من رأس المال للمخاطرة في كل صفقة.\n\n## وقف الخسارة\nأمر يغلق الصفقة عند سعر محدد للحد من الخسارة، وقد لا يُنفذ بالسعر نفسه في الأسواق السريعة.\n\n## الرافعة المالية\nتضخم الأرباح والخسائر معًا، وقد تؤدي إلى خسارة سريعة لرأس المال.",
    bodyEn: "## Position size\nRisk only a small share of your capital on each trade.\n\n## Stop-loss\nAn order that closes a position at a set price to limit losses; in fast markets it may not fill at that exact price.\n\n## Leverage\nIt magnifies both gains and losses and can lead to a rapid loss of capital.",
  },
  {
    slug: "financial-terms", kind: "EDUCATION" as const, category: "glossary", imageUrl: img("glossary"), isPublished: true, sortOrder: 5,
    titleAr: "مصطلحات مالية أساسية", titleEn: "Essential financial terms",
    excerptAr: "فرق السعر، الهامش، النقطة، وغيرها.", excerptEn: "Spread, margin, pip and more.",
    bodyAr: "- فرق السعر (Spread): الفرق بين سعر البيع وسعر الشراء.\n- الهامش (Margin): المبلغ المطلوب لفتح صفقة برافعة مالية.\n- النقطة (Pip): أصغر وحدة تغيير معتادة في سعر زوج العملات.\n- العقد مقابل الفروقات (CFD): عقد على فرق السعر دون امتلاك الأصل.",
    bodyEn: "- Spread: the difference between the buy and sell price.\n- Margin: the amount needed to open a leveraged position.\n- Pip: the usual smallest price change of a currency pair.\n- Contract for difference (CFD): a contract on the price difference without owning the asset.",
  },
];
