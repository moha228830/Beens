'use strict';
// The supervisor's dashboard (v2). No inline script and no innerHTML: text from the API is always put on the page as text.
const T = {
  somethingWrong: 'حدث خطأ ما. حاول مرة أخرى.',
  offline: 'تعذّر الاتصال بالخادم. تحقق من الإنترنت وحاول مجددًا.',
  wrongLogin: 'اسم المستخدم أو كلمة المرور غير صحيحة.',
  shortPassword: 'كلمة المرور الجديدة 6 أحرف أو أرقام على الأقل.',
  saved: 'تم الحفظ.',
  approved: 'تم اعتماد النحّال وأُرسل له إشعار.',
  rejected: 'تم رفض الطلب وأُرسل للنحّال إشعار.',
  deleted: 'تم الحذف.',
  loading: 'جارٍ التحميل…',
  approve: 'اعتماد',
  reject: 'رفض',
  remove: 'حذف',
  confirmDelete: 'هل تريد حذف هذا التنبيه؟',
};
const TYPE = { rescue: 'إنقاذ نحل', apiary: 'إنشاء منحل' };
const STATUS = { pending: 'بانتظار نحّال', accepted: 'مقبول', on_the_way: 'قيد التنفيذ', done: 'مكتمل', cancelled: 'ملغى' };
const LEVEL = { high: 'خطورة عالية', medium: 'خطورة متوسطة', low: 'خطورة منخفضة' };
const PESTICIDE = { insecticide: 'مبيد حشري', mosquito_fog: 'رش ضبابي للبعوض', fungicide: 'مبيد فطري', herbicide: 'مبيد أعشاب' };
const SOURCE = { farm: 'مزرعة', municipality: 'البلدية', company: 'شركة مكافحة', other: 'أخرى' };
const ROLE = { citizen: 'من المجتمع', beekeeper: 'نحّال' };
const KSTATUS = { none: '', pending: 'بانتظار الاعتماد', approved: 'معتمد', rejected: 'مرفوض' };

let token = null;
try { token = sessionStorage.getItem('nahhal-admin'); } catch { token = null; }
let lastRequests = [];
let firstPassword = null; // kept in memory only, for the forced first change, then cleared

const $ = (id) => document.getElementById(id);
const el = (tag, cls, text) => {
  const e = document.createElement(tag);
  if (cls) e.className = cls;
  if (text != null) e.textContent = String(text);
  return e;
};
const fmt = (iso) => (iso ? new Date(iso).toLocaleString('ar-KW', { dateStyle: 'medium', timeStyle: 'short' }) : '—');
const pct = (v) => (v == null ? '—' : `${v}%`);

function say(msg, kind) {
  const s = $('status');
  s.textContent = msg || '';
  s.className = msg ? `notice ${kind || 'error'}` : 'notice';
}

async function busy(btn, work) {
  btn.disabled = true;
  try { return await work(); } finally { btn.disabled = false; }
}

async function api(method, path, body) {
  let res;
  try {
    res = await fetch(path, {
      method,
      headers: { 'content-type': 'application/json', ...(token ? { authorization: `Bearer ${token}` } : {}) },
      body: body ? JSON.stringify(body) : undefined,
    });
  } catch {
    throw new Error(T.offline);
  }
  const data = res.status === 204 ? null : await res.json().catch(() => null);
  const code = data && data.error && data.error.code;
  if (res.status === 401 && token && code === 'unauthenticated') { signOut(); } // only an expired session signs out
  if (!res.ok) {
    const e = new Error(res.status === 401 ? T.wrongLogin : T.somethingWrong);
    e.code = code;
    throw e;
  }
  return data;
}

function view(name) {
  $('login-view').hidden = name !== 'login';
  $('change-view').hidden = name !== 'change';
  $('dash-view').hidden = name !== 'dash';
  $('logout').hidden = name === 'login';
}

function signOut() {
  token = null;
  try { sessionStorage.removeItem('nahhal-admin'); } catch { /* private mode */ }
  view('login');
}

// ---------- overview ----------
function stat(value, label) {
  const box = el('div', 'stat');
  box.append(el('strong', null, value), el('span', 'muted', label));
  return box;
}

function bar(label, before, after) {
  const wrap = el('div', 'compare');
  wrap.append(el('div', 'compare-label', label));
  for (const [name, v, cls] of [['قبل', before, 'before'], ['بعد', after, 'after']]) {
    const row = el('div', 'bar-row');
    const p = document.createElement('progress');
    p.max = 100;
    p.value = v == null ? 0 : v;
    p.className = cls;
    p.setAttribute('aria-label', `${label} ${name}`);
    row.append(el('span', 'muted', name), p, el('b', null, pct(v)));
    wrap.append(row);
  }
  return wrap;
}

function card(code, title, statement, children) {
  const c = el('article', 'card stack hyp');
  const head = el('div', 'row');
  head.append(el('span', 'code', code), el('h3', null, title));
  c.append(head, el('p', 'muted small', statement), ...children);
  return c;
}

function numbers(pairs) {
  const s = el('div', 'stats small-stats');
  for (const [v, l] of pairs) s.append(stat(v, l));
  return s;
}

async function loadOverview() {
  $('participants').replaceChildren(el('p', 'loading', T.loading));
  const { research: r } = await api('GET', '/api/admin/overview');
  const p = r.participants;
  $('participants').replaceChildren(
    stat(p.citizens, 'من المجتمع'),
    stat(p.keepersApproved, 'نحّال معتمد'),
    stat(p.keepersPending, 'بانتظار الاعتماد'),
    stat(`${p.surveysBefore} / ${p.surveysAfter}`, 'استبيان قبل / بعد'),
  );
  const badge = $('pending-badge');
  badge.hidden = p.keepersPending === 0;
  badge.textContent = String(p.keepersPending);

  const weeks = el('div', 'weeks');
  const max = Math.max(1, ...r.f3.weeks);
  r.f3.weeks.forEach((n, i) => {
    const col = el('div', 'week');
    const p2 = document.createElement('progress');
    p2.max = max;
    p2.value = n;
    p2.setAttribute('aria-label', `الأسبوع ${i + 1}`);
    col.append(el('b', null, n), p2, el('span', 'muted small', `أسبوع ${i + 1}`));
    weeks.append(col);
  });

  $('hypotheses').replaceChildren(
    card('ف1', 'خدمة النقل تغيّر سلوك الناس', 'إذا توفّرت خدمة سهلة لطلب نقل النحل، فإن الناس سيختارون نقله بدل قتله.', [
      bar('سيقتلون النحل بالمبيد', r.f1.killBefore, r.f1.killAfter),
      bar('سيطلبون نحّالاً لنقله', r.f1.callKeeperBefore, r.f1.callKeeperAfter),
      numbers([[r.f1.rescueRequests, 'طلب إنقاذ'], [r.f1.rescuesDone, 'عملية إنقاذ مكتملة']]),
    ]),
    card('ف2', 'تنبيه المبيدات يقلل الخسائر', 'إذا وصل تنبيه الرش إلى النحالين قبل موعده، فإن خسائر النحل بسبب المبيدات ستقل.', [
      bar('يعرفون خطر المبيدات على النحل', r.f2.knowsPesticideRiskBefore, r.f2.knowsPesticideRiskAfter),
      numbers([[r.f2.alerts, 'تنبيه رش'], [r.f2.reportedByCommunity, 'بلاغ من المجتمع'], [r.f2.protections, 'تأمين خلايا'], [pct(r.f2.alertsCoveredPct), 'تنبيهات استجاب لها نحّال']]),
    ]),
    card('ف3', 'زيادة عدد المناحل', 'إذا سهّل التطبيق إنشاء المناحل، فإن عدد خلايا النحل في الكويت سيزداد.', [
      weeks,
      bar('يقبلون منحلاً في بيوتهم', r.f3.acceptApiaryBefore, r.f3.acceptApiaryAfter),
      numbers([[r.f3.apiaryRequests, 'طلب منحل'], [r.f3.apiariesDone, 'منحل مكتمل'], [r.f3.hivesRequested4w, 'خلية مطلوبة (٤ أسابيع)']]),
    ]),
    card('ف4', 'انتشار حلول الاستدامة', 'إذا تشارك رواد النحل تجاربهم في مجتمع واحد، فإن حلول الاستدامة ستنتشر أسرع.', [
      numbers([[r.f4.sustainabilityPosts, 'حل استدامة'], [r.f4.researchPosts, 'بحث'], [r.f4.experiencePosts, 'تجربة'], [r.f4.tries, 'مرة جُرّب فيها حل'], [r.f4.peopleWhoTried, 'شخص جرّب']]),
    ]),
  );
}

// ---------- keepers ----------
async function loadKeepers() {
  const status = $('keeper-status').value;
  const list = $('keepers');
  list.replaceChildren(el('li', 'loading', T.loading));
  const { keepers } = await api('GET', `/api/admin/keepers?status=${encodeURIComponent(status)}`);
  list.replaceChildren(...keepers.map((k) => {
    const li = el('li', 'item');
    const info = el('div', 'stack tight');
    info.append(el('strong', null, k.name), el('span', 'muted small', `${k.area} · ${k.phone} · خبرة ${k.yearsExperience} سنة · ${fmt(k.createdAt)}`));
    const actions = el('div', 'row');
    if (k.status !== 'approved') {
      const ok = el('button', null, T.approve);
      ok.type = 'button';
      ok.addEventListener('click', () => busy(ok, async () => {
        try { await api('POST', `/api/admin/keepers/${k.id}/approve`); say(T.approved, 'ok'); await loadKeepers(); } catch (e) { say(e.message); }
      }));
      actions.append(ok);
    }
    if (k.status !== 'rejected') {
      const no = el('button', 'danger', T.reject);
      no.type = 'button';
      no.addEventListener('click', () => busy(no, async () => {
        try { await api('POST', `/api/admin/keepers/${k.id}/reject`); say(T.rejected, 'ok'); await loadKeepers(); } catch (e) { say(e.message); }
      }));
      actions.append(no);
    }
    li.append(info, actions);
    return li;
  }));
  $('keepers-empty').hidden = keepers.length > 0;
}

// ---------- tables ----------
function table(id, head, rows) {
  const t = $(id);
  const thead = el('thead');
  const hr = el('tr');
  head.forEach((h) => hr.append(el('th', null, h)));
  thead.append(hr);
  const tbody = el('tbody');
  rows.forEach((cells) => {
    const tr = el('tr');
    cells.forEach((c) => {
      const td = el('td');
      if (c instanceof Node) td.append(c); else td.textContent = c == null ? '—' : String(c);
      tr.append(td);
    });
    tbody.append(tr);
  });
  t.replaceChildren(thead, tbody);
  $(`${id}-empty`).hidden = rows.length > 0;
}

async function loadRequests() {
  const { requests } = await api('GET', '/api/admin/requests');
  lastRequests = requests;
  table('requests', ['#', 'النوع', 'الحالة', 'المكان', 'المنطقة', 'صاحب الطلب', 'النحّال', 'التاريخ'], requests.map((r) => [
    r.id,
    TYPE[r.type] + (r.urgent ? ' · عاجل' : '') + (r.hives ? ` · ${r.hives} خلايا` : ''),
    el('span', `badge s-${r.status}`, STATUS[r.status]),
    r.place, r.area, r.owner, r.keeper, fmt(r.createdAt),
  ]));
}

async function loadAlerts() {
  const { alerts } = await api('GET', '/api/admin/alerts');
  const list = $('alerts');
  list.replaceChildren(...alerts.map((a) => {
    const li = el('li', 'item');
    const info = el('div', 'stack tight');
    const title = el('div', 'row');
    title.append(el('strong', null, `${PESTICIDE[a.pesticide] || a.pesticide} – ${a.area}`), el('span', `badge l-${a.level}`, LEVEL[a.level]));
    info.append(title, el('span', 'muted small', `${a.sprayDate} الساعة ${a.sprayTime} · ${SOURCE[a.source] || a.source} · نطاق ${a.radiusKm} كم · ${a.protections} نحّال أمّن خلاياه${a.location ? ` · ${a.location}` : ''}`));
    const del = el('button', 'danger', T.remove);
    del.type = 'button';
    del.addEventListener('click', () => {
      if (!window.confirm(T.confirmDelete)) return;
      busy(del, async () => {
        try { await api('DELETE', `/api/admin/alerts/${a.id}`); say(T.deleted, 'ok'); await loadAlerts(); } catch (e) { say(e.message); }
      });
    });
    li.append(info, del);
    return li;
  }));
  $('alerts-empty').hidden = alerts.length > 0;
}

async function loadUsers() {
  const { users } = await api('GET', '/api/admin/users');
  table('users', ['#', 'الاسم', 'الهاتف', 'النوع', 'المنطقة', 'التسجيل'], users.map((u) => [
    u.id, u.name, u.phone, `${ROLE[u.role]}${u.role === 'beekeeper' ? ` (${KSTATUS[u.keeperStatus]})` : ''}`, u.area, fmt(u.createdAt),
  ]));
}

const loaders = { overview: () => Promise.all([loadOverview(), loadDemo()]), keepers: loadKeepers, requests: loadRequests, alerts: loadAlerts, users: loadUsers };

async function loadDemo() {
  const d = await api('GET', '/api/admin/demo');
  $('demo-state').textContent = d.present ? 'مضافة' : 'غير مضافة';
  $('demo-password').textContent = d.password;
  $('demo-add').hidden = d.present;
  $('demo-remove').hidden = !d.present;
}

async function openTab(name) {
  document.querySelectorAll('.tab').forEach((b) => b.setAttribute('aria-selected', String(b.dataset.tab === name)));
  Object.keys(loaders).forEach((k) => { $(`tab-${k}`).hidden = k !== name; });
  try { await loaders[name](); say(''); } catch (e) {
    if (e.code === 'must_change_password') { $('current-field').hidden = true; view('change'); } else say(e.message);
  }
}

// ---------- events ----------
$('login').addEventListener('submit', async (e) => {
  e.preventDefault();
  const btn = e.submitter || $('login').querySelector('button');
  await busy(btn, async () => {
    try {
      const password = $('password').value;
      const data = await api('POST', '/api/admin/login', { username: $('username').value.trim(), password });
      token = data.token;
      try { sessionStorage.setItem('nahhal-admin', token); } catch { /* private mode */ }
      $('password').value = '';
      say('');
      if (data.mustChange) { firstPassword = password; $('current-field').hidden = true; view('change'); } else { view('dash'); await openTab('overview'); }
    } catch (err) { say(err.message); }
  });
});

$('change').addEventListener('submit', async (e) => {
  e.preventDefault();
  const next = $('next').value;
  if (next.length < 6) { $('next').setAttribute('aria-invalid', 'true'); say(T.shortPassword); return; }
  $('next').removeAttribute('aria-invalid');
  const btn = e.submitter || $('change').querySelector('button');
  await busy(btn, async () => {
    try {
      const current = $('current-field').hidden ? undefined : $('current').value;
      await api('POST', '/api/admin/password', current === undefined ? { next } : { current, next });
      firstPassword = null;
      $('current-field').hidden = false;
      $('current').value = '';
      $('next').value = '';
      say(T.saved, 'ok');
      view('dash');
      await openTab('overview');
    } catch (err) {
      if (err.code === 'invalid_credentials') { firstPassword = null; $('current-field').hidden = false; say('كلمة المرور الحالية غير صحيحة. اكتبها في الحقل الأول.'); }
      else if (err.code === 'same_password') say('اختر كلمة مرور مختلفة عن الأولى.');
      else say(err.message);
    }
  });
});

document.querySelectorAll('.tab').forEach((b) => b.addEventListener('click', () => openTab(b.dataset.tab)));
$('keeper-status').addEventListener('change', () => loadKeepers().catch((e) => say(e.message)));
$('demo-add').addEventListener('click', () => busy($('demo-add'), async () => {
  try {
    await api('POST', '/api/admin/demo');
    say('أُضيفت البيانات التجريبية.', 'ok');
    await Promise.all([loadDemo(), loadOverview()]);
  } catch (e) { say(e.message); }
}));
$('demo-remove').addEventListener('click', () => {
  if (!window.confirm('حذف كل حسابات التجربة وما أنشأته؟ بياناتك الحقيقية لن تتأثر.')) return;
  busy($('demo-remove'), async () => {
    try {
      await api('DELETE', '/api/admin/demo');
      say('حُذفت البيانات التجريبية.', 'ok');
      await Promise.all([loadDemo(), loadOverview()]);
    } catch (e) { say(e.message); }
  });
});
$('refresh').addEventListener('click', () => loadOverview().catch((e) => say(e.message)));
$('logout').addEventListener('click', () => { signOut(); say(''); });
$('export').addEventListener('click', () => {
  const esc = (v) => `"${String(v == null ? '' : v).replace(/"/g, '""')}"`;
  const lines = [['id', 'type', 'status', 'place', 'area', 'urgent', 'hives', 'owner', 'keeper', 'created_at'].join(',')]
    .concat(lastRequests.map((r) => [r.id, r.type, r.status, r.place, r.area, r.urgent, r.hives, r.owner, r.keeper, r.createdAt].map(esc).join(',')));
  const blob = new Blob(['﻿' + lines.join('\n')], { type: 'text/csv;charset=utf-8' });
  const a = document.createElement('a');
  a.href = URL.createObjectURL(blob);
  a.download = 'nahhal-requests.csv';
  a.click();
  URL.revokeObjectURL(a.href);
});

if (token) { view('dash'); openTab('overview'); } else { view('login'); }
