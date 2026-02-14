import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:dcu_groups/services/auth/user_notifier.dart';
import 'user_notifier_test_data.dart';

@GenerateNiceMocks([MockSpec<UserNotifier>(as: #MockServerUserNotifier)])
void main() {
  group('UserNotifier Logic Tests', () {
    test('1. setUser() updates state and notifies listeners', () {
      final notifier = UserNotifier(null);
      final testUser = createTestUser(name: 'Initial User');

      int notifyCount = 0;
      notifier.addListener(() => notifyCount++);
      notifier.setUser(testUser);
      expect(notifier.user, testUser);
      expect(notifyCount, 1);
    });

    test('2. update() modifies data correctly via copyWith', () {
      final initialUser = createTestUser(uid: 'user_123', name: 'Old Name');
      final notifier = UserNotifier(initialUser);

      int notifyCount = 0;
      notifier.addListener(() => notifyCount++);
      notifier.update(displayName: 'New Name', bio: 'New Bio');
      expect(notifier.user?.displayName, 'New Name');
      expect(notifier.user?.bio, 'New Bio');
      expect(notifier.user?.firebaseUid, 'user_123');
      expect(notifyCount, 1);
    });

    test('3. update() ignores calls if the current user is null', () {
      final notifier = UserNotifier(null);
      int notifyCount = 0;
      notifier.addListener(() => notifyCount++);
      notifier.update(displayName: 'Should fail');
      expect(notifier.user, isNull);
      expect(notifyCount, 0);
    });

    test('4. update() handles nested AcademicProfile changes', () {
      final initialUser = createTestUser();
      final notifier = UserNotifier(initialUser);
      final newAcademic = createMockAcademicProfile(degree: 'Data Science');
      notifier.update(academic: newAcademic);
      expect(notifier.user?.academic.degree, 'Data Science');
      expect(notifier.user?.displayName, initialUser.displayName);
    });
  });
}
