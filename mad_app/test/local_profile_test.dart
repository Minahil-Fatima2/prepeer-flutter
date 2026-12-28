import 'package:flutter_test/flutter_test.dart';
import 'package:mad_app/auth/auth_service.dart';
import 'package:mad_app/database/local_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  test('profile is saved locally, read back offline, and cleared on logout', () async {
    const user = AppUser(
      id: 'uid-123',
      name: 'Ahmad Nawaz',
      email: 'fa24-bcs-165@students.cuisahiwal.edu.pk',
      role: 'student',
      isVerified: true,
      dept: 'BCS',
      semester: '5',
      roll: 'FA24-BCS-165',
    );
    final store = LocalProfile.instance;
    await store.clear();
    // ignore: avoid_print
    print('1. Before login      -> local profile: ${await store.load()}');

    await store.save(user.toJson());
    final saved = await store.load();
    // ignore: avoid_print
    print('2. After login       -> local profile: $saved');
    expect(saved!['email'], user.email);
    expect(saved.containsKey('password'), isFalse);

    final restored = AppUser.fromJson(saved);
    // ignore: avoid_print
    print('3. Offline restore   -> ${restored.name} (${restored.email}), verified: ${restored.isVerified}');
    expect(restored.name, 'Ahmad Nawaz');
    expect(restored.roll, 'FA24-BCS-165');

    await store.clear();
    // ignore: avoid_print
    print('4. After logout      -> local profile: ${await store.load()}');
    expect(await store.load(), isNull);
  });
}
