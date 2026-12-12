import 'package:enjogerere/utils/phone_layout.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Classic release ignores saved experimental layout without deleting it', () async {
    SharedPreferences.setMockInitialValues({PhoneLayouts.preferenceKey: 'posterFirst'});
    await PhoneLayouts.restore();
    expect(PhoneLayouts.selected.value, PhoneLayout.classic);
    expect(await PhoneLayouts.select(PhoneLayout.posterFirst), isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(PhoneLayouts.preferenceKey), 'posterFirst');
  });
  test('Classic remains selectable', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await PhoneLayouts.select(PhoneLayout.classic), isTrue);
    await PhoneLayouts.restore();
    expect(PhoneLayouts.posterFirst, isFalse);
  });
}
