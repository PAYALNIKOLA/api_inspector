import 'package:flutter_test/flutter_test.dart';
import 'package:api_inspector/api_inspector.dart';

void main() {
  group('DataSanitizer', () {
    late DataSanitizer sanitizer;

    setUp(() {
      sanitizer = DataSanitizer(const InspectorConfig());
    });

    test('redacts sensitive nested map values', () {
      final result =
          sanitizer.sanitize(<String, dynamic>{
                'username': 'demo',
                'password': 'secret123',
                'profile': <String, dynamic>{'access_token': 'abc'},
              })
              as Map<String, dynamic>;

      expect(result['username'], 'demo');
      expect(result['password'], '***REDACTED***');
      expect(
        (result['profile'] as Map<String, dynamic>)['access_token'],
        '***REDACTED***',
      );
    });

    test('redacts authorization headers', () {
      final result = sanitizer.sanitizeHeaders(<String, dynamic>{
        'Authorization': 'Bearer secret',
        'Accept': 'application/json',
      });
      expect(result['Authorization'], '***REDACTED***');
      expect(result['Accept'], 'application/json');
    });

    test('truncates long strings', () {
      final limited = DataSanitizer(const InspectorConfig(maxBodyLength: 8));
      final result = limited.sanitize('0123456789') as String;
      expect(result, startsWith('01234567'));
      expect(result, contains('[truncated'));
    });
  });
}
