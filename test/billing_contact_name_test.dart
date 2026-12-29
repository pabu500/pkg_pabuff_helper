import 'package:buff_helper/pag_helper/def_helper/dh_pag_tenant.dart';
import 'package:buff_helper/xt_ui/util/xt_util_InputFieldValidator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final requiredContact = getTenantValidator('billing_contact_name');
  final optionalContact =
      getTenantValidator('billing_contact_name', isValueRequired: false);

  test('billing contacts accept a name with an email in parentheses', () {
    for (final name in [
      'Jane Aw (jane.aw@example.com)',
      'Jane Aw (jane_aw2+ap@example-co.com)',
      'Anne-Marie / Lee (Accounts)',
    ]) {
      expect(validateBillingContactName(name), isNull, reason: name);
      expect(requiredContact(name), isNull, reason: name);
      expect(optionalContact(name), isNull, reason: name);
    }
  });

  test('only optional billing contacts can be empty', () {
    expect(requiredContact(''), isNotNull);
    expect(optionalContact(''), isNull);
    for (final value in ['   ', '1234', '@.()', 'Jane <Aw>']) {
      expect(optionalContact(value), isNotNull, reason: value);
    }
  });
}
