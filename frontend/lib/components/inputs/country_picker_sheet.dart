import 'package:flutter/material.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';

import '../../core/phone/countries.dart';
import '../../core/phone/phone_numbers.dart';
import '../../core/services/haptic_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../web/adaptive_sheet.dart';

/// "Country" sheet for a phone number: the phone's own country and India
/// first, then every country A–Z, searchable by name, code or "+49".
Future<IsoCode?> showCountryPickerSheet(
  BuildContext context, {
  required bool isDark,
  required IsoCode selected,
}) {
  return showAdaptiveSheet<IsoCode>(
    context: context,
    size: AdaptiveSheetSize.medium,
    // Above the floating tab bar.
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: AppColors.background(isDark),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _CountryPickerBody(isDark: isDark, selected: selected),
  );
}

class _CountryPickerBody extends StatefulWidget {
  const _CountryPickerBody({required this.isDark, required this.selected});

  final bool isDark;
  final IsoCode selected;

  @override
  State<_CountryPickerBody> createState() => _CountryPickerBodyState();
}

class _CountryPickerBodyState extends State<_CountryPickerBody> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Country> get _items {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) {
      final top = {
        widget.selected.name,
        ?PhoneNumbers.deviceCountry?.name,
        PhoneNumbers.fallback.name,
      };
      return [
        for (final iso in top) countries.firstWhere((c) => c.iso == iso),
        ...countries.where((c) => !top.contains(c.iso)),
      ];
    }
    final digits = q.replaceAll(RegExp(r'\D'), '');
    return countries.where((c) {
      if (c.name.toLowerCase().contains(q) || c.iso.toLowerCase() == q) {
        return true;
      }
      if (digits.isEmpty) return false;
      final iso = PhoneNumbers.isoFor(c.iso);
      return iso != null && PhoneNumbers.dialCode(iso) == '+$digits';
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final items = _items;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider(isDark),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: TextField(
                  controller: _search,
                  autofocus: false,
                  textInputAction: TextInputAction.search,
                  autocorrect: false,
                  onChanged: (v) => setState(() => _query = v),
                  style: AppTextStyles.body1(isDark),
                  decoration: InputDecoration(
                    hintText: 'Search country or code',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: AppColors.cardBg(isDark),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(bottom: 16),
                  itemCount: items.length,
                  itemBuilder: (context, i) => _row(context, items[i]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, Country c) {
    final isDark = widget.isDark;
    final iso = PhoneNumbers.isoFor(c.iso)!;
    final isSelected = iso == widget.selected;
    return ListTile(
      selected: isSelected,
      onTap: () {
        HapticService.instance.selection();
        Navigator.of(context).pop(iso);
      },
      leading: Text(c.flag, style: const TextStyle(fontSize: 22)),
      title: Text(c.name, style: AppTextStyles.body1(isDark)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            PhoneNumbers.dialCode(iso),
            style: AppTextStyles.body1(isDark).copyWith(
              color: AppColors.textSecondary(isDark),
              fontWeight: FontWeight.w600,
            ),
          ),
          if (isSelected) ...[
            const SizedBox(width: 8),
            const Icon(Icons.check_rounded, color: AppColors.tealDark),
          ],
        ],
      ),
    );
  }
}
