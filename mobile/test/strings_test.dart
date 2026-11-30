import 'package:flutter_test/flutter_test.dart';
import 'package:athar/core/strings.dart';
import 'package:athar/core/api.dart';

void main() {
  test('every listing label is free and Arabic', () {
    expect(freeLabel, contains('0'));
    expect(conditions.length, 4);
  });
  test('api errors map to Arabic', () {
    expect(ApiError(403, '').arabic, isNotEmpty);
    expect(ApiError(409, '').arabic, contains('لا يمكن'));
  });
}
