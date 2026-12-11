import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/contacts/contact_name_resolver.dart';
import '../../../data/contacts/device_contacts_provider.dart';
import '../../../models/user_model.dart';

/// Whether a member has no name of their own to show (blank, or only a
/// phone number) — someone invited who hasn't finished signing up.
bool needsContactName(UserModel m) =>
    m.name.trim().isEmpty || looksLikePhone(m.name);

/// [members] with each nameless one named as saved in this phone's
/// contacts. A member's own name always wins, so once they set it on
/// signup the group shows that instead. Members with no contact match are
/// left as they are.
List<UserModel> fillNamesFromContacts(
  List<UserModel> members,
  Map<String, String> contactNameByPhone,
) {
  if (contactNameByPhone.isEmpty) return members;
  return [
    for (final m in members)
      if (needsContactName(m) && m.phone.isNotEmpty)
        switch (contactNameByPhone[normalizePhoneKey(m.phone)]) {
          final String n when n.trim().isNotEmpty => m.copyWith(name: n),
          _ => m,
        }
      else
        m,
  ];
}

/// [fillNamesFromContacts] with this device's contacts, read only when
/// some member needs it. No contacts (permission off, slow address book):
/// the members as they came.
Future<List<UserModel>> withContactNames(
  Ref ref,
  List<UserModel> members,
) async {
  if (!members.any(needsContactName)) return members;
  try {
    await ref
        .read(deviceContactsProvider.future)
        .timeout(const Duration(seconds: 3));
  } catch (_) {
    return members;
  }
  return fillNamesFromContacts(members, ref.read(contactNameByPhoneProvider));
}
