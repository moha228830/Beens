# Builds booklet.html (A4 landscape, Arabic / English / French) from the screenshots in shots/.
# Render it to PDF with:  node render.js
import html

TRIAL = 'https://app.tapnova.dev/p/YOPCA1gDa7KQYUFuPreajz2V1xOHCXVx'
REPO = 'https://github.com/moha228830/Beens'

def esc(s):
    return html.escape(s, quote=False)

def tri(ar, en, fr, cls=''):
    """Three language blocks, Arabic first."""
    return f'''<div class="tri {cls}">
  <div class="lang ar" dir="rtl" lang="ar"><span class="tag">العربية</span>{ar}</div>
  <div class="lang en" lang="en"><span class="tag">English</span>{en}</div>
  <div class="lang fr" lang="fr"><span class="tag">Français</span>{fr}</div>
</div>'''

def phone(src, cap_ar, cap_en):
    return f'''<figure class="phone"><div class="bezel"><img src="shots/{src}" alt=""></div>
  <figcaption><span dir="rtl">{esc(cap_ar)}</span><span>{esc(cap_en)}</span></figcaption></figure>'''

def browser(src, cls=''):
    return f'''<figure class="browser {cls}"><div class="bar"><i></i><i></i><i></i></div><img src="shots/{src}" alt=""></figure>'''

def head(num, ar, en, fr, part):
    return f'''<header class="head">
  <div class="num">{num:02d}</div>
  <div class="titles"><h2 dir="rtl">{esc(ar)}</h2><p>{esc(en)} · {esc(fr)}</p></div>
  <div class="part">{esc(part)}</div>
</header>'''

pages = []
page_no = [1]

def page(body, cls=''):
    page_no[0] += 1
    pages.append(f'<section class="page {cls}">{body}<footer><span>نحّال الكويت · Nahhal Kuwait</span><span>{page_no[0]}</span></footer></section>')

def feature(ar_t, en_t, fr_t, part, shots, ar, en, fr):
    n = len(pages) + 1
    body = head(n, ar_t, en_t, fr_t, part)
    body += '<div class="feature"><div class="shots">' + ''.join(phone(*s) for s in shots) + '</div>' + tri(ar, en, fr) + '</div>'
    page(body)

def dash(ar_t, en_t, fr_t, imgs, ar, en, fr):
    n = len(pages) + 1
    body = head(n, ar_t, en_t, fr_t, 'لوحة المشرف · Dashboard · Tableau de bord')
    cls = 'two' if len(imgs) > 1 else ''
    body += f'<div class="dash {cls}"><div class="screens">' + ''.join(browser(i) for i in imgs) + '</div>' + tri(ar, en, fr, 'narrow') + '</div>'
    page(body)

# ---------------------------------------------------------------- cover
cover = f'''<section class="page cover">
  <div class="comb"></div>
  <div class="cover-in">
    <div class="logo">🐝</div>
    <h1 dir="rtl">نحّال الكويت</h1>
    <p class="slogan" dir="rtl">كل نحلة لها مكان</p>
    <p class="latin">Nahhal Kuwait — <i>Every bee has a place</i> · <i>Chaque abeille a sa place</i></p>
    <div class="cover-tri">
      <p dir="rtl">توظيف التكنولوجيا الحديثة في دعم استدامة تربية النحل بدولة الكويت</p>
      <p>Using modern technology to support sustainable beekeeping in the State of Kuwait</p>
      <p>Mettre la technologie moderne au service d’une apiculture durable au Koweït</p>
    </div>
    <div class="cover-kind">
      <span dir="rtl">دليل التطبيق ولوحة المشرف</span><span>App &amp; dashboard guide</span><span>Guide de l’application et du tableau de bord</span>
    </div>
  </div>
  <div class="cover-shots">
    <div class="bezel"><img src="shots/app-home.jpg" alt=""></div>
    <div class="bezel"><img src="shots/app-tracking.jpg" alt=""></div>
    <div class="bezel"><img src="shots/keeper-alerts.jpg" alt=""></div>
  </div>
</section>'''

# ---------------------------------------------------------------- about the project
goals_ar = ['إنقاذ النحل بدل قتله، بخدمة تنقل الطلب إلى أقرب نحّال.', 'حماية المناحل من المبيدات بتنبيه النحّالين قبل موعد الرش.',
            'زيادة عدد المناحل في البيوت والمزارع والمدارس.', 'نشر المعرفة الصحيحة عن النحل في بيئة الكويت.',
            'جمع رواد النحل في الكويت في مجتمع واحد.', 'تشجيع البحث العلمي المجتمعي وتجربة حلول الاستدامة.']
goals_en = ['Save bees instead of killing them, by sending each case to the nearest beekeeper.', 'Protect apiaries from pesticides by warning beekeepers before spraying.',
            'Increase the number of apiaries in homes, farms and schools.', 'Spread accurate knowledge about bees in Kuwait’s environment.',
            'Bring Kuwait’s bee pioneers together in one community.', 'Encourage community science and the testing of sustainability solutions.']
goals_fr = ['Sauver les abeilles au lieu de les tuer, en confiant chaque cas à l’apiculteur le plus proche.', 'Protéger les ruchers des pesticides en prévenant les apiculteurs avant l’épandage.',
            'Augmenter le nombre de ruchers dans les maisons, fermes et écoles.', 'Diffuser des connaissances fiables sur les abeilles dans l’environnement koweïtien.',
            'Réunir les pionniers de l’apiculture au Koweït dans une même communauté.', 'Encourager la science participative et l’essai de solutions durables.']
hyp_ar = ['خدمة النقل تغيّر سلوك الناس: سيطلبون نحّالاً بدل قتل النحل.', 'تنبيه المبيدات المبكر يقلل خسائر النحّالين.',
          'تسهيل إنشاء المناحل يزيد عددها وعدد الخلايا في الكويت.', 'تبادل التجارب في مجتمع واحد ينشر حلول الاستدامة أسرع.']
hyp_en = ['A rescue service changes behaviour: people call a beekeeper instead of killing bees.', 'Early pesticide alerts reduce beekeepers’ losses.',
          'Making apiaries easy to request increases apiaries and hives in Kuwait.', 'Sharing experience in one community spreads sustainable solutions faster.']
hyp_fr = ['Un service de sauvetage change les comportements : on appelle un apiculteur au lieu de tuer les abeilles.', 'Des alertes précoces aux pesticides réduisent les pertes des apiculteurs.',
          'Faciliter la demande de ruchers augmente le nombre de ruchers et de ruches au Koweït.', 'Partager les expériences dans une communauté diffuse plus vite les solutions durables.']

def ol(items):
    return '<ol>' + ''.join(f'<li>{esc(i)}</li>' for i in items) + '</ol>'

def hl(items):
    return '<ul class="hyp">' + ''.join(f'<li><b>F{k + 1}</b> {esc(i)}</li>' for k, i in enumerate(items)) + '</ul>'

about = head(1, 'عن المشروع', 'About the project', 'Le projet', 'المشروع · Project · Projet') + '<div class="cols3">' + \
    f'''<div class="col" dir="rtl" lang="ar"><span class="tag">العربية</span>
<h3>المشكلة</h3><p>تفقد الكويت أعداداً كبيرة من النحل بسبب حرارة الصيف التي تتجاوز 45 درجة مئوية، ورش المبيدات، وقلة الوعي؛ فكثيرون يقتلون طرود النحل بدل نقلها. ويذكر نحّالون كويتيون أنهم قد يفقدون حتى 90% من نحلهم في الموسم الواحد، ولا توجد وسيلة تجمع المجتمع والنحّالين لحمايته.</p>
<h3>سؤال البحث</h3><p>هل يمكن لتطبيق ذكي يجمع المجتمع أن يقلل فقدان النحل ويدعم استدامة تربيته في الكويت؟</p>
<h3>الأهداف</h3>{ol(goals_ar)}</div>''' + \
    f'''<div class="col" lang="en"><span class="tag">English</span>
<h3>The problem</h3><p>Kuwait loses many bees to summer heat above 45 °C, pesticide spraying and low awareness: swarms are often killed rather than relocated. Kuwaiti beekeepers report losing up to 90% of their bees in a single season, and nothing brings residents and beekeepers together to protect them.</p>
<h3>Research question</h3><p>Can a smart app that connects the community reduce bee losses and support sustainable beekeeping in Kuwait?</p>
<h3>Goals</h3>{ol(goals_en)}</div>''' + \
    f'''<div class="col" lang="fr"><span class="tag">Français</span>
<h3>Le problème</h3><p>Le Koweït perd de nombreuses abeilles à cause de la chaleur estivale (plus de 45 °C), des épandages de pesticides et d’un manque de sensibilisation : les essaims sont souvent tués au lieu d’être déplacés. Des apiculteurs koweïtiens disent perdre jusqu’à 90 % de leurs abeilles en une saison, et rien ne relie habitants et apiculteurs pour les protéger.</p>
<h3>Question de recherche</h3><p>Une application intelligente qui relie la communauté peut-elle réduire les pertes d’abeilles et soutenir une apiculture durable au Koweït ?</p>
<h3>Objectifs</h3>{ol(goals_fr)}</div>''' + '</div>'
page(about)

measure_ar = ['استبيان قبل الاستخدام وبعده: «لو وجدت نحلاً في بيتك ماذا تفعل؟»، مع عدد طلبات الإنقاذ والمكتمل منها.',
              'عدد تنبيهات الرش وبلاغات المجتمع، وعدد الخلايا المؤمّنة، ونسبة التنبيهات التي استجاب لها نحّال.',
              'طلبات المناحل في كل أسبوع من الأسابيع الأربعة الأخيرة، والخلايا المطلوبة، ونسبة من يقبلون منحلاً في بيوتهم.',
              'عدد مشاركات المجتمع حسب نوعها، وعدد مرات تجربة الحلول المنشورة.']
measure_en = ['Before/after survey (“If you found bees at home, what would you do?”) plus rescue requests and completed rescues.',
              'Spray alerts and community reports, hives secured, and the share of alerts a beekeeper responded to.',
              'Apiary requests in each of the last four weeks, hives requested, and willingness to host an apiary.',
              'Community posts by type and the number of times published solutions were tried.']
measure_fr = ['Questionnaire avant/après (« Si vous trouviez des abeilles chez vous ? ») et demandes de sauvetage abouties.',
              'Alertes et signalements, ruches protégées, et part des alertes ayant reçu une réponse d’un apiculteur.',
              'Demandes de rucher sur les quatre dernières semaines, ruches demandées et volonté d’accueillir un rucher.',
              'Publications par type et nombre d’essais des solutions publiées.']
cards = ''
for k in range(4):
    cards += f'''<div class="hcard"><div class="hbadge">F{k + 1}</div><div class="hbody">
<p class="h-ar" dir="rtl">{esc(hyp_ar[k])}</p><p class="h-en">{esc(hyp_en[k])}</p><p class="h-fr">{esc(hyp_fr[k])}</p>
<div class="hm"><p dir="rtl"><b>القياس:</b> {esc(measure_ar[k])}</p><p><b>Measured by:</b> {esc(measure_en[k])}</p><p><b>Mesure :</b> {esc(measure_fr[k])}</p></div>
</div></div>'''
page(head(len(pages) + 1, 'فرضيات البحث وطريقة قياسها', 'Hypotheses and how they are measured', 'Hypothèses et leur mesure', 'المشروع · Project · Projet') + f'<div class="hgrid">{cards}</div>')

# ---------------------------------------------------------------- how it works (diagram)
how = head(2, 'كيف يعمل النظام', 'How the system works', 'Fonctionnement du système', 'المشروع · Project · Projet') + '''
<div class="flow">
  <div class="node citizen"><b dir="rtl">المواطن</b><span>Resident · Habitant</span><small dir="rtl">يطلب إنقاذاً أو منحلاً، ويبلّغ عن الرش</small></div>
  <div class="arrow">⇄</div>
  <div class="node core"><b dir="rtl">التطبيق + الخادم</b><span>App + server · Application + serveur</span><small dir="rtl">يوجّه كل طلب إلى أقرب نحّال معتمد، وكل تنبيه إلى النحّالين داخل نطاق الرش</small></div>
  <div class="arrow">⇄</div>
  <div class="node keeper"><b dir="rtl">النحّال المعتمد</b><span>Approved beekeeper · Apiculteur agréé</span><small dir="rtl">يقبل الطلبات، ينقل النحل، يؤمّن خلاياه</small></div>
</div>
<div class="flow-under"><div class="node admin"><b dir="rtl">المشرف — لوحة الويب</b><span>Supervisor — web dashboard · Superviseur — tableau de bord web</span><small dir="rtl">يعتمد النحّالين، يتابع الطلبات والتنبيهات، ويقيس الفرضيات الأربع من البيانات الحقيقية</small></div></div>
''' + tri(
    '<p>يتكون النظام من ثلاثة أجزاء مترابطة: <b>تطبيق جوال</b> للمواطنين والنحّالين، و<b>خادم</b> وقاعدة بيانات تحفظ كل شيء وتوجّه الطلبات حسب المسافة، و<b>لوحة مشرف</b> على الويب لفريق المشروع. كل رقم في نتائج البحث يُحسب تلقائياً من الاستخدام الفعلي.</p>',
    '<p>The system has three connected parts: a <b>mobile app</b> for residents and beekeepers, a <b>server</b> and database that store everything and route requests by distance, and a <b>web dashboard</b> for the project team. Every figure in the research results is computed automatically from real use.</p>',
    '<p>Le système comporte trois parties reliées : une <b>application mobile</b> pour les habitants et les apiculteurs, un <b>serveur</b> avec base de données qui enregistre tout et oriente les demandes selon la distance, et un <b>tableau de bord web</b> pour l’équipe. Chaque chiffre des résultats de recherche est calculé automatiquement à partir de l’usage réel.</p>',
    'wide')
page(how)

APP = 'التطبيق · App · Application'
KEEP = 'النحّال · Beekeeper · Apiculteur'

feature('التسجيل والشاشة الرئيسية', 'Sign-in and home', 'Connexion et accueil', APP,
        [('app-login.jpg', 'تسجيل الدخول', 'Sign in'), ('app-home.jpg', 'الشاشة الرئيسية', 'Home')],
        '<p>يسجّل المستخدم برقم هاتفه الكويتي وكلمة مرور، ويختار دوره: <b>فرد من المجتمع</b> أو <b>نحّال</b>. تعرض الشاشة الرئيسية زر «اطلب إنقاذ الآن»، وأقرب تنبيه رش مبيدات، وخدمات التطبيق الأربع، وأرقاماً حقيقية عن أثر المشروع.</p>',
        '<p>Users sign up with their Kuwaiti mobile number and a password, and choose a role: <b>community member</b> or <b>beekeeper</b>. The home screen shows a one-tap “Request a rescue” button, the next pesticide-spray alert, the four services and live figures on the project’s impact.</p>',
        '<p>L’utilisateur s’inscrit avec son numéro de mobile koweïtien et un mot de passe, puis choisit son rôle : <b>membre de la communauté</b> ou <b>apiculteur</b>. L’accueil affiche le bouton « Demander un sauvetage », la prochaine alerte d’épandage, les quatre services et des chiffres réels sur l’impact du projet.</p>')

feature('إنقاذ النحل وتتبّع الطلب', 'Bee rescue and tracking', 'Sauvetage et suivi', APP,
        [('app-rescue.jpg', 'طلب إنقاذ', 'Rescue request'), ('app-tracking.jpg', 'تتبّع الطلب', 'Tracking')],
        '<p>بدلاً من قتل النحل، يحدد المواطن مكانه وحجم التجمع ويضع موقعه على الخريطة، فيصل الطلب فوراً إلى أقرب النحّالين المعتمدين. ثم يتابع المراحل لحظة بلحظة: قبول الطلب، النحّال في الطريق، نقل النحل بأمان — مع اسم النحّال ورقم التواصل.</p>',
        '<p>Instead of killing the bees, the resident says where they are, how large the cluster is, and pins the spot on the map. The request reaches the nearest approved beekeepers at once. The resident then follows each step — accepted, beekeeper on the way, bees safely relocated — with the beekeeper’s name and number.</p>',
        '<p>Au lieu de tuer les abeilles, l’habitant indique où elles se trouvent, la taille de l’essaim, et place un repère sur la carte. La demande parvient aussitôt aux apiculteurs agréés les plus proches. Il suit ensuite chaque étape — acceptée, apiculteur en route, abeilles déplacées en sécurité — avec le nom et le numéro de l’apiculteur.</p>')

feature('طلباتي وطلب منحل', 'My requests and apiaries', 'Mes demandes et ruchers', APP,
        [('app-requests.jpg', 'طلباتي', 'My requests'), ('app-apiary.jpg', 'طلب منحل', 'Apiary request')],
        '<p>تجمع «طلباتي» الطلبات النشطة والسابقة مع حالتها. ومن «طلب منحل» يطلب البيت أو المزرعة أو المدرسة منحلاً صغيراً: المساحة، وعدد الخلايا، ومواصفات الموقع كالظل والماء والبعد عن الرش، ثم يزوره نحّال معتمد للتقييم والتركيب.</p>',
        '<p>“My requests” lists active and past requests with their status. With “Request an apiary”, a home, farm or school asks for a small apiary — space, number of hives and site conditions (shade, water, distance from spraying) — and an approved beekeeper visits to assess and install it.</p>',
        '<p>« Mes demandes » regroupe les demandes en cours et passées avec leur statut. Avec « Demander un rucher », un foyer, une ferme ou une école demande un petit rucher — surface, nombre de ruches, conditions du site (ombre, eau, éloignement des épandages) — puis un apiculteur agréé vient évaluer et installer.</p>')

feature('تنبيهات رش المبيدات', 'Pesticide-spray alerts', 'Alertes d’épandage', APP,
        [('app-alerts.jpg', 'خريطة التنبيهات', 'Alert map'), ('app-report.jpg', 'الإبلاغ عن رش', 'Report a spray')],
        '<p>يستطيع المزارع أو البلدية أو أي مواطن الإبلاغ عن رش قادم: المكان على الخريطة، والموعد، ونوع المبيد، ونطاق الرش. تُحسب درجة الخطورة تلقائياً، ويصل التنبيه إلى النحّالين القريبين ليغلقوا خلاياهم أو ينقلوها قبل الموعد، مع عدّاد تنازلي.</p>',
        '<p>A farmer, the municipality or any resident can report an upcoming spray: place on the map, date and time, pesticide type and radius. The risk level is set automatically and the alert reaches nearby beekeepers so they can close or move their hives in time, with a countdown.</p>',
        '<p>Un agriculteur, la municipalité ou tout habitant peut signaler un épandage à venir : lieu sur la carte, date et heure, type de pesticide et rayon. Le niveau de risque est calculé automatiquement et l’alerte parvient aux apiculteurs voisins, qui ferment ou déplacent leurs ruches à temps, avec un compte à rebours.</p>')

feature('مجتمع رواد النحل', 'The pioneers’ community', 'La communauté des pionniers', APP,
        [('app-community.jpg', 'المجتمع', 'Community'), ('app-post.jpg', 'مشاركة', 'A post')],
        '<p>ينشر النحّالون والمهتمون حلول الاستدامة والتجارب والأبحاث والأسئلة. يمكن أن تحمل المشاركة قياساً «قبل وبعد» — مثل حرارة الخلية من 42° إلى 35° — ويستطيع الآخرون الإعجاب والتعليق والضغط على «جرّبتها»، فتنتشر الحلول الناجحة.</p>',
        '<p>Beekeepers and enthusiasts share sustainability solutions, experiences, research and questions. A post can carry a before/after measurement — such as hive temperature falling from 42° to 35° — and others can like, comment and tap “I tried it”, so working solutions spread.</p>',
        '<p>Apiculteurs et passionnés partagent solutions durables, expériences, recherches et questions. Une publication peut inclure une mesure avant/après — par exemple une ruche passée de 42° à 35° — et chacun peut aimer, commenter et indiquer « Je l’ai essayé », pour diffuser les solutions qui marchent.</p>')

feature('المعرفة وحسابي', 'Knowledge and account', 'Savoirs et compte', APP,
        [('app-knowledge.jpg', 'مكتبة المعرفة', 'Knowledge library'), ('app-profile.jpg', 'حسابي', 'My account')],
        '<p>مقالات قصيرة ومبسطة: أهمية النحل، والنحل في صيف الكويت، وماذا تفعل إذا وجدت نحلاً، وخطر المبيدات، ونباتات تفيد النحل، وإنشاء المناحل. ومن «حسابي» يصل المستخدم إلى نتائج البحث والاستبيان والإشعارات وبياناته، ويمكنه حذف حسابه وكل بياناته في أي وقت.</p>',
        '<p>Short, simple articles: why bees matter, bees in Kuwait’s summer, what to do if you find bees, pesticide risks, bee-friendly plants and starting an apiary. “My account” leads to the research results, the survey, notifications and personal details — and the user can delete the account and all its data at any time.</p>',
        '<p>Des articles courts et simples : l’importance des abeilles, les abeilles dans l’été koweïtien, que faire si l’on en trouve, les risques des pesticides, les plantes mellifères, créer un rucher. « Mon compte » mène aux résultats de recherche, au questionnaire, aux notifications et aux informations personnelles — et le compte peut être supprimé avec toutes ses données à tout moment.</p>')

feature('البحث العلمي داخل التطبيق', 'Research inside the app', 'La recherche dans l’application', APP,
        [('app-research.jpg', 'نتائج البحث', 'Research results'), ('app-home-2.jpg', 'أثرنا معاً', 'Our impact')],
        '<p>يقيس التطبيق فرضيات المشروع من بياناته الفعلية: استبيان قصير قبل الاستخدام وبعده، وعدد طلبات الإنقاذ والمناحل، والتنبيهات والخلايا المؤمّنة، والحلول المجرّبة. تُعرض النتائج للمشاركين أنفسهم ليروا أثرهم. <em>الأرقام في هذه الصور من بيانات العرض التجريبية.</em></p>',
        '<p>The app measures the project’s hypotheses from its own data: a short survey before and after use, rescue and apiary requests, alerts and protected hives, and solutions tried. Results are shown to the participants so they see their impact. <em>Figures in these screenshots come from demonstration data.</em></p>',
        '<p>L’application mesure les hypothèses du projet à partir de ses propres données : un court questionnaire avant et après usage, les demandes de sauvetage et de rucher, les alertes et ruches protégées, les solutions essayées. Les résultats sont montrés aux participants. <em>Les chiffres de ces captures proviennent de données de démonstration.</em></p>')

feature('النحّال: الطلبات الواردة ومهامي', 'Beekeeper: incoming requests and tasks', 'Apiculteur : demandes et tâches', KEEP,
        [('keeper-incoming.jpg', 'الطلبات الواردة', 'Incoming'), ('keeper-tasks.jpg', 'مهامي', 'My tasks')],
        '<p>يسجّل النحّال ثم يعتمده المشرف. بعدها تصله الطلبات القريبة مرتبة بالمسافة مع شارة «عاجل»، فيقبلها أو يؤجلها. لا يرى رقم صاحب الطلب إلا بعد القبول حفاظاً على الخصوصية. وفي «مهامي» يحدّث حالة كل طلب حتى اكتماله، ويستطيع إيقاف استقبال الطلبات عند انشغاله.</p>',
        '<p>A beekeeper registers and is approved by the supervisor. Nearby requests then arrive sorted by distance, with an “urgent” badge, to accept or skip. The requester’s number is only shown after accepting, to protect privacy. Under “My tasks” each request is updated until done, and new requests can be paused when busy.</p>',
        '<p>L’apiculteur s’inscrit puis est validé par le superviseur. Les demandes proches arrivent ensuite, triées par distance, avec un badge « urgent », à accepter ou passer. Le numéro du demandeur n’apparaît qu’après acceptation, pour la vie privée. Dans « Mes tâches », chaque demande est mise à jour jusqu’au bout ; la réception peut être suspendue.</p>')

feature('النحّال: حماية الخلايا من الرش', 'Beekeeper: protecting hives', 'Apiculteur : protéger les ruches', KEEP,
        [('keeper-home.jpg', 'رئيسية النحّال', 'Beekeeper home'), ('keeper-alerts.jpg', 'أمّنت خلاياي', 'Hives secured')],
        '<p>تبرز رئيسية النحّال الطلبات المنتظرة وتنبيه الرش الأقرب. وعند كل تنبيه يضغط «أمّنت خلاياي» بعد إغلاقها أو نقلها، فيُحسب ذلك في قياس الفرضية الثانية، ويرى الجميع عدد النحّالين الذين أمّنوا خلاياهم.</p>',
        '<p>The beekeeper’s home highlights waiting requests and the nearest spray alert. For each alert, they tap “I secured my hives” once the hives are closed or moved; this counts towards the second hypothesis, and everyone sees how many beekeepers protected their hives.</p>',
        '<p>L’accueil de l’apiculteur met en avant les demandes en attente et l’alerte la plus proche. Pour chaque alerte, il appuie sur « J’ai protégé mes ruches » après les avoir fermées ou déplacées ; cela compte pour la deuxième hypothèse, et chacun voit combien d’apiculteurs ont protégé leurs ruches.</p>')

dash('لوحة المشرف: نتائج البحث', 'Dashboard: research results', 'Tableau de bord : résultats', ['dash-overview.png'],
     '<p>لوحة المشرف موقع ويب لفريق المشروع، يُفتح من أي متصفح بحساب مشرف محمي بكلمة مرور. يعرض تبويب «نتائج البحث» عدد المشاركين ونتائج الفرضيتين F1 وF2 محسوبة مباشرة من بيانات التطبيق، دون أي إدخال يدوي.</p>',
     '<p>The dashboard is a website for the project team, opened in any browser with a password-protected supervisor account. “Research results” shows the participants and hypotheses F1 and F2, computed straight from the app’s data with no manual entry.</p>',
     '<p>Le tableau de bord est un site web pour l’équipe, accessible dans tout navigateur avec un compte superviseur protégé. « Résultats de recherche » présente les participants et les hypothèses F1 et F2, calculées directement à partir des données, sans saisie manuelle.</p>')

dash('لوحة المشرف: الفرضيتان F3 وF4', 'Dashboard: hypotheses F3 and F4', 'Tableau de bord : hypothèses F3 et F4', ['dash-overview-2.png'],
     '<p>F3: طلبات المناحل في كل أسبوع من الأسابيع الأربعة الأخيرة، والخلايا المطلوبة، ونسبة من يقبلون منحلاً في بيوتهم. F4: المشاركات حسب نوعها وعدد مرات تجربة الحلول. ومن هنا أيضاً تُضاف بيانات العرض التجريبية أو تُحذف دون المساس بالبيانات الحقيقية.</p>',
     '<p>F3: apiary requests in each of the last four weeks, hives requested, and the share of people willing to host an apiary. F4: posts by type and how often solutions were tried. Demonstration data can also be added or removed here without touching real data.</p>',
     '<p>F3 : demandes de rucher sur chacune des quatre dernières semaines, ruches demandées et part des personnes prêtes à accueillir un rucher. F4 : publications par type et nombre d’essais des solutions. Les données de démonstration s’ajoutent ou se retirent ici sans toucher aux données réelles.</p>')

dash('لوحة المشرف: اعتماد النحّالين', 'Dashboard: approving beekeepers', 'Tableau de bord : validation des apiculteurs', ['dash-keepers.png'],
     '<p>لا يستقبل أي نحّال طلبات قبل أن يراجعه المشرف. يعرض تبويب «النحّالون» طلبات الانضمام مع المنطقة وسنوات الخبرة، فيعتمدها المشرف أو يرفضها، ويصل للنحّال إشعار بالنتيجة. هكذا يكون من ينقل النحل شخصاً موثوقاً.</p>',
     '<p>No beekeeper receives requests before the supervisor reviews them. The “Beekeepers” tab lists applications with area and years of experience; the supervisor approves or rejects each one and the beekeeper is notified. Only trusted people relocate bees.</p>',
     '<p>Aucun apiculteur ne reçoit de demandes avant l’examen du superviseur. L’onglet « Apiculteurs » liste les candidatures avec la zone et l’expérience ; le superviseur valide ou refuse, et l’apiculteur est notifié. Seules des personnes de confiance déplacent les abeilles.</p>')

dash('لوحة المشرف: الطلبات', 'Dashboard: requests', 'Tableau de bord : demandes', ['dash-requests.png'],
     '<p>يتابع المشرف كل الطلبات: النوع، والحالة، والمكان، والمنطقة، وصاحب الطلب، والنحّال المسؤول، والتاريخ. ويمكنه تصديرها بملف CSV لتحليلها في Excel ضمن البحث العلمي.</p>',
     '<p>The supervisor follows every request: type, status, place, area, requester, assigned beekeeper and date. The list can be exported as a CSV file for analysis in Excel as part of the research.</p>',
     '<p>Le superviseur suit chaque demande : type, statut, lieu, zone, demandeur, apiculteur responsable et date. La liste s’exporte en fichier CSV pour être analysée dans Excel dans le cadre de la recherche.</p>')

dash('لوحة المشرف: تنبيهات الرش', 'Dashboard: spray alerts', 'Tableau de bord : alertes d’épandage', ['dash-alerts.png'],
     '<p>يعرض تبويب «تنبيهات الرش» كل البلاغات مع درجة الخطورة والموعد والمصدر والنطاق وعدد النحّالين الذين أمّنوا خلاياهم. ويستطيع المشرف حذف البلاغ الخاطئ أو المكرر.</p>',
     '<p>The “Spray alerts” tab lists every report with its risk level, date, source, radius and how many beekeepers secured their hives. The supervisor can remove a wrong or duplicate report.</p>',
     '<p>L’onglet « Alertes d’épandage » liste chaque signalement avec son niveau de risque, sa date, sa source, son rayon et le nombre d’apiculteurs ayant protégé leurs ruches. Le superviseur peut supprimer un signalement erroné ou en double.</p>')

dash('لوحة المشرف: المستخدمون', 'Dashboard: users', 'Tableau de bord : utilisateurs', ['dash-users.png'],
     '<p>يعرض تبويب «المستخدمون» آخر المسجلين في التطبيق مع الاسم والهاتف والدور (فرد من المجتمع أو نحّال) والمنطقة وتاريخ التسجيل، لمتابعة نمو المشاركين في البحث.</p>',
     '<p>The “Users” tab shows the latest sign-ups with name, phone, role (community member or beekeeper), area and date, to follow how participation in the study grows.</p>',
     '<p>L’onglet « Utilisateurs » présente les dernières inscriptions avec nom, téléphone, rôle (membre ou apiculteur), zone et date, pour suivre la croissance des participants à l’étude.</p>')

# ---------------------------------------------------------------- technology, privacy
tech_ar = ['تطبيق Flutter واحد يعمل على أندرويد و iOS، بالعربية ومن اليمين لليسار.', 'خادم Node.js مع قاعدة بيانات PostgreSQL، ولوحة مشرف على الويب.',
           'خرائط OpenStreetMap المجانية، دون الحاجة إلى مفتاح مدفوع.', 'كلمات المرور مشفّرة بخوارزمية scrypt، والجلسات قصيرة العمر، ودخول المشرف منفصل.',
           'رقم صاحب الطلب لا يظهر للنحّال إلا بعد قبول الطلب.', 'حذف الحساب يحذف كل بيانات المستخدم.',
           'الكود كاملاً على GitHub، ويعمل بأمر واحد عبر Docker، مع اختبارات آلية.', 'بُني التطبيق بمساعدة الذكاء الاصطناعي Claude (من Anthropic) وأداة Tapnova للبناء والتجربة (app.tapnova.dev).']
tech_en = ['One Flutter app for Android and iOS, in Arabic, right-to-left.', 'Node.js server with a PostgreSQL database, plus a web dashboard.',
           'Free OpenStreetMap maps — no paid key needed.', 'Passwords hashed with scrypt, short-lived sessions, a separate supervisor sign-in.',
           'A requester’s number is only shown to a beekeeper after accepting.', 'Deleting an account deletes all of the user’s data.',
           'Full source code on GitHub; runs with one Docker command, with automated tests.', 'Built with the help of the AI assistant Claude (by Anthropic) and the Tapnova build-and-test tool (app.tapnova.dev).']
tech_fr = ['Une seule application Flutter pour Android et iOS, en arabe, de droite à gauche.', 'Serveur Node.js avec base PostgreSQL, et tableau de bord web.',
           'Cartes OpenStreetMap gratuites — aucune clé payante.', 'Mots de passe chiffrés (scrypt), sessions courtes, connexion superviseur séparée.',
           'Le numéro du demandeur n’apparaît à l’apiculteur qu’après acceptation.', 'Supprimer un compte supprime toutes les données de l’utilisateur.',
           'Code source complet sur GitHub ; lancement en une commande Docker, avec tests automatisés.', 'Réalisée avec l’aide de l’assistant d’IA Claude (Anthropic) et de l’outil Tapnova de création et de test (app.tapnova.dev).']
def ul(items):
    return '<ul class="ticks">' + ''.join(f'<li>{esc(i)}</li>' for i in items) + '</ul>'
tech = head(len(pages) + 1, 'التقنية والخصوصية', 'Technology and privacy', 'Technologie et vie privée', 'المشروع · Project · Projet') + '<div class="cols3">' + \
    f'<div class="col" dir="rtl" lang="ar"><span class="tag">العربية</span>{ul(tech_ar)}</div>' + \
    f'<div class="col" lang="en"><span class="tag">English</span>{ul(tech_en)}</div>' + \
    f'<div class="col" lang="fr"><span class="tag">Français</span>{ul(tech_fr)}</div></div>'
page(tech)

# ---------------------------------------------------------------- try it
accounts = [('50000007', 'أحمد العجمي — فرد من المجتمع', 'Community member · Membre'), ('50000003', 'خالد المطيري — نحّال معتمد', 'Approved beekeeper · Apiculteur agréé')]
rows = ''.join(f'<tr><td class="mono">{p}</td><td class="mono">nahhal-demo</td><td dir="rtl">{esc(a)}</td><td>{esc(b)}</td></tr>' for p, a, b in accounts)
tryit = head(len(pages) + 1, 'جرّب التطبيق', 'Try the app', 'Essayer l’application', 'المشروع · Project · Projet') + f'''
<div class="try">
  <div class="link-card">
    <p dir="rtl"><b>رابط التجربة</b> — يفتح التطبيق في المتصفح على جوال افتراضي خاص بكل زائر (صالح حتى 28 ديسمبر 2026):</p>
    <p><b>Trial link</b> — opens the app in the browser on a private virtual phone (valid until 28 December 2026) · <b>Lien d’essai</b> — ouvre l’application sur un téléphone virtuel privé (valable jusqu’au 28 décembre 2026)</p>
    <p class="url">{TRIAL}</p>
  </div>
  <table class="acc"><thead><tr><th>Phone · الهاتف</th><th>Password · كلمة المرور</th><th dir="rtl">الحساب</th><th>Account · Compte</th></tr></thead><tbody>{rows}</tbody></table>
  <div class="link-card small"><p><b>Source code · الكود المصدري · Code source:</b> <span class="url">{REPO}</span></p></div>
</div>''' + tri(
    '<p>حسابات التجربة وكل ما فيها من أسماء وطلبات وأرقام <b>بيانات عرض افتراضية</b> أُضيفت لتوضيح عمل التطبيق، وتُحذف بزر واحد من لوحة المشرف دون المساس بالبيانات الحقيقية. لوحة المشرف تُعرض عند الطلب لأنها محمية بكلمة مرور.</p>',
    '<p>The trial accounts and all their names, requests and figures are <b>fictitious demonstration data</b> added to show how the app works; they are removed with one button in the dashboard without touching real data. The dashboard is password-protected and can be demonstrated on request.</p>',
    '<p>Les comptes d’essai et leurs noms, demandes et chiffres sont des <b>données de démonstration fictives</b> ajoutées pour illustrer l’application ; un seul bouton du tableau de bord les retire sans toucher aux données réelles. Le tableau de bord est protégé par mot de passe et peut être présenté sur demande.</p>',
    'wide')
page(tryit)

doc = f'''<!doctype html>
<html lang="ar"><head><meta charset="utf-8"><title>نحّال الكويت — دليل التطبيق</title>
<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Cairo:wght@400;600;700;800;900&family=Inter:ital,wght@0,400;0,600;0,700;0,800;1,400&display=swap" rel="stylesheet">
<link rel="stylesheet" href="booklet.css"></head>
<body>{cover}{''.join(pages)}</body></html>'''
open('booklet.html', 'w').write(doc)
print('pages:', len(pages) + 1)
