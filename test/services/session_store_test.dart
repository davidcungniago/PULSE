import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulse/services/session_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('penutupan sesi lama tidak menghapus sesi akun yang baru', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final store = SessionStore(const FlutterSecureStorage());
    addTearDown(store.dispose);
    await store.restore();
    await store.save(_session('sesi-lama', 'it'));
    await store.save(_session('sesi-baru', 'karyawan'));
    await store.clear(expectedToken: 'sesi-lama');

    expect(store.token, 'sesi-baru');
    expect(store.user?.id, 'karyawan');
    final restored = SessionStore(const FlutterSecureStorage());
    addTearDown(restored.dispose);
    await restored.restore();
    expect(restored.user?.id, 'karyawan');
  });

  test('hapus dan simpan berurutan mempertahankan sesi terbaru', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final store = SessionStore(const FlutterSecureStorage());
    addTearDown(store.dispose);
    await store.restore();
    await store.save(_session('sebelum', 'akun'));
    final closing = store.clear(expectedToken: 'sebelum');
    final signingIn = store.save(_session('sesudah', 'akun'));
    await Future.wait([closing, signingIn]);

    final restored = SessionStore(const FlutterSecureStorage());
    addTearDown(restored.dispose);
    await restored.restore();
    expect(restored.token, 'sesudah');
  });
}

Map<String, dynamic> _session(String token, String id) => {
      'AccessToken': token,
      'User': {'Id': id, 'Email': '$id@example.com'},
    };
