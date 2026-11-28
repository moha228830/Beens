# نحّال الكويت – كل نحلة لها مكان 🐝

تطبيق لدعم استدامة تربية النحل في دولة الكويت: إنقاذ طوائف النحل، وتنبيهات رش المبيدات، وطلبات المناحل، ومجتمع الروّاد، والمعرفة، وقياس فرضيات البحث (F1–F4) من بيانات حقيقية.

## مكوّنات المشروع

| المجلد | المحتوى |
|---|---|
| `lib/` و `pubspec.yaml` | تطبيق الجوال (Flutter): التسجيل بالهاتف وكلمة المرور، والخرائط عبر OpenStreetMap دون مفتاح Google |
| `api/` | الخادم (Node.js + Express + PostgreSQL)، والتحقق من المدخلات بـ zod، وكلمات مرور scrypt، وتوكنات وصول وتجديد |
| `api/openapi.json` | توثيق كل مسارات الـ API |
| `api/test/` | اختبارات الخادم (`npm test`) |
| `db/migrations/` | مخطط قاعدة البيانات |
| `web/` | لوحة المشرف: اعتماد النحّالين، والطلبات، والتنبيهات، ونتائج البحث |
| `tapnova.server.json` | إعداد النشر على خادم Tapnova |

## التشغيل محلياً

```bash
# الخادم
cd api
npm ci
DATABASE_URL=postgres://user:pass@localhost:5432/nahhal \
APP_SECRET=$(openssl rand -hex 32) \
ADMIN_BOOTSTRAP_PASSWORD='كلمة-مرور-أولى' \
node server.js
# نفّذ db/migrations/001_init.sql على القاعدة أولاً
npm test

# التطبيق
flutter pub get
flutter run
```

- عنوان الـ API يُضبط في `lib/config.dart`، ويجب أن يكون عنوان **https** على الخادم الحقيقي.
- حساب المشرف الأول اسمه `admin`، وكلمة مروره هي قيمة `ADMIN_BOOTSTRAP_PASSWORD`، ويُطلب تغييرها عند أول دخول (6 أحرف على الأقل).
- على أندرويد أضِف صلاحية `ACCESS_FINE_LOCATION` في `AndroidManifest.xml` لاستخدام الموقع الحالي.

---

**English:** Flutter mobile app (`lib/`), Express + PostgreSQL API (`api/`, tests via `npm test`, spec in `api/openapi.json`), SQL migrations (`db/`) and the admin web dashboard (`web/`). Maps use OpenStreetMap, so no Google Maps key is needed.
