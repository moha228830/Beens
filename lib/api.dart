import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'config.dart';

class ApiException implements Exception {
  ApiException(this.status, this.code, this.message);
  final int status;
  final String code;
  final String message;

  @override
  String toString() => message;
}

String _arabic(String code, int status) {
  switch (code) {
    case 'phone_taken':
      return 'هذا الرقم مسجّل مسبقاً. سجّل الدخول بدلاً من ذلك.';
    case 'invalid_credentials':
      return 'رقم الهاتف أو كلمة المرور غير صحيحة.';
    case 'invalid_request':
    case 'invalid_json':
      return 'تحقق من البيانات المدخلة وحاول مجدداً.';
    case 'keeper_not_approved':
      return 'حسابك كنحّال بانتظار اعتماد المشرف.';
    case 'not_a_keeper':
      return 'هذه الخدمة للنحّالين فقط.';
    case 'already_taken':
      return 'سبقك نحّال آخر إلى هذا الطلب، أو أُلغي.';
    case 'not_available':
      return 'فعّل حالة «متاح» أولاً لاستقبال الطلبات.';
    case 'not_cancellable':
      return 'لا يمكن إلغاء الطلب في هذه المرحلة.';
    case 'bad_date':
      return 'اختر تاريخاً من اليوم وحتى 60 يوماً قادمة.';
    case 'not_found':
      return 'لم يعد هذا العنصر موجوداً.';
    case 'not_triable':
      return 'يمكن تجربة الحلول والأبحاث فقط.';
    case 'no_next_step':
    case 'changed':
      return 'تغيّرت حالة الطلب، حدّث الصفحة.';
    case 'unauthenticated':
    case 'invalid_refresh':
      return 'انتهت الجلسة، سجّل الدخول مرة أخرى.';
  }
  if (status == 429) return 'محاولات كثيرة، انتظر قليلاً ثم حاول مجدداً.';
  if (status == 413) return 'النص طويل جداً.';
  if (status >= 500) return 'حدث خطأ في الخادم، حاول بعد قليل.';
  return 'تعذّر إتمام الطلب، حاول مجدداً.';
}

/// The one client the screens use. It adds the access token, refreshes it once on a 401, and turns every failure into an
/// ApiException with an Arabic message. Tokens live in the phone's secure storage (Keystore), never in plain preferences.
class Api {
  Api._();
  static final Api I = Api._();
  static const _storage = FlutterSecureStorage();
  final http.Client _client = http.Client();
  String? _token;
  String? _refresh;
  Future<bool>? _refreshing;
  void Function()? onSignedOut;

  bool get hasSession => _refresh != null;

  Future<bool> restore() async {
    try {
      _token = await _storage.read(key: 'token');
      _refresh = await _storage.read(key: 'refresh');
    } catch (_) {}
    return _refresh != null;
  }

  Future<bool> seenOnboarding() async {
    try {
      return await _storage.read(key: 'onboarded') == '1';
    } catch (_) {
      return false;
    }
  }

  Future<void> markOnboarded() async {
    try {
      await _storage.write(key: 'onboarded', value: '1');
    } catch (_) {}
  }

  Future<void> _save(Map<String, dynamic> j) async {
    _token = j['token'] as String?;
    _refresh = j['refreshToken'] as String?;
    try {
      await _storage.write(key: 'token', value: _token);
      await _storage.write(key: 'refresh', value: _refresh);
    } catch (_) {}
  }

  Future<void> _clear() async {
    _token = null;
    _refresh = null;
    try {
      await _storage.delete(key: 'token');
      await _storage.delete(key: 'refresh');
    } catch (_) {}
  }

  Future<Map<String, dynamic>> login(String phone, String password) async {
    final j = await send('POST', '/api/auth/login', body: {'phone': phone, 'password': password}, auth: false) as Map<String, dynamic>;
    await _save(j);
    return j;
  }

  Future<Map<String, dynamic>> register(Map<String, dynamic> body) async {
    final j = await send('POST', '/api/auth/register', body: body, auth: false) as Map<String, dynamic>;
    await _save(j);
    return j;
  }

  Future<void> logout() async {
    final r = _refresh;
    if (r != null) {
      try {
        await send('POST', '/api/auth/logout', body: {'refreshToken': r}, auth: false);
      } catch (_) {}
    }
    await _clear();
  }

  Future<void> forget() => _clear();

  Future<dynamic> get(String path) => send('GET', path);
  Future<dynamic> post(String path, [Object? body]) => send('POST', path, body: body);
  Future<dynamic> patch(String path, Object body) => send('PATCH', path, body: body);
  Future<dynamic> delete(String path) => send('DELETE', path);

  Future<dynamic> send(String method, String path, {Object? body, bool auth = true, bool retried = false}) async {
    final req = http.Request(method, Uri.parse('$apiBase$path'));
    req.headers['content-type'] = 'application/json';
    req.headers['accept'] = 'application/json';
    if (auth && _token != null) req.headers['authorization'] = 'Bearer $_token';
    if (body != null) req.body = jsonEncode(body);
    http.Response res;
    try {
      res = await http.Response.fromStream(await _client.send(req).timeout(const Duration(seconds: 20)));
    } on TimeoutException {
      throw ApiException(0, 'timeout', 'انتهت مهلة الاتصال، حاول مرة أخرى.');
    } catch (_) {
      throw ApiException(0, 'network', 'تعذّر الاتصال بالخادم، تحقق من الإنترنت.');
    }
    final text = utf8.decode(res.bodyBytes);
    dynamic data;
    if (text.isNotEmpty) {
      try {
        data = jsonDecode(text);
      } catch (_) {
        data = null;
      }
    }
    var code = 'error';
    if (data is Map && data['error'] is Map) code = (data['error']['code'] ?? 'error').toString();
    if (res.statusCode == 401 && auth && !retried && code == 'unauthenticated') {
      if (_refresh != null && await _tryRefresh()) return send(method, path, body: body, auth: auth, retried: true);
      await _clear();
      onSignedOut?.call();
    }
    if (res.statusCode >= 400) throw ApiException(res.statusCode, code, _arabic(code, res.statusCode));
    return data;
  }

  Future<bool> _tryRefresh() => _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);

  Future<bool> _doRefresh() async {
    try {
      final j = await send('POST', '/api/auth/refresh', body: {'refreshToken': _refresh}, auth: false) as Map<String, dynamic>;
      await _save(j);
      return true;
    } catch (_) {
      return false;
    }
  }
}
