import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rafeg/core/data/request/bookings/booking_request.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/shared/submit_cubit.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/view/shared/widgets/dash_form.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

/// The booking settings (guide section 11, step 1; GET `BusinessMember`, PUT
/// `EditProfile`):
/// slot interval, minimum notice, how far ahead, auto-confirm and its
/// timeout, several services in one booking. Every field is required, so the
/// whole set is always sent. Not in Figma.
///
/// The form starts from `GET business/booking-settings` when its `data`
/// carries the request's own field names (UNCONFIRMED: no sample yet);
/// otherwise it starts empty (no app-made defaults; the backend has them).
/// TODO: confirm the GET shape from a real sample.
class BookingSettingsPage extends StatelessWidget {
  const BookingSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SubmitCubit(),
      child: const SubmitListener(
        successKey: 'provider.booking_settings.saved',
        child: _BookingSettingsView(),
      ),
    );
  }
}

class _BookingSettingsView extends StatefulWidget {
  const _BookingSettingsView();

  @override
  State<_BookingSettingsView> createState() => _BookingSettingsViewState();
}

class _BookingSettingsViewState extends State<_BookingSettingsView> {
  final _interval = TextEditingController();
  final _notice = TextEditingController();
  final _advance = TextEditingController();
  final _timeout = TextEditingController();
  bool _autoConfirm = false;
  bool _multiple = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await UserCaseState().bookingsUseCase.settings();
    final data = result.data;
    if (!mounted || !result.isSuccess || data is! Map) return;
    void text(TextEditingController controller, String key) {
      final value = data[key];
      if (value is num) controller.text = '${value.toInt()}';
    }

    setState(() {
      text(_interval, 'slotIntervalMinutes');
      text(_notice, 'minNoticeMinutes');
      text(_advance, 'maxAdvanceDays');
      text(_timeout, 'confirmationTimeoutMinutes');
      if (data['autoConfirm'] is bool) _autoConfirm = data['autoConfirm'];
      if (data['allowMultipleServices'] is bool) {
        _multiple = data['allowMultipleServices'];
      }
    });
  }

  @override
  void dispose() {
    for (final controller in [_interval, _notice, _advance, _timeout]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _save() {
    FocusScope.of(context).unfocus();
    // Empty fields go as 0; the backend's 400 messages explain the ranges.
    final request = BookingSettingsRequest(
      slotIntervalMinutes: int.tryParse(_interval.text) ?? 0,
      minNoticeMinutes: int.tryParse(_notice.text) ?? 0,
      maxAdvanceDays: int.tryParse(_advance.text) ?? 0,
      autoConfirm: _autoConfirm,
      confirmationTimeoutMinutes: int.tryParse(_timeout.text) ?? 0,
      allowMultipleServices: _multiple,
    );
    context.read<SubmitCubit>().run(
      () => UserCaseState().bookingsUseCase.saveSettings(request),
    );
  }

  Widget _number(String key, TextEditingController controller, String unit) {
    return DashField(
      large: true,
      label: 'provider.booking_settings.$key'.tr(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DashTextInput(
            controller: controller,
            hint: '0',
            suffix: unit.tr(),
            mutedSuffix: true,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(5),
            ],
          ),
          const SizedBox(height: 4),
          _Note('provider.booking_settings.${key}_note'.tr()),
        ],
      ),
    );
  }

  Widget _switch(String key, bool value, ValueChanged<bool> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DashSwitchRow(
          large: true,
          label: 'provider.booking_settings.$key'.tr(),
          activeLabel: '',
          inactiveLabel: '',
          value: value,
          onChanged: onChanged,
        ),
        const SizedBox(height: 4),
        _Note('provider.booking_settings.${key}_note'.tr()),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 20);
    const minutes = 'provider.booking_settings.minutes';
    return DashPage(
      title: 'provider.booking_settings.title'.tr(),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        child: StaggeredColumn(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          offsetY: 16,
          children: [
            _number('interval', _interval, minutes),
            gap,
            _number('notice', _notice, minutes),
            gap,
            _number('advance', _advance, 'provider.booking_settings.days'),
            gap,
            _switch(
              'auto_confirm',
              _autoConfirm,
              (value) => setState(() => _autoConfirm = value),
            ),
            gap,
            _number('timeout', _timeout, minutes),
            gap,
            _switch(
              'multiple',
              _multiple,
              (value) => setState(() => _multiple = value),
            ),
            gap,
            DashFormActions(
              saveLabel: 'provider.booking_settings.save'.tr(),
              onSave: _save,
            ),
          ],
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  final String text;

  const _Note(this.text);

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppTextStyles.cairo(
      11,
      weight: FontWeight.w600,
      color: AppColors.muted,
      lineHeight: 18,
    ),
  );
}
