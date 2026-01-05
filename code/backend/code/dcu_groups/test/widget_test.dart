import 'package:dcu_groups/screens/barrel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:dcu_groups/classes/auth.dart';

class FakeUser extends Fake implements User {
  @override
  String get email => 'test@example.com';
}

void main() {
  test('dummy test', () {
    expect(1 + 1, 2);
  });
  // testWidgets('CustomAppBar shows logged-in user', (tester) async {
  //   final fakeStream = Stream<User?>.value(FakeUser());
  //   Auth.setTestAuth(FakeFirebaseAuth(), fakeStream);
  //   await tester.pumpWidget(DashboardScreen());
  // });
}

class FakeFirebaseAuth extends Fake implements FirebaseAuth {
  @override
  User? get currentUser => FakeUser();

  @override
  Stream<User?> authStateChanges() => Stream<User?>.value(FakeUser());

  @override
  Future<void> signOut() async {}
}
