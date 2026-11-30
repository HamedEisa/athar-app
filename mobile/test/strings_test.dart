import 'package:flutter_test/flutter_test.dart';
import 'package:athar/core/strings.dart';
import 'package:athar/core/api.dart';
import 'package:athar/core/session.dart';

void main() {
  test('every listing label is free and Arabic', () {
    expect(freeLabel, contains('0'));
    expect(conditions.length, 4);
  });
  test('api errors map to Arabic', () {
    expect(ApiError(403, '').arabic, isNotEmpty);
    expect(ApiError(409, '').arabic, contains('لا يمكن'));
  });
  test('session errors map to Arabic', () {
    expect(SessionError(0, 'offline').arabic, isNotEmpty);
    expect(SessionError(400, 'Invalid login credentials').arabic, contains('غلط'));
    expect(SessionError(422, 'User already registered').arabic, contains('مسجل'));
  });
}
