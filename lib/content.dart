import 'package:flutter/material.dart';

import 'theme.dart';

// Words and fixed content of the app: labels for the API's codes, area centres, steps, and the knowledge articles.

const kStatusLabel = {
  'pending': 'بانتظار نحّال',
  'accepted': 'تم القبول',
  'on_the_way': 'قيد التنفيذ',
  'done': 'مكتمل',
  'cancelled': 'ملغى',
};

Color statusColor(String s) => switch (s) {
      'pending' => AppColors.muted,
      'accepted' => AppColors.info,
      'on_the_way' => AppColors.honeyDark,
      'done' => AppColors.success,
      _ => AppColors.danger,
    };

const kLevelLabel = {'high': 'خطورة عالية', 'medium': 'خطورة متوسطة', 'low': 'خطورة منخفضة'};

Color levelColor(String l) => switch (l) {
      'high' => AppColors.danger,
      'medium' => AppColors.honeyDark,
      _ => AppColors.info,
    };

const kPesticides = {
  'insecticide': 'مبيد حشري',
  'mosquito_fog': 'رش ضبابي للبعوض',
  'fungicide': 'مبيد فطري',
  'herbicide': 'مبيد أعشاب',
};
const kSources = {'farm': 'مزرعة', 'municipality': 'البلدية', 'company': 'شركة مكافحة', 'other': 'أخرى'};
const kSizes = {'small': 'تجمّع صغير', 'medium': 'تجمّع متوسط', 'large': 'تجمّع كبير'};
const kPurposes = {'honey': 'إنتاج العسل', 'pollination': 'تلقيح المزروعات', 'education': 'تعليمي', 'environment': 'دعم البيئة'};
const kCategories = {'sustainability': 'حلول الاستدامة', 'experience': 'تجارب', 'research': 'أبحاث', 'question': 'أسئلة'};

Color categoryColor(String c) => switch (c) {
      'sustainability' => AppColors.success,
      'research' => AppColors.info,
      'question' => AppColors.honeyDark,
      _ => AppColors.navySoft,
    };

List<String> stepsFor(String type) => type == 'rescue'
    ? const ['تم استلام الطلب', 'قبول نحّال قريب للطلب', 'النحّال في الطريق', 'تم نقل النحل بأمان']
    : const ['تم استلام الطلب', 'زيارة تقييم الموقع', 'تجهيز المنحل والظلة', 'تركيب الخلايا والمتابعة'];

/// Approximate centres of the areas in the list (used when the person does not place a pin themselves).
const kAreaCenters = <String, (double, double)>{
  'الجهراء': (29.3375, 47.6581),
  'القصر': (29.3520, 47.7000),
  'تيماء': (29.3230, 47.6750),
  'العبدلي': (29.9800, 47.7700),
  'الوفرة': (28.6400, 47.9300),
  'كبد': (29.2000, 47.7800),
  'صباح السالم': (29.2570, 48.0570),
  'حولي': (29.3390, 48.0290),
  'السالمية': (29.3340, 48.0760),
  'الفروانية': (29.2770, 47.9580),
  'الأحمدي': (29.0770, 48.0830),
  'الفنطاس': (29.1700, 48.1200),
  'كيفان': (29.3400, 47.9600),
  'الشويخ': (29.3500, 47.9300),
};

const kSurvey = [
  ('لو وجدت نحلاً في بيتك، ماذا تفعل؟', ['أقتله بالمبيد', 'أتركه حتى يرحل', 'أتصل بنحّال لينقله', 'لا أعرف']),
  ('هل تعرف أن النحل يلقّح كثيراً من الخضار والفواكه التي نأكلها؟', ['نعم، أعرف ذلك جيداً', 'سمعت عن ذلك قليلاً', 'لا أعرف']),
  ('هل تعرف أن رش المبيدات قد يقتل النحل؟', ['نعم', 'لست متأكداً', 'لا']),
  ('هل توافق على وجود منحل صغير في بيتك أو مزرعتك؟', ['نعم، أرحّب بذلك', 'ربما إذا كان آمناً', 'لا أوافق']),
  ('كيف تقيّم معرفتك بالنحل وتربيته في الكويت؟', ['ممتازة', 'متوسطة', 'ضعيفة']),
];

class Article {
  const Article({
    required this.id,
    required this.title,
    required this.category,
    required this.minutes,
    required this.summary,
    required this.icon,
    required this.color,
    required this.sections,
  });

  final String id;
  final String title;
  final String category;
  final int minutes;
  final String summary;
  final IconData icon;
  final Color color;
  final List<(String, String)> sections;
}

const kArticleCategories = ['الكل', 'أساسيات', 'المناخ', 'الإنقاذ', 'المبيدات', 'الزراعة', 'المناحل'];

const kArticles = [
  Article(
    id: 'a1',
    title: 'لماذا النحل مهم لحياتنا؟',
    category: 'أساسيات',
    minutes: 3,
    summary: 'النحل لا يعطينا العسل فقط، بل يلقّح جزءاً كبيراً من النباتات والمحاصيل التي نأكلها كل يوم.',
    icon: Icons.emoji_nature_rounded,
    color: AppColors.honeyDark,
    sections: [
      ('النحل والتلقيح', 'عندما تنتقل النحلة من زهرة إلى أخرى تنقل حبوب اللقاح بينها، فتتكوّن الثمار والبذور. كثير من الخضار والفواكه مثل الخيار والبطيخ والطماطم تعتمد على هذا التلقيح.'),
      ('أكثر من مجرد عسل', 'ينتج النحل العسل وشمع العسل وحبوب اللقاح والعكبر (البروبوليس)، وكلها منتجات مفيدة في الغذاء والصحة.'),
      ('ماذا لو اختفى النحل؟', 'قلة النحل تعني محاصيل أقل وأسعاراً أعلى، وتأثر النظام البيئي كله. لذلك حماية كل نحلة مسؤولية مشتركة بيننا جميعاً.'),
    ],
  ),
  Article(
    id: 'a2',
    title: 'كيف يعيش النحل في صيف الكويت؟',
    category: 'المناخ',
    minutes: 5,
    summary: 'حرارة الصيف التي تتجاوز 45 درجة مئوية من أكبر التحديات أمام النحل، ويحتاج إلى الظل والماء ليبرّد خليته.',
    icon: Icons.wb_sunny_rounded,
    color: Color(0xFFE0752B),
    sections: [
      ('النحل مكيّف طبيعي', 'يحافظ النحل على حرارة الحضنة قرب 35 درجة. وعندما تشتد الحرارة يجلب الماء ويرفرف بأجنحته لتبريد الخلية بالتبخير.'),
      ('خطر الحرارة الشديدة', 'إذا تجاوزت حرارة الخلية حدها قد يلين الشمع وتموت الحضنة، وقد يهجر النحل خليته بالكامل.'),
      ('حلول عملية', 'ضع الخلايا تحت ظلة موجّهة مع مسار الشمس، ووفّر ماءً نظيفاً قريباً، وارفع الخلايا عن الأرض الساخنة، واطلِ أسطحها بلون فاتح.'),
    ],
  ),
  Article(
    id: 'a3',
    title: 'وجدت نحلاً في بيتك؟ هذا ما تفعله',
    category: 'الإنقاذ',
    minutes: 2,
    summary: 'طرد النحل غالباً هادئ ويبحث عن بيت جديد. لا تقتله، بل اطلب نحّالاً لنقله بأمان.',
    icon: Icons.volunteer_activism_rounded,
    color: AppColors.success,
    sections: [
      ('لا داعي للخوف', 'الطرد مجموعة نحل خرجت مع ملكتها تبحث عن مسكن جديد، وتكون عادةً هادئة لأنها لا تدافع عن خلية.'),
      ('ما الذي يجب تجنّبه؟', 'لا ترش المبيد أو الماء، ولا تحاول إبعاد النحل بالدخان أو العصا، وأبعد الأطفال والحيوانات الأليفة.'),
      ('الخطوة الصحيحة', 'صوّر النحل من مسافة آمنة، ثم اطلب الإنقاذ من التطبيق. سيصل نحّال قريب وينقل النحل إلى منحل آمن.'),
    ],
  ),
  Article(
    id: 'a4',
    title: 'المبيدات والنحل: كيف نحمي المناحل؟',
    category: 'المبيدات',
    minutes: 4,
    summary: 'كثير من المبيدات الحشرية سامة للنحل، والتنسيق المسبق بين من يرش والنحّال ينقذ آلاف النحلات.',
    icon: Icons.science_rounded,
    color: AppColors.danger,
    sections: [
      ('كيف تؤذي المبيدات النحل؟', 'قد يموت النحل مباشرة عند ملامسة المبيد، أو يحمل بقاياه إلى الخلية فتتأثر الحضنة والملكة.'),
      ('أفضل وقت للرش', 'الرش في المساء المتأخر أو الصباح الباكر، حين يقل نشاط النحل، يقلل الضرر كثيراً.'),
      ('دور التنبيه المسبق', 'عندما يعلم النحّال بموعد الرش يستطيع إغلاق الخلايا أو نقلها مؤقتاً. لذلك بلّغ عن أي رش تعرفه عبر التطبيق.'),
    ],
  ),
  Article(
    id: 'a5',
    title: 'نباتات صديقة للنحل في الكويت',
    category: 'الزراعة',
    minutes: 4,
    summary: 'ازرع في حديقتك نباتات تتحمّل الحرارة وتوفر الرحيق للنحل على مدار العام.',
    icon: Icons.local_florist_rounded,
    color: Color(0xFF8E5BC9),
    sections: [
      ('السدر', 'من أهم أشجار الرحيق في المنطقة، وعسل السدر من أشهر أنواع العسل.'),
      ('الأكاسيا والبرسيم', 'تتحمّل الجفاف وتزهر لفترات طويلة، فتوفر غذاءً مستمراً للنحل.'),
      ('نصائح للزراعة', 'نوّع النباتات لتزهر في مواسم مختلفة، وتجنّب رش حديقتك بالمبيدات أثناء التزهير.'),
    ],
  ),
  Article(
    id: 'a6',
    title: 'خطوات إنشاء منحل منزلي',
    category: 'المناحل',
    minutes: 6,
    summary: 'منحل صغير في بيتك ممكن وآمن إذا اخترت المكان المناسب وتابعه نحّال خبير.',
    icon: Icons.hive_rounded,
    color: AppColors.navySoft,
    sections: [
      ('اختيار المكان', 'مكان مظلل بعيد عن ممرات الناس، قريب من مصدر ماء، وبعيد عن رش المبيدات.'),
      ('التجهيز', 'تحتاج إلى خلية خشبية وقاعدة مرتفعة وظلة، ويفضّل أن يتولى نحّال معتمد التركيب.'),
      ('المتابعة', 'افحص الخلية دورياً مع النحّال، وراقب الماء والحرارة خاصة في أشهر الصيف.'),
    ],
  ),
];
