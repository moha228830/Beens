# Builds board.html: the printable sheets of the science-fair board (A4, Arabic), then: node render.js
import html, io
import qrcode, qrcode.image.svg

TRIAL = 'https://app.tapnova.dev/p/YOPCA1gDa7KQYUFuPreajz2V1xOHCXVx'
REPO = 'https://github.com/moha228830/Beens'
SHOTS = '../booklet/shots/'

def esc(s):
    return html.escape(s, quote=False)

def qr_svg(url):
    buf = io.BytesIO()
    qrcode.make(url, image_factory=qrcode.image.svg.SvgPathImage, border=1).save(buf)
    svg = buf.getvalue().decode()
    return svg[svg.index('<svg'):]

VISION = 'الرؤية: نظام تعليمي يساهم في الازدهار الاقتصادي والاجتماعي في دولة الكويت'
MISSION = 'الرسالة: غرس القيم والأخلاق والمواطنة المستنيرة في نفوس المتعلمين'

sheets = []

def sheet(num, title, icon, body, cls='', sub=''):
    sheets.append(f'''<section class="sheet {cls}">
  <div class="band"><div class="logo-slot">شعار<br>الوزارة</div><div class="vision">{esc(VISION)}</div><div class="logo-slot">شعار<br>الدولة</div></div>
  <div class="frame">
    <div class="title"><span class="badge">{num}</span><h2>{esc(title)}</h2><span class="ico">{icon}</span></div>
    {f'<p class="sub">{esc(sub)}</p>' if sub else ''}
    <div class="body">{body}</div>
  </div>
  <div class="mission">{esc(MISSION)}</div>
</section>''')

# ------------------------------------------------------------------ title (landscape)
title_sheet = f'''<section class="sheet land titlesheet">
  <div class="band"><div class="logo-slot">شعار<br>الوزارة</div><div class="vision">{esc(VISION)}</div><div class="logo-slot">شعار<br>الدولة</div></div>
  <div class="t-in">
    <div class="t-meta">
      <p>الإدارة العامة لمنطقة <span class="fill"></span> التعليمية</p>
      <p>مدرسة <span class="fill"></span></p>
      <p>قسم العلوم · مجال العلوم البيئية والتكنولوجيا</p>
    </div>
    <p class="t-label">العنوان</p>
    <div class="t-box"><h1>توظيف التكنولوجيا الحديثة في دعم استدامة تربية النحل بدولة الكويت</h1>
      <p>تطبيق «نحّال الكويت» · كل نحلة لها مكان 🐝</p></div>
    <div class="t-people">
      <p>إعداد الطالب/ـة: <span class="fill long"></span></p>
      <p>المعلم/ـة المشرف/ـة: <span class="fill long"></span></p>
      <p>العام الدراسي: 2026 / 2027</p>
    </div>
  </div>
  <div class="mission">{esc(MISSION)}</div>
</section>'''

# ------------------------------------------------------------------ 1 summary
sheet(1, 'ملخص المشروع', '📌', '''
<ul class="dots big">
  <li>مشروعنا تطبيق ذكي اسمه <b>«نحّال الكويت»</b> يوظّف التكنولوجيا الحديثة لحماية النحل ودعم استدامة تربيته في الكويت.</li>
  <li><b>إنقاذ النحل بدل قتله:</b> من يجد نحلاً في بيته يطلب نقله، فيصل الطلب فوراً إلى أقرب نحّال معتمد.</li>
  <li><b>تنبيه المبيدات:</b> يُبلَّغ عن موعد الرش، فيصل التنبيه للنحّالين القريبين ليحموا خلاياهم قبل الموعد.</li>
  <li><b>زيادة المناحل:</b> خدمة لطلب منحل صغير في البيت أو المزرعة أو المدرسة.</li>
  <li><b>مجتمع ومعرفة:</b> يجمع رواد النحل ليتبادلوا التجارب وحلول الاستدامة، مع مكتبة معرفة مبسطة.</li>
  <li><b>بحث علمي حقيقي:</b> التطبيق يقيس فرضيات المشروع تلقائياً من بيانات الاستخدام، وتعرضها لوحة المشرف.</li>
  <li><b>كيف بنيناه:</b> بمساعدة الذكاء الاصطناعي <b>Claude</b> وأداة <b>Tapnova</b> لبناء التطبيق وتجربته.</li>
</ul>
<div class="motto">لأن كل نحلة لها مكان 🐝</div>''')

# ------------------------------------------------------------------ 2 introduction & problem
sheet(2, 'المقدمة ومشكلة البحث', '🔍', '''
<p class="lead">النحل من أهم الكائنات الحية على الأرض؛ فهو لا يعطينا العسل فقط، بل يلقّح كثيراً من النباتات والمحاصيل التي نأكلها كل يوم.</p>
<div class="facts">
  <div><b dir="ltr">+45°</b><span>حرارة الصيف في الكويت</span></div>
  <div><b dir="ltr">32–36°</b><span>الحرارة المناسبة داخل الخلية</span></div>
  <div><b>حتى 90%</b><span>فقد النحل في الموسم كما يذكر نحّالون كويتيون</span></div>
</div>
<p>يواجه النحل في الكويت تحديات كبيرة: حرارة شديدة، وقلة المراعي الخضراء، ورش المبيدات، وقتل كثير من الناس للنحل عندما يجدونه في بيوتهم؛ فيضطر النحّالون إلى استيراد النحل كل عام.</p>
<div class="callout"><h3>مشكلة البحث</h3><p>فقدان أعداد كبيرة من النحل في الكويت بسبب المناخ والمبيدات وقلة الوعي، مع غياب وسيلة تجمع المجتمع والنحّالين لحمايته.</p></div>
<div class="callout q"><h3>سؤال البحث</h3><p>هل يمكن لتطبيق ذكي يجمع المجتمع أن يقلل فقدان النحل ويدعم استدامة تربيته في الكويت؟</p></div>''')

# ------------------------------------------------------------------ 3 goals
goals = [('🐝', 'إنقاذ النحل بدل قتله', 'من خلال خدمة طلب نقل النحل إلى نحّال قريب.'),
         ('⚠️', 'حماية المناحل من المبيدات', 'بتنبيه النحّالين قبل موعد الرش في مناطقهم.'),
         ('🏡', 'زيادة عدد المناحل', 'في البيوت والمزارع والمدارس، بخدمة طلب إنشاء منحل.'),
         ('📚', 'نشر المعرفة الصحيحة', 'عن النحل وطرق تربيته في بيئة الكويت.'),
         ('👥', 'جمع رواد النحل', 'في مجتمع واحد يتبادل الخبرات والتجارب.'),
         ('🔬', 'تشجيع البحث العلمي المجتمعي', 'بنشر حلول الاستدامة — مثل الظلة الموجّهة مع مسار الشمس — ليجربها الناس.')]
sheet(3, 'أهداف المشروع', '🎯', cls='land', body='<p class="lead">يهدف المشروع إلى:</p><div class="goals">' + ''.join(
    f'<div class="goal"><span class="gi">{i}</span><div><h4>{k + 1}. {esc(t)}</h4><p>{esc(d)}</p></div></div>' for k, (i, t, d) in enumerate(goals)) + '</div>')

# ------------------------------------------------------------------ 4 hypotheses
hyps = [('إذا توفّرت خدمة سهلة وسريعة لطلب نقل النحل، فإن الناس سيختارون نقل النحل بدل قتله بالمبيدات.', 'استبيان قبل استخدام التطبيق وبعده: «لو وجدت نحلاً في بيتك، ماذا تفعل؟»'),
        ('إذا وصل تنبيه رش المبيدات إلى النحّالين قبل موعد الرش، فإن خسائر النحل بسبب المبيدات ستقل.', 'سؤال النحّالين عن الخسائر قبل التنبيهات وبعدها، وعدد الخلايا التي أُمِّنت.'),
        ('إذا سهّل التطبيق إنشاء المناحل في البيوت والمزارع، فإن عدد خلايا النحل في الكويت سيزداد.', 'حساب عدد طلبات إنشاء المناحل والخلايا المطلوبة خلال مدة التجربة.'),
        ('إذا تشارك رواد النحل تجاربهم وأبحاثهم في مجتمع واحد، فإن حلول الاستدامة ستنتشر بينهم أسرع.', 'عدد من جرّبوا حلاً منشوراً، وعدد التجارب والأبحاث التي أضافها المستخدمون.')]
sheet(4, 'فرضيات المشروع', '💡', cls='land', body='<div class="hyps">' + ''.join(
    f'<div class="hyp"><span class="f">ف{k + 1}</span><div><p class="h">{esc(h)}</p><p class="m"><b>طريقة الاختبار:</b> {esc(m)}</p></div></div>' for k, (h, m) in enumerate(hyps)) + '</div>')

# ------------------------------------------------------------------ 5 variables
sheet(5, 'متغيرات الدراسة', '🧮', cls='land', body=f'''<div class="varsgrid"><div class="vcol">
<table class="vars">
  <tr><th>المتغير المستقل (x)</th><td>استخدام التطبيق وخدماته: إنقاذ النحل، تنبيه المبيدات، إنشاء المناحل، مجتمع الرواد، الأبحاث.</td></tr>
  <tr><th>المتغيرات التابعة (y)</th><td>سلوك الناس تجاه النحل، خسائر النحل بسبب المبيدات، عدد المناحل الجديدة، انتشار حلول الاستدامة.</td></tr>
  <tr><th>المتغيرات الثابتة</th><td><ul class="tight">
    <li>نفس الاستبيان المدمج في التطبيق: 5 أسئلة ثابتة بنفس الصيغة قبل الاستخدام وبعده (الصورة).</li>
    <li>نفس نسخة التطبيق وخدماته لجميع المشاركين.</li>
    <li>نفس مدة التجربة لجميع المشاركين.</li>
    <li>نفس طريقة حساب النتائج: آلياً من لوحة المشرف دون إدخال يدوي.</li></ul></td></tr>
  <tr><th>عينة الدراسة</th><td>30 شخصاً على الأقل من المجتمع، و10–20 نحّالاً في الكويت.</td></tr>
</table>
<table class="levels">
  <tr><th>استخدام التطبيق (x)</th><td>لا يستخدم</td><td>قليل</td><td>متوسط</td><td>كثير</td></tr>
  <tr><th>حماية النحل (y)</th><td>منخفضة</td><td>مقبولة</td><td>جيدة</td><td>عالية</td></tr>
</table>
<p class="note">نتوقع: كلما زاد استخدام خدمات التطبيق، زادت حماية النحل وقلّ فقدانه.</p></div>
<figure class="ph"><div class="bz"><img src="{SHOTS}app-survey.jpg"></div><figcaption>الاستبيان المدمج في التطبيق (قبل / بعد)</figcaption></figure>
</div>''')

# ------------------------------------------------------------------ 6 tools
tools = [('📱', 'هاتف ذكي', 'لتشغيل التطبيق (أندرويد أو آيفون).'), ('🦋', 'Flutter', 'لغة وأداة بناء التطبيق بواجهة عربية.'),
         ('🖥️', 'خادم Node.js', 'يستقبل الطلبات ويوجّهها لأقرب نحّال.'), ('🗄️', 'قاعدة بيانات PostgreSQL', 'تحفظ الطلبات والتنبيهات والاستبيانات.'),
         ('🗺️', 'خرائط OpenStreetMap', 'خرائط مجانية لتحديد المواقع والمسافات.'), ('📊', 'لوحة المشرف (موقع ويب)', 'لاعتماد النحّالين وقياس الفرضيات.'),
         ('📝', 'استبيان مدمج في التطبيق', '5 أسئلة ثابتة قبل الاستخدام وبعده.'), ('💾', 'GitHub', 'لحفظ الكود المصدري ومشاركته.'),
         ('🤖', 'Claude (ذكاء اصطناعي)', 'مساعد برمجة من شركة Anthropic ساعدنا في التصميم والبرمجة والاختبار.'),
         ('🚀', 'أداة Tapnova', 'لبناء التطبيق وتشغيله وتجربته على جوال افتراضي ومشاركته: app.tapnova.dev')]
sheet(6, 'أدوات المشروع', '🧰', cls='land', body='<div class="tools">' + ''.join(
    f'<div class="tool"><span>{i}</span><div><h4>{k + 1}- {esc(t)}</h4><p>{esc(d)}</p></div></div>' for k, (i, t, d) in enumerate(tools)) + '</div>')

# ------------------------------------------------------------------ 7 procedure
steps = ['الشعور بمشكلة فقدان النحل في الكويت وصعوبة حمايته.', 'عقد اجتماع مع الطلاب المشاركين لتحديد المشكلة ووضع الفرضيات.',
         'جمع المعلومات من النحّالين والمراجع عن أسباب فقد النحل.', 'تصميم واجهات التطبيق ورسم رحلة المستخدم والنحّال.',
         'برمجة التطبيق والخادم ولوحة المشرف بمساعدة الذكاء الاصطناعي Claude وأداة Tapnova، وربطها بقاعدة بيانات حقيقية.', 'تجربة التطبيق على جوال افتراضي في Tapnova واختباره وإصلاح الأخطاء.',
         'توزيع التطبيق على العينة (30 شخصاً و10–20 نحّالاً) مع الاستبيان القبلي.', 'تحليل النتائج من لوحة المشرف ومقارنتها بالفرضيات.']
sheet(7, 'الإجراء (خطوات العمل)', '🪜', cls='land', body='<ol class="steps">' + ''.join(f'<li><span>{k + 1}</span><p>{esc(s)}</p></li>' for k, s in enumerate(steps)) + '</ol>')

# ------------------------------------------------------------------ 8 app screens
def ph(src, cap):
    return f'<figure class="ph"><div class="bz"><img src="{SHOTS}{src}"></div><figcaption>{esc(cap)}</figcaption></figure>'
sheet(8, 'واجهات التطبيق', '📱', '<div class="phones">' + ''.join(ph(s, c) for s, c in [
    ('app-home.jpg', 'الرئيسية'), ('app-rescue.jpg', 'طلب إنقاذ نحل'), ('app-tracking.jpg', 'تتبّع الطلب'),
    ('app-alerts.jpg', 'تنبيهات الرش'), ('app-community.jpg', 'مجتمع الرواد'), ('app-apiary.jpg', 'طلب منحل')]) + '</div>')

# ------------------------------------------------------------------ 9 keeper + dashboard
sheet(9, 'تطبيق النحّال ولوحة المشرف', '🧑‍🌾', '<div class="phones three">' + ''.join(ph(s, c) for s, c in [
    ('keeper-incoming.jpg', 'الطلبات الواردة للنحّال'), ('keeper-tasks.jpg', 'مهام النحّال'), ('keeper-alerts.jpg', 'تأمين الخلايا من الرش')]) +
    f'</div><figure class="dash"><div class="bar"><i></i><i></i><i></i></div><img src="{SHOTS}dash-keepers.png"><figcaption>لوحة المشرف: اعتماد النحّالين قبل أن تصلهم الطلبات</figcaption></figure>')

# ------------------------------------------------------------------ 10 results (template, filled after the trial)
def chart_frame(title):
    return f'<div class="chart"><p>{esc(title)}</p><div class="axes"><span class="y">قبل</span><span class="y2">بعد</span></div></div>'
sheet(10, 'النتائج والاستنتاج', '📈', f'''
<p class="lead">تُحسب النتائج تلقائياً من بيانات التطبيق الحقيقية وتظهر في لوحة المشرف، ثم تُنقل إلى هذا الجدول بعد انتهاء مدة التجربة.</p>
<table class="res">
  <tr><th>المؤشر</th><th>قبل التطبيق</th><th>بعد التطبيق</th></tr>
  <tr><td>ف1: من سيقتلون النحل بالمبيد</td><td></td><td></td></tr>
  <tr><td>ف1: من سيطلبون نحّالاً لنقله</td><td></td><td></td></tr>
  <tr><td>ف2: خلايا فُقدت بسبب الرش</td><td></td><td></td></tr>
  <tr><td>ف3: طلبات إنشاء المناحل (عدد)</td><td colspan="2"></td></tr>
  <tr><td>ف4: مرات تجربة حلول الاستدامة</td><td colspan="2"></td></tr>
</table>
<div class="charts">{chart_frame('ف1: سلوك الناس تجاه النحل')}{chart_frame('ف2: خسائر النحّالين')}</div>
<div class="callout"><h3>الاستنتاج</h3><p class="lines"><span></span><span></span><span></span></p></div>''')

# ------------------------------------------------------------------ 11 notes / difficulties
notes = [('لا نملك مفتاح خرائط Google المدفوع.', 'استخدمنا خرائط OpenStreetMap المجانية، فعملت الخرائط وحساب المسافات دون أي تكلفة.'),
         ('خصوصية رقم صاحب الطلب.', 'لا يظهر رقمه للنحّال إلا بعد قبول الطلب، ويستطيع المستخدم حذف حسابه وكل بياناته.'),
         ('ضمان أن من ينقل النحل شخص موثوق.', 'أضفنا لوحة مشرف يعتمد منها النحّالين قبل أن تصلهم أي طلبات.'),
         ('دعم اللغة العربية والكتابة من اليمين لليسار.', 'صمّمنا كل الواجهات عربية بالكامل مع خطوط واضحة.'),
         ('قياس الفرضيات بدقة دون إدخال يدوي.', 'جعلنا التطبيق يحسب النتائج تلقائياً من الاستخدام الفعلي.')]
sheet(11, 'الملاحظات (الصعوبات وحلولها)', '📝', '<div class="notes">' + ''.join(
    f'<div class="nt"><p class="p"><b>الصعوبة:</b> {esc(a)}</p><p class="s"><b>الحل:</b> {esc(b)}</p></div>' for a, b in notes) + '</div>')

# ------------------------------------------------------------------ 12 recommendations
recs = ['ربط التطبيق بالبلدية والهيئة العامة لشؤون الزراعة لنشر مواعيد الرش الرسمية تلقائياً.',
        'إضافة حساسات حرارة ورطوبة داخل الخلايا ترسل قراءاتها للتطبيق وتنبّه النحّال عند الخطر.',
        'إرسال إشعارات فورية إلى الجوال عند وصول طلب إنقاذ أو تنبيه رش.',
        'تعميم خدمة «منحل في كل مدرسة» لنشر الوعي بين الطلاب.',
        'إضافة اللغة الإنجليزية لخدمة المقيمين في الكويت.',
        'التعاون مع الجمعيات التعاونية لتسويق عسل النحّالين المحليين.']
sheet(12, 'التوصيات والمقترحات', '🚀', '<ul class="dots big">' + ''.join(f'<li>{esc(r)}</li>' for r in recs) + '</ul>')

# ------------------------------------------------------------------ 13 references
refs = [('منظمة الأغذية والزراعة (FAO): أهمية النحل والملقّحات للغذاء والزراعة — Why bees matter', 'https://www.unccd.int/resources/unccd-library/why-bees-matter-importance-bees-and-other-pollinators-food-and-agriculture'),
        ('منظمة الأغذية والزراعة (FAO): خدمات التلقيح من أجل زراعة مستدامة', 'https://www.fao.org/pollination/about'),
        ('منظمة الأغذية والزراعة (FAO): لماذا نحتاج النحل لمستقبل غذائي صحي', 'https://www.fao.org/newsroom/story/Why-we-need-bees-for-a-nutritious-future/en'),
        ('PreventionWeb: موجات الحر الشديدة تعطّل تبريد خلايا النحل', 'https://www.preventionweb.net/news/extreme-heat-waves-disrupt-honey-bee-thermoregulation-and-threaten-colony-survival'),
        ('Rudaw: الحرارة الشديدة تهدد خلايا النحل في المنطقة', 'https://rudaw.net/english/categories/kurdistan/888290'),
        ('Claude — مساعد الذكاء الاصطناعي من Anthropic (استُخدم في التصميم والبرمجة)', 'https://claude.ai'),
        ('Tapnova — أداة بناء التطبيقات وتشغيلها وتجربتها (استُخدمت في بناء التطبيق واختباره)', 'https://app.tapnova.dev'),
        ('توثيق Flutter الرسمي', 'https://docs.flutter.dev'),
        ('خرائط OpenStreetMap', 'https://www.openstreetmap.org'),
        ('الكود المصدري لمشروع نحّال الكويت', REPO)]
sheet(13, 'المصادر والمراجع', '📚', cls='land', body='<ul class="refs">' + ''.join(
    f'<li><p>{esc(t)}</p><p class="u">{esc(u)}</p></li>' for t, u in refs) +
    '<li class="todo"><p>تصريحات نحّالين كويتيين عن نسبة الفقد (حتى 90%): <span class="fill long"></span></p></li></ul>')

# ------------------------------------------------------------------ 14 try it (QR)
sheet(14, 'جرّب التطبيق الآن', '📲', f'''
<div class="qrwrap"><div class="qr">{qr_svg(TRIAL)}</div>
<p class="scan">امسح الرمز بكاميرا الجوال</p><p class="url">{esc(TRIAL)}</p></div>
<table class="acc"><tr><th>الحساب</th><th>رقم الهاتف</th><th>كلمة المرور</th></tr>
<tr><td>مواطن (فرد من المجتمع)</td><td class="m">50000007</td><td class="m">nahhal-demo</td></tr>
<tr><td>نحّال معتمد</td><td class="m">50000003</td><td class="m">nahhal-demo</td></tr></table>
<p class="note">حسابات التجربة وما فيها من أسماء وطلبات بيانات عرض افتراضية لتوضيح عمل التطبيق.</p>''', cls='tryit')

# ------------------------------------------------------------------ layout guide
guide = '''<section class="sheet land guide">
  <h2>دليل ترتيب اللوحة</h2><p class="g-sub">اطبع الأوراق على A4: أوراق الجناحين عرضية لتُلصق فوق القديمة، وأوراق الوسط طولية</p>
  <div class="board">
    <div class="wing"><h3>الجناح الأيمن</h3><small>أوراق عرضية</small><span>6 · أدوات المشروع</span><span>7 · الإجراء</span><span>5 · متغيرات الدراسة</span></div>
    <div class="center"><h3>الوسط</h3><small>أوراق طولية</small><span class="t">العنوان (الورقة العريضة)</span><span>1 · ملخص المشروع</span><span>2 · المقدمة والمشكلة</span><span>8 · واجهات التطبيق</span><span>9 · تطبيق النحّال واللوحة</span><span>10 · النتائج والاستنتاج</span><span>11 · الملاحظات</span><span>12 · التوصيات</span><span>14 · جرّب التطبيق (QR)</span></div>
    <div class="wing"><h3>الجناح الأيسر</h3><small>أوراق عرضية</small><span>3 · أهداف المشروع</span><span>4 · فرضيات المشروع</span><span>13 · المصادر والمراجع</span></div>
  </div>
  <p class="g-tip">💡 اقتراح: ضع جوالاً أو جهازاً لوحياً أمام اللوحة يعرض التطبيق، ليجرّبه أعضاء اللجنة مباشرة.</p>
</section>'''

doc = f'''<!doctype html><html lang="ar" dir="rtl"><head><meta charset="utf-8"><title>لوحة مشروع نحّال الكويت</title>
<link href="https://fonts.googleapis.com/css2?family=Cairo:wght@400;600;700;800;900&display=swap" rel="stylesheet">
<link rel="stylesheet" href="board.css"></head><body>{title_sheet}{''.join(sheets)}{guide}</body></html>'''
open('board.html', 'w').write(doc)
print('sheets:', len(sheets) + 2)
