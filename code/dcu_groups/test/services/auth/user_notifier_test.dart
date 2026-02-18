import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:dcu_groups/services/auth/user_notifier.dart';
import 'package:dcu_groups/services/db/models/models_user.dart';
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

    test('4. update() handles moodleId changes', () {
      final initialUser = createTestUser();
      final notifier = UserNotifier(initialUser);
      notifier.update(moodleId: 999);
      expect(notifier.user?.moodleId, 999);
      expect(notifier.user?.displayName, initialUser.displayName);
    });

    test('5. updateAcademicInfo() modifies academic fields', () {
      final initialUser = createTestUser();
      final notifier = UserNotifier(initialUser);
      notifier.updateAcademicInfo(
        moodleId: 500,
        degree: 'Data Science',
        year: 4,
      );
      expect(notifier.user?.moodleId, 500);
      expect(notifier.user?.degree, 'Data Science');
      expect(notifier.user?.year, 4);
    });

    test('6. updateAcademicInfo() ignores when user is null', () {
      final notifier = UserNotifier(null);
      int notifyCount = 0;
      notifier.addListener(() => notifyCount++);
      notifier.updateAcademicInfo(moodleId: 500);
      expect(notifier.user, isNull);
      expect(notifyCount, 0);
    });

    test('7. clearUser() sets user to null', () {
      final notifier = UserNotifier(createTestUser());
      int notifyCount = 0;
      notifier.addListener(() => notifyCount++);
      notifier.clearUser();
      expect(notifier.user, isNull);
      expect(notifyCount, 1);
    });

    test('8. addInterest() adds a new category', () {
      final notifier = UserNotifier(createTestUser(interests: []));
      final cat = Category(id: 1, name: 'Sports');
      notifier.addInterest(cat);
      expect(notifier.user?.interests.length, 1);
      expect(notifier.user?.interests.first.name, 'Sports');
    });

    test('9. addInterest() does not add duplicate', () {
      final cat = Category(id: 1, name: 'Sports');
      final notifier = UserNotifier(createTestUser(interests: [cat]));
      int notifyCount = 0;
      notifier.addListener(() => notifyCount++);
      notifier.addInterest(cat);
      expect(notifier.user?.interests.length, 1);
      expect(notifyCount, 0);
    });

    test('10. removeInterest() removes a category', () {
      final cat = Category(id: 1, name: 'Sports');
      final notifier = UserNotifier(createTestUser(interests: [cat]));
      notifier.removeInterest(1);
      expect(notifier.user?.interests.length, 0);
    });

    test('11. addFriend() adds a new friend', () {
      final notifier = UserNotifier(createTestUser(friends: []));
      final friend = Friend(firebaseUid: 'friend-1', displayName: 'Friend One');
      notifier.addFriend(friend);
      expect(notifier.user?.friends.length, 1);
      expect(notifier.user?.friends.first.displayName, 'Friend One');
    });

    test('12. addFriend() does not add duplicate', () {
      final friend = Friend(firebaseUid: 'friend-1', displayName: 'Friend One');
      final notifier = UserNotifier(createTestUser(friends: [friend]));
      int notifyCount = 0;
      notifier.addListener(() => notifyCount++);
      notifier.addFriend(friend);
      expect(notifier.user?.friends.length, 1);
      expect(notifyCount, 0);
    });

    test('13. removeFriend() removes a friend', () {
      final friend = Friend(firebaseUid: 'friend-1', displayName: 'Friend One');
      final notifier = UserNotifier(createTestUser(friends: [friend]));
      notifier.removeFriend('friend-1');
      expect(notifier.user?.friends.length, 0);
    });
  });
}
