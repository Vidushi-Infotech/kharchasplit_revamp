import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';

import '../../../components/inputs/phone_number_field.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/phone/phone_numbers.dart';
import '../../../core/responsive/breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../auth/state/auth_provider.dart';
import '../../groups/widgets/contacts_picker_sheet.dart';
import '../state/add_friend_provider.dart';
import 'add_friend_result.dart';

/// Opens the "Add friend" sheet (Friends tab app bar / web header / empty
/// state). On success it closes and opens the friend's detail page.
Future<void> showAddFriendSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    // Root navigator: from a tab screen the shell's floating bottom bar
    // would otherwise cover the bottom of the sheet.
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    // A full-width sheet on a 1920px window reads as a phone sheet.
    constraints: context.widthTier.isWebTier
        ? const BoxConstraints(maxWidth: 560)
        : null,
    builder: (_) => const AddFriendSheet(),
  );
}

class AddFriendSheet extends ConsumerStatefulWidget {
  const AddFriendSheet({super.key});

  @override
  ConsumerState<AddFriendSheet> createState() => _AddFriendSheetState();
}

class _AddFriendSheetState extends ConsumerState<AddFriendSheet> {
  final _phoneController = TextEditingController();
  final _phoneFocus = FocusNode();
  IsoCode _country = PhoneNumbers.home;

  // Local UI hint only — shown when several contacts were picked.
  String? _pickHint;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _phoneFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _phoneFocus.dispose();
    super.dispose();
  }

  void _find() {
    setState(() => _pickHint = null);
    ref
        .read(addFriendControllerProvider.notifier)
        .lookup(_phoneController.text, _country);
  }

  Future<void> _pickContact() async {
    final selfPhone = ref.read(authProvider).user?.phone ?? '';
    final picked = await showContactsPicker(
      context,
      registeredCtaLabel: 'Select',
      unregisteredCtaLabel: 'Select',
      selfPhones: selfPhone.isEmpty ? const [] : [selfPhone],
    );
    if (!mounted || picked.isEmpty) return;
    if (picked.length > 1) {
      setState(() => _pickHint = AppStrings.pickOnePerson);
      return;
    }
    final phones = picked.first.phones;
    if (phones.isEmpty) return;
    // A contact is in the user's own country unless saved with a code.
    final p = PhoneNumbers.parse(phones.first.number, PhoneNumbers.home);
    if (p == null) return;
    setState(() => _country = p.isoCode);
    _phoneController.text = p.nsn;
    _find();
  }

  Future<void> _add() async {
    final router = GoRouter.of(context);
    final navigator = Navigator.of(context);
    final id = await ref.read(addFriendControllerProvider.notifier).add();
    if (id == null || !mounted) return;
    navigator.pop();
    router.push('/home/friends/$id');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final state = ref.watch(addFriendControllerProvider);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(AppStrings.addFriend, style: AppTextStyles.headline3(isDark)),
            const SizedBox(height: 4),
            Text(
              AppStrings.addFriendHint,
              style: AppTextStyles.body2(
                isDark,
              ).copyWith(color: AppColors.textSecondary(isDark)),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: AbsorbPointer(
                    absorbing: state.busy,
                    child: PhoneNumberField(
                      controller: _phoneController,
                      focusNode: _phoneFocus,
                      country: _country,
                      onCountryChanged: (c) {
                        setState(() => _country = c);
                        ref.read(addFriendControllerProvider.notifier).reset();
                      },
                      isDark: isDark,
                      textInputAction: TextInputAction.search,
                      onChanged: (_) {
                        if (state.status != AddFriendStatus.idle) {
                          ref
                              .read(addFriendControllerProvider.notifier)
                              .reset();
                        }
                      },
                      onSubmitted: (_) => _find(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Semantics(
                  button: true,
                  label: 'Find by phone number',
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.brand,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(72, 54),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: state.busy ? null : _find,
                    child: const Text(AppStrings.findFriend),
                  ),
                ),
              ],
            ),
            // Device contacts aren't available in the browser.
            if (!kIsWeb) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: state.busy ? null : _pickContact,
                  icon: const Icon(Icons.contacts_outlined, size: 18),
                  label: const Text(AppStrings.pickFromContacts),
                ),
              ),
            ],
            if (_pickHint != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  _pickHint!,
                  style: AppTextStyles.caption(
                    isDark,
                  ).copyWith(color: AppColors.warning),
                ),
              ),
            const SizedBox(height: 12),
            AddFriendResult(state: state, onAdd: _add),
          ],
        ),
      ),
    );
  }
}
