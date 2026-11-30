# نحّال الكويت – كل نحلة لها مكان 🐝

نظام كامل لدعم استدامة تربية النحل في دولة الكويت، ويتكون من ثلاثة أجزاء:

| الجزء | المجلد | الوصف |
|---|---|---|
| **تطبيق الجوال** | `lib/`, `android/`, `ios/`, `pubspec.yaml` | Flutter (أندرويد و iOS). يشمل: التسجيل بالهاتف وكلمة المرور، وإنقاذ النحل، وطلبات المناحل، وتنبيهات الرش، والمجتمع، والمعرفة، والاستبيان، ونتائج البحث. الخرائط من OpenStreetMap فلا تحتاج مفتاح Google |
| **الخادم (API)** | `api/` | Node.js + Express + PostgreSQL. التوثيق في `api/openapi.json` والاختبارات في `api/test/` |
| **لوحة المشرف** | `web/` | يقدّمها الخادم نفسه على `/`، وفيها: اعتماد النحّالين، والطلبات، والتنبيهات، والمستخدمون، ونتائج الفرضيات F1–F4 |
| **قاعدة البيانات** | `db/migrations/` | تُنشأ الجداول تلقائياً عند تشغيل الخادم |

---

## ١) تشغيل الخادم واللوحة — الطريقة الأسهل (Docker)

المطلوب: [Docker Desktop](https://www.docker.com/products/docker-desktop/) فقط.

```bash
git clone https://github.com/moha228830/Beens.git
cd Beens
cp .env.example .env        # ثم افتح .env وغيّر القيم
docker compose up -d --build
```

- **لوحة المشرف:** http://localhost:3000
  - اسم المستخدم `admin`، وكلمة المرور هي قيمة `ADMIN_BOOTSTRAP_PASSWORD` في `.env`.
  - يُطلب منك تغييرها عند أول دخول (6 أحرف على الأقل).
- **الـ API:** http://localhost:3000/api
- **فحص الجاهزية:** http://localhost:3000/readyz

البيانات محفوظة في volume اسمه `db-data`، فلا تضيع عند إعادة التشغيل.
- للإيقاف: `docker compose down`.
- لمسح كل شيء: `docker compose down -v`.

## ٢) تشغيل الخادم بدون Docker

المطلوب: Node.js 22 أو أحدث، و PostgreSQL 14 أو أحدث.

```bash
# أنشئ قاعدة بيانات فارغة مرة واحدة
createdb nahhal

cd api
npm ci
export DATABASE_URL=postgres://USER:PASSWORD@localhost:5432/nahhal
export APP_SECRET=$(openssl rand -hex 32)      # 32 حرفاً على الأقل، واحفظه: تغييره يُخرج كل المستخدمين
export ADMIN_BOOTSTRAP_PASSWORD=first-admin-pass
export RUN_MIGRATIONS=true                      # ينشئ الجداول ويحدّثها تلقائياً
npm start                                       # http://localhost:3000
npm test                                        # الاختبارات
```

يمكن تشغيل إنشاء الجداول وحده بالأمر `npm run migrate`.

## ٣) تشغيل تطبيق الجوال

المطلوب: [Flutter](https://docs.flutter.dev/get-started/install) 3.24 أو أحدث، ومعه Android Studio (لأندرويد) أو Xcode (لـ iOS).

```bash
flutter pub get

# محاكي أندرويد ← الخادم على جهازك
flutter run --dart-define=API_BASE=http://10.0.2.2:3000

# محاكي iOS
flutter run --dart-define=API_BASE=http://localhost:3000

# جوال حقيقي على نفس شبكة الواي فاي: استخدم IP جهازك
flutter run --dart-define=API_BASE=http://192.168.1.20:3000
```

> **ملاحظة:** في نسخة أندرويد الرسمية (release) يُسمح بـ `http` للعناوين المحلية (المحاكي و localhost) فقط. على الجوال الحقيقي استخدم `flutter run` العادي (نسخة debug)، أو خادماً بعنوان `https`.

### بناء نسخة للنشر

```bash
flutter build apk --release --dart-define=API_BASE=https://api.your-domain.com
flutter build appbundle --release --dart-define=API_BASE=https://api.your-domain.com   # لمتجر Google Play
flutter build ipa --release --dart-define=API_BASE=https://api.your-domain.com         # لمتجر App Store (على ماك)
```

قبل الرفع للمتجر:
- أنشئ مفتاح توقيع خاصاً بك. راجع [دليل Flutter للنشر على أندرويد](https://docs.flutter.dev/deployment/android#sign-the-app).
- غيّر `applicationId` في `android/app/build.gradle.kts` إن أردت.

---

## البيانات التجريبية

تضيف البيانات التجريبية الآتي:
- 4 نحّالين معتمدين و10 أفراد من المجتمع.
- طلبات إنقاذ ومناحل.
- 3 تنبيهات رش.
- 5 مشاركات، مع إعجابات وتعليقات وتجارب حقيقية.
- إجابات الاستبيان.

هذه هي نفس البيانات التي كان يعرضها التطبيق قبل ربطه بالخادم. **تُضاف بجانب بياناتك الحقيقية ولا تغيّر أي شيء منها**، ويمكن حذفها كلها بخطوة واحدة.

- **من لوحة المشرف:** في تبويب «نتائج البحث»، زر **إضافة البيانات التجريبية**، وزر **حذف البيانات التجريبية**.
- **من سطر الأوامر:** `npm run seed`، وللحذف `npm run seed:remove`. مع Docker: `docker compose exec api npm run seed`.
- **حسابات التجربة:** الأرقام من `50000001` إلى `50000014`، وكلمة المرور `nahhal-demo`. مثلاً:
  - `50000003`: النحّال خالد المطيري.
  - `50000007`: المواطن أحمد العجمي.

## النشر على خادم حقيقي

1. ارفع المستودع إلى أي خادم Linux عليه Docker، ثم شغّل `docker compose up -d --build`.
2. ضع أمامه Caddy أو Nginx بشهادة HTTPS. مثال Caddy:
   ```
   api.your-domain.com {
     reverse_proxy localhost:3000
   }
   ```
3. ابنِ التطبيق بـ `API_BASE=https://api.your-domain.com`.

يمكن أيضاً النشر على Tapnova بالإعداد الموجود في `tapnova.server.json`.

## متغيرات البيئة للخادم

| المتغير | إلزامي | الوصف |
|---|---|---|
| `DATABASE_URL` | ✅ | رابط PostgreSQL |
| `APP_SECRET` | ✅ | سرّ توقيع الجلسات، 32 حرفاً على الأقل |
| `ADMIN_BOOTSTRAP_PASSWORD` | أول مرة | كلمة مرور المشرف الأول (`admin`) |
| `RUN_MIGRATIONS` | | `true` لإنشاء الجداول وتحديثها عند التشغيل |
| `PORT` | | الافتراضي `3000` |
| `WEB_DIR` | | مجلد لوحة المشرف (الافتراضي `../web`) |
| `CORS_ORIGINS` | | نطاقات متصفح مسموح بها، مفصولة بفواصل |
| `RATE_LIMIT_PER_MINUTE` | | الافتراضي `300` |

---

## English

A complete system with three parts:
- **Flutter mobile app:** `lib/`, `android/` and `ios/`.
- **Express + PostgreSQL API:** `api/`. Tests run with `npm test`; the spec is in `api/openapi.json`.
- **Admin web dashboard:** `web/`, served by the API at `/`.

Quick start: `cp .env.example .env && docker compose up -d --build`, then open http://localhost:3000.

Run the app with `flutter run --dart-define=API_BASE=http://10.0.2.2:3000` (Android emulator). Maps use OpenStreetMap, so no Google Maps key is needed.
