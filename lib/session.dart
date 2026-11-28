import 'package:flutter/foundation.dart';

import 'api.dart';
import 'models.dart';

/// Who is signed in, and a counter that tells every list on screen to load again after something changed.
class AppState extends ChangeNotifier {
  User? user;
  int unread = 0;
  List<String> surveys = const [];
  int bump = 0;

  bool get isKeeper => user?.isKeeper ?? false;
  bool get approvedKeeper => user?.isApprovedKeeper ?? false;

  Future<void> loadMe() async {
    final j = await Api.I.get('/api/me') as Map<String, dynamic>;
    user = User.fromJson(j['user'] as Map<String, dynamic>);
    unread = (j['unread'] as num?)?.toInt() ?? 0;
    surveys = ((j['surveys'] as List?) ?? const []).cast<String>();
    notifyListeners();
  }

  void setUser(User u) {
    user = u;
    notifyListeners();
  }

  Future<void> refreshMe() async {
    try {
      await loadMe();
    } catch (_) {}
  }

  /// Something changed on the server: lists reload.
  void changed() {
    bump++;
    notifyListeners();
    refreshMe();
  }

  Future<void> signOut() async {
    await Api.I.logout();
    user = null;
    unread = 0;
    surveys = const [];
    notifyListeners();
  }
}

final appState = AppState();
