import 'package:flutter_test/flutter_test.dart';
import 'package:dcu_groups/services/router/redirect.dart';
import 'test_data.dart';

void main() {
  group('appRedirect Tests', () {
    final List<dynamic> cases = test_data["appRedirect"] ?? [];

    if (cases.isEmpty) {
      test('No test cases found', () {
        fail('Missing or empty appRedirect test data');
      });
      return;
    }

    for (final c in cases) {
      final name = c["name"]?.toString() ?? "Unnamed case";
      final location = c["location"]?.toString() ?? "/";
      final hasFirebase = c["firebase"] as bool? ?? false;
      final hasServer = c["server"] as bool? ?? false;
      final expected = c["expected"] as String?;

      test('Case: $name', () async {
        final result = await appRedirect(
          location: location,
          hasFirebaseAuth: hasFirebase,
          hasServerUser: hasServer,
        );

        expect(result, expected, reason: 'Failed on case: $name');
      });
    }
  });
}
