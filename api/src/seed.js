'use strict';
// Demo data: the same people, posts, alerts and requests the app showed before it had an API, written into the real
// database. It only ADDS rows: nothing that exists is changed or removed. It runs once (the first demo account is the
// marker), and every demo account has a phone from 50000001 to 50000099, so removeDemo() takes all of it away again.
// Demo accounts sign in with their phone and the password in the DEMO_PASSWORD secret (never written in the code).
const { hashPassword } = require('./auth');

const DEMO_FROM = '50000001';
const DEMO_TO = '50000099';

const AREAS = {
  'الجهراء': [29.3375, 47.6581], 'القصر': [29.352, 47.7], 'تيماء': [29.323, 47.675], 'العبدلي': [29.98, 47.77],
  'الوفرة': [28.64, 47.93], 'كبد': [29.2, 47.78], 'صباح السالم': [29.257, 48.057], 'حولي': [29.339, 48.029],
  'السالمية': [29.334, 48.076], 'الفروانية': [29.277, 47.958], 'الأحمدي': [29.077, 48.083], 'كيفان': [29.34, 47.96],
};

// key, phone, name, role, area, years of experience
const PEOPLE = [
  ['fahad', '50000001', 'أبو فهد العنزي', 'beekeeper', 'الوفرة', 12],
  ['sara', '50000002', 'م. سارة الرشيدي', 'beekeeper', 'صباح السالم', 6],
  ['khaled', '50000003', 'خالد المطيري', 'beekeeper', 'الجهراء', 9],
  ['abdullah', '50000004', 'عبدالله الكندري', 'beekeeper', 'العبدلي', 15],
  ['noura', '50000005', 'نورة الصباح', 'citizen', 'حولي', 0],
  ['yousef', '50000006', 'يوسف الشمري', 'citizen', 'الفروانية', 0],
  ['ahmad', '50000007', 'أحمد العجمي', 'citizen', 'الجهراء', 0],
  ['maryam', '50000008', 'مريم الهاجري', 'citizen', 'السالمية', 0],
  ['badr', '50000009', 'بدر الفضلي', 'citizen', 'تيماء', 0],
  ['dana', '50000010', 'دانة العتيبي', 'citizen', 'كيفان', 0],
  ['hamad', '50000011', 'حمد السبيعي', 'citizen', 'كبد', 0],
  ['haya', '50000012', 'هيا الدوسري', 'citizen', 'الأحمدي', 0],
  ['saud', '50000013', 'سعود البدر', 'citizen', 'القصر', 0],
  ['fatma', '50000014', 'فاطمة الخالدي', 'citizen', 'حولي', 0],
];

const HOUR = 3_600_000;
const DAY = 24 * HOUR;

// Every INSERT below ends with RETURNING id; this reads it.
async function insertId(db, sql, params) {
  const r = await db.query(sql, params);
  return Number(r.rows[0].id);
}

async function hasDemo(db) {
  const r = await db.query('SELECT id FROM users WHERE phone = $1', [DEMO_FROM]);
  return r.rows.length > 0;
}

async function seedDemo(db, password, now = Date.now()) {
  if (!password) throw new Error('set the DEMO_PASSWORD secret to add the demo accounts');
  if (await hasDemo(db)) return { created: false };
  const at = (ms) => new Date(now - ms).toISOString();
  // spray dates are days in Kuwait (UTC+3)
  const kwDay = (days) => new Date(now + 3 * HOUR + days * DAY).toISOString().slice(0, 10);
  const jitter = (area, d) => [AREAS[area][0] + d, AREAS[area][1] + d];

  const hash = await hashPassword(password);
  const u = {};
  for (const [key, phone, name, role, area, years] of PEOPLE) {
    const [lat, lng] = jitter(area, 0.004);
    u[key] = await insertId(db,
      `INSERT INTO users (phone, name, password_hash, role, keeper_status, area, lat, lng, years_experience, created_at)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10) RETURNING id`,
      [phone, name, hash, role, role === 'beekeeper' ? 'approved' : 'none', area, lat, lng, years, at(40 * DAY)]);
  }
  const phoneOf = Object.fromEntries(PEOPLE.map((p) => [p[0], p[1]]));

  // ---- requests
  const request = async (owner, r) => {
    const [lat, lng] = jitter(r.area, 0.006);
    return insertId(db,
      `INSERT INTO requests (user_id, type, status, keeper_id, place, size, area, address, lat, lng, phone, notes, urgent,
         hives, space_m2, shade, water, far_from_spray, purposes, created_at, updated_at)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17, $18, $19, $20, $21) RETURNING id`,
      [u[owner], r.type, r.status, r.keeper ? u[r.keeper] : null, r.place, r.size || null, r.area, r.address || '', lat, lng,
        phoneOf[owner], r.notes || '', Boolean(r.urgent), r.hives || null, r.space || null,
        r.type === 'apiary' ? Boolean(r.shade) : null, r.type === 'apiary' ? Boolean(r.water) : null,
        r.type === 'apiary' ? Boolean(r.far) : null, r.purposes || null, at(r.ago), at(r.updated ?? r.ago)]);
  };
  // inserted oldest first, so a newer request also has a higher id
  const reqSpecs = [
    ['r1', 'ahmad', { type: 'rescue', status: 'on_the_way', keeper: 'khaled', place: 'الحديقة', size: 'medium', area: 'الجهراء', address: 'قطعة 3، شارع 12', ago: 2 * HOUR, updated: 20 * 60_000 }],
    ['r2', 'ahmad', { type: 'apiary', status: 'accepted', keeper: 'abdullah', place: 'بيت', area: 'الجهراء', address: 'قطعة 3، شارع 12', hives: 2, space: 12, shade: true, water: true, far: true, purposes: 'pollination', ago: 4 * DAY, updated: 3 * DAY }],
    [null, 'ahmad', { type: 'rescue', status: 'done', keeper: 'khaled', place: 'مكيّف أو فتحة', size: 'small', area: 'الجهراء', ago: 13 * DAY, updated: 13 * DAY - 2 * HOUR }],
    [null, 'noura', { type: 'rescue', status: 'done', keeper: 'sara', place: 'مكيّف أو فتحة', size: 'medium', area: 'حولي', notes: 'النحل داخل وحدة المكيّف الخارجية', ago: 2 * DAY, updated: 2 * DAY - HOUR }],
    [null, 'badr', { type: 'rescue', status: 'on_the_way', keeper: 'fahad', place: 'السطح', size: 'large', area: 'تيماء', notes: 'نحل داخل خزان ماء على السطح', ago: 3 * HOUR, updated: HOUR }],
    [null, 'saud', { type: 'rescue', status: 'pending', place: 'شجرة', size: 'large', area: 'القصر', notes: 'طرد نحل على شجرة سدر', urgent: true, ago: 5 * 60_000 }],
    [null, 'badr', { type: 'rescue', status: 'pending', place: 'مكيّف أو فتحة', size: 'medium', area: 'تيماء', ago: 18 * 60_000 }],
    [null, 'hamad', { type: 'apiary', status: 'pending', place: 'مزرعة', area: 'كبد', hives: 4, space: 60, shade: true, water: true, far: false, purposes: 'honey,pollination', ago: HOUR }],
    [null, 'maryam', { type: 'apiary', status: 'done', keeper: 'sara', place: 'بيت', area: 'السالمية', hives: 1, space: 8, shade: true, water: true, far: true, purposes: 'education', ago: 24 * DAY, updated: 18 * DAY }],
    [null, 'dana', { type: 'apiary', status: 'accepted', keeper: 'fahad', place: 'مزرعة', area: 'كيفان', hives: 3, space: 30, shade: false, water: true, far: true, purposes: 'environment,pollination', ago: 10 * DAY, updated: 9 * DAY }],
  ];
  const req = {};
  for (const [key, owner, spec] of reqSpecs.sort((x, y) => y[2].ago - x[2].ago)) {
    const id = await request(owner, spec);
    if (key) req[key] = id;
  }

  // ---- spray alerts (upcoming)
  const alert = async (by, a) => {
    const [lat, lng] = jitter(a.area, 0.01);
    return insertId(db,
      `INSERT INTO alerts (user_id, area, location, lat, lng, spray_date, spray_time, pesticide, source, level, radius_km, created_at)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12) RETURNING id`,
      [by ? u[by] : null, a.area, a.location, lat, lng, kwDay(a.inDays), a.time, a.pesticide, a.source, a.level, a.radius, at(a.ago)]);
  };
  const a1 = await alert('hamad', { area: 'الوفرة', location: 'قسيمة 14 – مزرعة الخير', inDays: 1, time: '06:00', pesticide: 'insecticide', source: 'farm', level: 'high', radius: 3, ago: 3 * HOUR });
  const a2 = await alert('abdullah', { area: 'العبدلي', location: 'الطريق 80 والمزارع المجاورة', inDays: 2, time: '05:30', pesticide: 'mosquito_fog', source: 'municipality', level: 'medium', radius: 2, ago: 6 * HOUR });
  await alert('maryam', { area: 'صباح السالم', location: 'الحدائق العامة – قطعة 7', inDays: 3, time: '19:00', pesticide: 'herbicide', source: 'company', level: 'low', radius: 1, ago: 8 * HOUR });
  for (const [al, k] of [[a1, 'fahad'], [a1, 'khaled'], [a2, 'abdullah']]) {
    await db.query('INSERT INTO alert_protections (alert_id, user_id, created_at) VALUES ($1, $2, $3)', [al, u[k], at(HOUR)]);
  }

  // ---- community posts, with real likes, tries and comments from the demo people
  const everyone = PEOPLE.map((p) => p[0]);
  const post = async (by, p) => {
    const id = await insertId(db,
      `INSERT INTO posts (user_id, category, title, body, metric, before_value, after_value, created_at)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8) RETURNING id`,
      [u[by], p.category, p.title, p.body, p.metric || null, p.before || null, p.after || null, at(p.ago)]);
    for (const k of everyone.filter((k) => k !== by).slice(0, p.likes)) {
      await db.query('INSERT INTO post_likes (post_id, user_id) VALUES ($1, $2)', [id, u[k]]);
    }
    for (const k of p.tries ? everyone.filter((k) => k !== by).slice(-p.tries) : []) {
      await db.query('INSERT INTO post_tries (post_id, user_id, created_at) VALUES ($1, $2, $3)', [id, u[k], at(p.ago / 2)]);
    }
    for (const [k, text, ago] of p.comments || []) {
      await db.query('INSERT INTO comments (post_id, user_id, text, created_at) VALUES ($1, $2, $3, $4)', [id, u[k], text, at(ago)]);
    }
    return id;
  };
  // oldest first, so a newer post also has a higher id
  await post('khaled', {
    category: 'sustainability', ago: 2 * DAY, likes: 11, tries: 4,
    title: 'إغلاق مداخل الخلايا قبل الرش بليلة أنقذ منحلي',
    body: 'وصلني تنبيه من التطبيق عن رش مبيد قرب منحلي. أغلقت المداخل مساءً، ووضعت قماشاً مبللاً فوق الخلايا، وفتحتها بعد 24 ساعة. لم أخسر أي خلية هذه المرة، بعد أن خسرت 6 خلايا في الموسم الماضي.',
    metric: 'خلايا فُقدت بسبب الرش', before: '6', after: '0',
    comments: [['fahad', 'نفس طريقتي بالضبط، وأنصح أيضاً بنقل الخلايا إن أمكن.', 40 * HOUR]],
  });
  await post('yousef', {
    category: 'question', ago: DAY + 6 * HOUR, likes: 5,
    title: 'ما أفضل النباتات التي أزرعها في حديقتي لتغذية النحل؟',
    body: 'أريد أن أجعل حديقتي صديقة للنحل، لكن الحرارة عندنا شديدة. ما النباتات التي تتحمل صيف الكويت وتفيد النحل؟',
    comments: [
      ['abdullah', 'السدر والبرسيم وعبّاد الشمس من أفضل الخيارات، والسدر تحديداً يتحمل الحر ويعطي عسلاً ممتازاً.', DAY],
      ['fahad', 'أضيف لها الريحان والزعتر، ويحتاجان ماءً قليلاً.', 22 * HOUR],
    ],
  });
  await post('noura', {
    category: 'experience', ago: DAY + 2 * HOUR, likes: 13,
    title: 'وجدت طرد نحل في مكيّف البيت، وخلال ساعة نقله النحّال بأمان 💛',
    body: 'كنت سأتصل بشركة مكافحة حشرات، لكن ابنتي أخبرتني عن التطبيق. أرسلت الطلب، وخلال ساعة وصلت النحّالة ونقلت النحل بهدوء دون أن تُقتل نحلة واحدة. تجربة رائعة!',
    comments: [['sara', 'سعيدة أنني ساعدت، شكراً لثقتك 🐝', DAY], ['maryam', 'سأحمّل التطبيق لأهلي أيضاً', 20 * HOUR]],
  });
  await post('sara', {
    category: 'research', ago: 5 * HOUR, likes: 9, tries: 3,
    title: 'أثر توفير الماء البارد قرب المنحل على نشاط الشغالات',
    body: 'قارنت بين مجموعتين من الخلايا لمدة 3 أسابيع: الأولى بجانبها حوض ماء مظلل يتجدد يومياً، والثانية بدونه. لاحظت زيادة واضحة في نشاط الشغالات وانخفاضاً في هجر الخلايا في المجموعة الأولى.',
    metric: 'خلايا هجرها النحل', before: '4', after: '1',
    comments: [['abdullah', 'نتيجة مهمة. هل كانت درجة حرارة الماء مقاسة؟', 3 * HOUR]],
  });
  const p1 = await post('fahad', {
    category: 'sustainability', ago: 2 * HOUR, likes: 12, tries: 5,
    title: 'جرّبت الظلة الموجّهة مع مسار الشمس: انخفضت حرارة الخلية 7 درجات',
    body: 'ثبّتُّ ظلة مائلة باتجاه الجنوب الغربي بزاوية 30 درجة مع قماش عاكس، وقست حرارة داخل الخلايا لمدة أسبوعين في أغسطس. الخلايا تحت الظلة بقيت بين 34 و35 درجة، بينما وصلت الخلايا المكشوفة إلى 42 درجة. أشارككم التصميم والقياسات لمن يرغب بالتجربة.',
    metric: 'حرارة داخل الخلية', before: '42°', after: '35°',
    comments: [
      ['sara', 'فكرة رائعة! هل استخدمت قماشاً عاكساً أم شبكة تظليل عادية؟', HOUR],
      ['yousef', 'سأجربها في مزرعتنا في الوفرة الأسبوع القادم إن شاء الله، وسأشارككم النتيجة.', 90 * 60_000],
      ['khaled', 'جرّبت زاوية 25 درجة وكانت النتيجة قريبة. الأهم توجيهها نحو الجنوب الغربي وقت الظهيرة.', 40 * 60_000],
    ],
  });

  // ---- surveys before and after using the app (hypotheses F1 and F2): answers are option indexes of the 5 questions
  const surveys = [
    ['noura', [1, 1, 1, 1, 2], [2, 0, 0, 0, 1]], ['yousef', [0, 2, 1, 2, 2], [2, 1, 0, 1, 1]], ['ahmad', [0, 1, 1, 1, 2], [2, 0, 0, 0, 1]],
    ['maryam', [3, 1, 2, 1, 2], [2, 0, 0, 0, 0]], ['badr', [0, 2, 2, 2, 2], [2, 1, 0, 1, 1]], ['dana', [1, 0, 1, 0, 1], [2, 0, 0, 0, 0]],
    ['hamad', [0, 1, 0, 1, 1], [0, 0, 0, 1, 1]], ['haya', [2, 1, 1, 1, 2], [2, 0, 0, 0, 1]], ['saud', [0, 2, 2, 1, 2], [2, 1, 0, 0, 1]],
    ['fatma', [1, 1, 1, 2, 2]],
  ];
  for (const [k, before, after] of surveys) {
    for (const [phase, answers, ago] of [['before', before, 20 * DAY], ['after', after, 2 * DAY]]) {
      if (!answers) continue;
      await db.query('INSERT INTO surveys (user_id, phase, answers, q1, created_at) VALUES ($1, $2, $3, $4, $5)',
        [u[k], phase, JSON.stringify(answers), answers[0], at(ago)]);
    }
  }

  // ---- notifications, as the app showed them
  const note = (k, kind, title, body, ago, refId = null, read = false) => db.query(
    'INSERT INTO notifications (user_id, kind, title, body, ref_id, is_read, created_at) VALUES ($1, $2, $3, $4, $5, $6, $7)',
    [u[k], kind, title, body, refId, read, at(ago)]);
  await note('ahmad', 'status', 'خالد المطيري في الطريق إليك', 'النحّال في طريقه لنقل النحل من حديقتك، ويصل خلال 12 دقيقة تقريباً.', 20 * 60_000, req.r1);
  await note('ahmad', 'status', 'تم قبول طلب المنحل', 'عبدالله الكندري سيزور موقعك لتقييمه يوم الأحد.', 3 * DAY, req.r2, true);
  for (const k of ['fahad', 'khaled']) {
    await note(k, 'alert', 'تنبيه رش مبيدات في الوفرة', 'رش مبيد حشري غداً الساعة 6:00 ص ضمن نطاق 3 كم. احمِ خلاياك قبل الموعد.', 3 * HOUR, a1);
  }
  await note('fahad', 'comment', 'تعليق جديد على مشاركتك', 'م. سارة الرشيدي: فكرة رائعة! هل استخدمت قماشاً عاكساً أم شبكة تظليل عادية؟', HOUR, p1);

  return { created: true, users: PEOPLE.length };
}

// Removes every demo account and everything they made, one table at a time (so it does not depend on ON DELETE CASCADE,
// which SQLite only honours when foreign keys are switched on). Rows of real people are kept; only a real request that a
// demo beekeeper had taken goes back to waiting for a beekeeper.
async function removeDemo(db) {
  const p = [DEMO_FROM, DEMO_TO];
  const steps = [
    "DELETE FROM post_likes WHERE user_id IN (SELECT id FROM users WHERE phone BETWEEN $1 AND $2) OR post_id IN (SELECT id FROM posts WHERE user_id IN (SELECT id FROM users WHERE phone BETWEEN $1 AND $2))",
    "DELETE FROM post_tries WHERE user_id IN (SELECT id FROM users WHERE phone BETWEEN $1 AND $2) OR post_id IN (SELECT id FROM posts WHERE user_id IN (SELECT id FROM users WHERE phone BETWEEN $1 AND $2))",
    "DELETE FROM comments WHERE user_id IN (SELECT id FROM users WHERE phone BETWEEN $1 AND $2) OR post_id IN (SELECT id FROM posts WHERE user_id IN (SELECT id FROM users WHERE phone BETWEEN $1 AND $2))",
    "DELETE FROM posts WHERE user_id IN (SELECT id FROM users WHERE phone BETWEEN $1 AND $2)",
    "DELETE FROM alert_protections WHERE user_id IN (SELECT id FROM users WHERE phone BETWEEN $1 AND $2) OR alert_id IN (SELECT id FROM alerts WHERE user_id IN (SELECT id FROM users WHERE phone BETWEEN $1 AND $2))",
    "DELETE FROM alerts WHERE user_id IN (SELECT id FROM users WHERE phone BETWEEN $1 AND $2)",
    "DELETE FROM request_declines WHERE keeper_id IN (SELECT id FROM users WHERE phone BETWEEN $1 AND $2) OR request_id IN (SELECT id FROM requests WHERE user_id IN (SELECT id FROM users WHERE phone BETWEEN $1 AND $2))",
    "UPDATE requests SET keeper_id = NULL, status = 'pending' WHERE keeper_id IN (SELECT id FROM users WHERE phone BETWEEN $1 AND $2) AND user_id NOT IN (SELECT id FROM users WHERE phone BETWEEN $1 AND $2) AND status IN ('accepted', 'on_the_way')",
    "UPDATE requests SET keeper_id = NULL WHERE keeper_id IN (SELECT id FROM users WHERE phone BETWEEN $1 AND $2) AND user_id NOT IN (SELECT id FROM users WHERE phone BETWEEN $1 AND $2)",
    "DELETE FROM requests WHERE user_id IN (SELECT id FROM users WHERE phone BETWEEN $1 AND $2)",
    "DELETE FROM notifications WHERE user_id IN (SELECT id FROM users WHERE phone BETWEEN $1 AND $2)",
    "DELETE FROM surveys WHERE user_id IN (SELECT id FROM users WHERE phone BETWEEN $1 AND $2)",
    "DELETE FROM refresh_tokens WHERE user_id IN (SELECT id FROM users WHERE phone BETWEEN $1 AND $2)",
  ];
  for (const sql of steps) await db.query(sql, p);
  const r = await db.query('DELETE FROM users WHERE phone BETWEEN $1 AND $2', p);
  return { removed: r.rowCount ?? 0 };
}

module.exports = { seedDemo, removeDemo, hasDemo };
