import 'package:dcu_groups/components/profile.dart';
import 'package:dcu_groups/services/db/models/models_user.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

UserModel _testUser({
  String displayName = 'Jane Doe',
  String? bio,
  String? pronouns,
  String? degree,
  int? year,
  List<Category> interests = const [],
  List<Friend> friends = const [],
}) {
  return UserModel(
    firebaseUid: 'uid-001',
    displayName: displayName,
    bio: bio,
    pronouns: pronouns,
    degree: degree,
    year: year,
    interests: interests,
    friends: friends,
  );
}

Category _category(String name) =>
    Category(id: name.hashCode, name: name);

Friend _friend(String uid, String name) =>
    Friend(firebaseUid: uid, displayName: name);

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  group('Profile – logged-in state', () {
    testWidgets('1. displays display name in header', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Profile(
            isLoggedIn: true,
            displayName: 'Ryan McGoldrick',
            email: 'ryan@dcu.ie',
            user: _testUser(displayName: 'Ryan McGoldrick'),
          ),
        ),
      );
      expect(find.text('Ryan McGoldrick'), findsWidgets);
    });

    testWidgets('2. displays email when provided', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Profile(
            isLoggedIn: true,
            displayName: 'Jane Doe',
            email: 'jane.doe@dcu.ie',
            user: _testUser(),
          ),
        ),
      );
      expect(find.text('jane.doe@dcu.ie'), findsOneWidget);
    });

    testWidgets('3. shows Edit Profile button when logged in', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Profile(
            isLoggedIn: true,
            displayName: 'Jane Doe',
            user: _testUser(),
          ),
        ),
      );
      expect(find.text('Edit Profile'), findsOneWidget);
    });

    testWidgets('4. shows Log Out button when logged in', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Profile(
            isLoggedIn: true,
            displayName: 'Jane Doe',
            user: _testUser(),
          ),
        ),
      );
      expect(find.text('Log Out'), findsOneWidget);
    });

    testWidgets('5. shows Switch Account button when logged in',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          Profile(
            isLoggedIn: true,
            displayName: 'Jane Doe',
            user: _testUser(),
          ),
        ),
      );
      expect(find.text('Switch Account'), findsOneWidget);
    });

    testWidgets('6. does not show Login button when logged in',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          Profile(
            isLoggedIn: true,
            displayName: 'Jane Doe',
            user: _testUser(),
          ),
        ),
      );
      expect(find.text('Login'), findsNothing);
    });

    testWidgets('7. displays pronouns badge when set', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Profile(
            isLoggedIn: true,
            displayName: 'Jane Doe',
            user: _testUser(pronouns: 'she/her'),
          ),
        ),
      );
      expect(find.text('she/her'), findsOneWidget);
    });

    testWidgets('8. does not display pronouns badge when null', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Profile(
            isLoggedIn: true,
            displayName: 'Jane Doe',
            user: _testUser(pronouns: null),
          ),
        ),
      );
      expect(find.text('she/her'), findsNothing);
    });

    testWidgets('9. displays bio when provided', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Profile(
            isLoggedIn: true,
            displayName: 'Jane Doe',
            user: _testUser(bio: 'DCU student passionate about AI.'),
          ),
        ),
      );
      expect(find.text('DCU student passionate about AI.'), findsOneWidget);
    });

    testWidgets('10. displays degree and year info', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Profile(
            isLoggedIn: true,
            displayName: 'Jane Doe',
            user: _testUser(degree: 'Computer Science', year: 3),
          ),
        ),
      );
      expect(find.text('Computer Science · Year 3'), findsOneWidget);
    });

    testWidgets('11. displays only degree when year is null', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Profile(
            isLoggedIn: true,
            displayName: 'Jane Doe',
            user: _testUser(degree: 'Business', year: null),
          ),
        ),
      );
      expect(find.text('Business'), findsOneWidget);
    });

    testWidgets('12. displays interest chips', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Profile(
            isLoggedIn: true,
            displayName: 'Jane Doe',
            user: _testUser(
              interests: [_category('Flutter'), _category('Machine Learning')],
            ),
          ),
        ),
      );
      expect(find.text('Flutter'), findsOneWidget);
      expect(find.text('Machine Learning'), findsOneWidget);
    });

    testWidgets('13. displays singular friend count', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Profile(
            isLoggedIn: true,
            displayName: 'Jane Doe',
            user: _testUser(friends: [_friend('uid-2', 'Alice')]),
          ),
        ),
      );
      expect(find.text('1 friend'), findsOneWidget);
    });

    testWidgets('14. displays plural friend count', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Profile(
            isLoggedIn: true,
            displayName: 'Jane Doe',
            user: _testUser(
              friends: [_friend('u2', 'Alice'), _friend('u3', 'Bob')],
            ),
          ),
        ),
      );
      expect(find.text('2 friends'), findsOneWidget);
    });

    testWidgets('15. shows two-letter initials in avatar', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Profile(
            isLoggedIn: true,
            displayName: 'Jane Doe',
            user: _testUser(displayName: 'Jane Doe'),
          ),
        ),
      );
      expect(find.text('JD'), findsOneWidget);
    });

    testWidgets('16. shows single-letter initial for one-word name',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          Profile(
            isLoggedIn: true,
            displayName: 'Alice',
            user: _testUser(displayName: 'Alice'),
          ),
        ),
      );
      expect(find.text('A'), findsOneWidget);
    });

    testWidgets('17. onSignOut callback fires when Log Out tapped',
        (tester) async {
      var called = false;
      await tester.pumpWidget(
        _wrap(
          Profile(
            isLoggedIn: true,
            displayName: 'Jane Doe',
            user: _testUser(),
            onSignOut: () async {
              called = true;
            },
          ),
        ),
      );
      await tester.tap(find.text('Log Out'));
      await tester.pumpAndSettle();
      expect(called, isTrue);
    });

    testWidgets('18. onSignIn callback fires when Switch Account tapped',
        (tester) async {
      var called = false;
      await tester.pumpWidget(
        _wrap(
          Profile(
            isLoggedIn: true,
            displayName: 'Jane Doe',
            user: _testUser(),
            onSignIn: () async {
              called = true;
            },
          ),
        ),
      );
      await tester.tap(find.text('Switch Account'));
      await tester.pumpAndSettle();
      expect(called, isTrue);
    });
  });

  group('Profile – logged-out state', () {
    testWidgets('19. shows Login button when not logged in', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const Profile(isLoggedIn: false, displayName: 'Guest'),
        ),
      );
      expect(find.text('Login'), findsOneWidget);
    });

    testWidgets('20. does not show Switch Account when not logged in',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          const Profile(isLoggedIn: false, displayName: 'Guest'),
        ),
      );
      expect(find.text('Switch Account'), findsNothing);
    });

    testWidgets('21. does not show Log Out when not logged in',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          const Profile(isLoggedIn: false, displayName: 'Guest'),
        ),
      );
      expect(find.text('Log Out'), findsNothing);
    });

    testWidgets('22. does not show Edit Profile when not logged in',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          const Profile(isLoggedIn: false, displayName: 'Guest'),
        ),
      );
      expect(find.text('Edit Profile'), findsNothing);
    });

    testWidgets('23. shows sign-in prompt when not logged in', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const Profile(isLoggedIn: false, displayName: 'Guest'),
        ),
      );
      expect(
        find.text('Sign in to access your profile'),
        findsOneWidget,
      );
    });

    testWidgets('24. shows Guest display name when not logged in',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          const Profile(isLoggedIn: false, displayName: 'Guest'),
        ),
      );
      expect(find.text('Guest'), findsOneWidget);
    });

    testWidgets('25. onSignIn callback fires when Login tapped',
        (tester) async {
      var called = false;
      await tester.pumpWidget(
        _wrap(
          Profile(
            isLoggedIn: false,
            displayName: 'Guest',
            onSignIn: () async {
              called = true;
            },
          ),
        ),
      );
      await tester.tap(find.text('Login'));
      await tester.pumpAndSettle();
      expect(called, isTrue);
    });
  });
}
