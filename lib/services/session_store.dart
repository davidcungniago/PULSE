import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/user_model.dart';

class SessionStore extends ChangeNotifier {
  SessionStore(this.storage);
  final FlutterSecureStorage storage;
  String? token;
  User? user;
  bool restoring = true;
  bool _disposed = false;
  int _revision = 0;
  Future<void> _writes = Future.value();

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> restore() async {
    final revision = _revision;
    try {
      final raw = await storage.read(key: 'pulse.session');
      if (revision == _revision && raw != null) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        token = data['AccessToken'] as String;
        user = User.fromJson(data['User'] as Map<String, dynamic>);
      }
    } catch (_) {
      if (revision == _revision) {
        token = null;
        user = null;
      }
    } finally {
      restoring = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> save(Map<String, dynamic> data) async {
    final nextUser = User.fromJson(data['User'] as Map<String, dynamic>);
    final nextToken = data['AccessToken'] as String;
    final revision = ++_revision;
    await _write(() async {
      await storage.write(key: 'pulse.session', value: jsonEncode(data));
      if (_disposed || revision != _revision) return;
      token = nextToken;
      user = nextUser;
      notifyListeners();
    });
  }

  Future<void> clear({String? expectedToken}) async {
    if (expectedToken != null && expectedToken != token) return;
    _revision++;
    final deletion = _write(() => storage.delete(key: 'pulse.session'));
    token = null;
    user = null;
    if (!_disposed) notifyListeners();
    await deletion;
  }

  Future<void> _write(Future<void> Function() action) {
    final pending = _writes.then((_) => action());
    _writes = pending.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return pending;
  }
}

final sessionStoreProvider = ChangeNotifierProvider<SessionStore>((ref) {
  final store = SessionStore(const FlutterSecureStorage());
  store.restore();
  return store;
});
