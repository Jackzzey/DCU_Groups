import 'package:dcu_groups/components/user_list_item.dart';
import 'package:dcu_groups/flows/group_setup/group_notifier.dart';
import 'package:dcu_groups/services/db/models/models_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Membership _member({
  String userId = 'u1',
  String displayName = 'Test User',
  String role = 'Member',
}) {
  return Membership(userId: userId, userDisplayName: displayName, role: role);
}

Membership _leader({
  String userId = 'lead-1',
  String displayName = 'Leader User',
}) {
  return Membership(userId: userId, userDisplayName: displayName, role: 'Leader');
}

Widget _wrap(Widget child) {
  return MaterialApp(home: Scaffold(body: child));
}

void main() {
  group('UserListItem', () {
    testWidgets('1. displays member display name', (tester) async {
      await tester.pumpWidget(
        _wrap(UserListItem(member: _member(displayName: 'Alice Smith'))),
      );
      expect(find.text('Alice Smith'), findsOneWidget);
    });

    testWidgets('2. displays member role as subtitle', (tester) async {
      await tester.pumpWidget(
        _wrap(UserListItem(member: _member(role: 'Member'))),
      );
      expect(find.text('Member'), findsOneWidget);
    });

    testWidgets('3. displays star icon for leader with notifier', (tester) async {
      final notifier = GroupNotifier(Group(name: 'Test Group'));
      await tester.pumpWidget(
        _wrap(UserListItem(member: _leader(), notifier: notifier)),
      );
      expect(find.byIcon(Icons.star), findsOneWidget);
      notifier.dispose();
    });

    testWidgets('4. displays remove button for non-leader', (tester) async {
      await tester.pumpWidget(
        _wrap(UserListItem(member: _member())),
      );
      expect(find.byIcon(Icons.remove_circle_outline), findsOneWidget);
    });

    testWidgets('5. displays correct initials for two-word name', (tester) async {
      await tester.pumpWidget(
        _wrap(UserListItem(member: _member(displayName: 'Jane Doe'))),
      );
      expect(find.text('JD'), findsOneWidget);
    });

    testWidgets('6. displays correct initial for single-word name', (tester) async {
      await tester.pumpWidget(
        _wrap(UserListItem(member: _member(displayName: 'Alice'))),
      );
      expect(find.text('A'), findsOneWidget);
    });

    testWidgets('7. displays question mark for empty display name', (tester) async {
      await tester.pumpWidget(
        _wrap(UserListItem(member: _member(displayName: ''))),
      );
      expect(find.text('?'), findsOneWidget);
    });

    testWidgets('8. does not display star icon for non-leader with notifier', (tester) async {
      final notifier = GroupNotifier(Group(name: 'Test Group'));
      await tester.pumpWidget(
        _wrap(UserListItem(member: _member(role: 'Member'), notifier: notifier)),
      );
      expect(find.byIcon(Icons.star), findsNothing);
      notifier.dispose();
    });

    testWidgets('9. displays remove button for leader when notifier is null', (tester) async {
      await tester.pumpWidget(
        _wrap(UserListItem(member: _leader())),
      );
      expect(find.byIcon(Icons.remove_circle_outline), findsOneWidget);
    });

    testWidgets('10. displays CircleAvatar with initials', (tester) async {
      await tester.pumpWidget(
        _wrap(UserListItem(member: _member(displayName: 'Bob Green'))),
      );
      expect(find.byType(CircleAvatar), findsOneWidget);
      expect(find.text('BG'), findsOneWidget);
    });

    testWidgets('11. renders as a ListTile', (tester) async {
      await tester.pumpWidget(
        _wrap(UserListItem(member: _member())),
      );
      expect(find.byType(ListTile), findsOneWidget);
    });

    testWidgets('12. tapping remove button shows confirmation dialog', (tester) async {
      final notifier = GroupNotifier(Group(name: 'Test Group'));
      await tester.pumpWidget(
        _wrap(UserListItem(member: _member(role: 'Member'), notifier: notifier)),
      );
      await tester.tap(find.byIcon(Icons.remove_circle_outline));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      notifier.dispose();
    });

    testWidgets('13. multiple members render correctly', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Column(
            children: [
              UserListItem(member: _member(userId: 'u1', displayName: 'Alice')),
              UserListItem(member: _member(userId: 'u2', displayName: 'Bob')),
            ],
          ),
        ),
      );
      expect(find.text('Alice'), findsOneWidget);
      expect(find.text('Bob'), findsOneWidget);
    });

    testWidgets('14. initials are uppercase', (tester) async {
      await tester.pumpWidget(
        _wrap(UserListItem(member: _member(displayName: 'john smith'))),
      );
      expect(find.text('JS'), findsOneWidget);
    });
  });
}
