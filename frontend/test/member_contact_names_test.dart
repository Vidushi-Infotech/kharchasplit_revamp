import 'package:flutter_test/flutter_test.dart';
import 'package:kharchasplit/data/contacts/contact_name_resolver.dart';
import 'package:kharchasplit/models/user_model.dart';
import 'package:kharchasplit/modules/groups/state/member_contact_names.dart';

UserModel _user(String id, String name, String phone) => UserModel(
  id: id,
  name: name,
  email: '',
  phone: phone,
  createdAt: DateTime(2026),
);

void main() {
  final contacts = {
    normalizePhoneKey('+91 98765 43210'): 'Ashish Gym',
    normalizePhoneKey('+91 91234 56789'): 'Kp College',
  };

  test('a member with no name gets the name saved in contacts', () {
    final out = fillNamesFromContacts([
      _user('a', '', '+919876543210'),
      _user('b', '  ', '+919123456789'),
    ], contacts);
    expect(out.map((m) => m.name), ['Ashish Gym', 'Kp College']);
  });

  test('a phone number as the name is replaced too', () {
    final out = fillNamesFromContacts([
      _user('a', '+91 98765 43210', '+919876543210'),
    ], contacts);
    expect(out.single.name, 'Ashish Gym');
  });

  test("the member's own name wins once they set it", () {
    final out = fillNamesFromContacts([
      _user('a', 'Ashish Patil', '+919876543210'),
    ], contacts);
    expect(out.single.name, 'Ashish Patil');
  });

  test('no contact match or no contacts: left as is', () {
    final m = _user('a', '', '+919999999999');
    expect(fillNamesFromContacts([m], contacts).single.name, '');
    final same = [_user('b', '', '+919876543210')];
    expect(identical(fillNamesFromContacts(same, const {}), same), isTrue);
  });
}
