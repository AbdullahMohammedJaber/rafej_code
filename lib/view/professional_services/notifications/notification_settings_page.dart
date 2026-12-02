import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rafeg/core/data/response/notifications/notification_preference.dart';
import 'package:rafeg/managment/notifications/notification_settings_cubit.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/message_flash.dart';
import 'package:rafeg/view/shared/widgets/dash_card.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

/// `GET / PUT notifications/preferences`: the events that concern the user,
/// each with a switch per channel. Mandatory events show their switches
/// locked. Not in Figma: built from the dashboard's cards and switches.
class NotificationSettingsPage extends StatelessWidget {
  const NotificationSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => NotificationSettingsCubit(),
      child: DashPage(
        title: 'dashboard.more.notification_settings'.tr(),
        body: BlocBuilder<NotificationSettingsCubit, NotificationSettingsState>(
          builder: (context, state) {
            final cubit = context.read<NotificationSettingsCubit>();
            return AppStateSwitcher(
              child: switch (state.status) {
                PreferencesStatus.loading => const Center(
                  key: ValueKey('loading'),
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
                PreferencesStatus.failed => Center(
                  key: const ValueKey('failed'),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          state.message,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.cairo(
                            12.88,
                            color: AppColors.muted,
                          ),
                        ),
                        TextButton(
                          onPressed: cubit.load,
                          child: Text(
                            'general.retry'.tr(),
                            style: AppTextStyles.cairo(
                              12.88,
                              weight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                PreferencesStatus.loaded => ListView.separated(
                  key: const ValueKey('list'),
                  padding: const EdgeInsets.fromLTRB(14.72, 14.72, 14.72, 24),
                  itemCount: state.items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 7.36),
                  itemBuilder:
                      (context, index) => FadeSlideIn.staggered(
                        index: index,
                        offsetY: 16,
                        child: _PreferenceCard(
                          preference: state.items[index],
                          onChanged: (channel, value) async {
                            final result = await cubit.toggle(
                              state.items[index],
                              channel,
                              value,
                            );
                            if (result != null) {
                              showMessage(result.$1, value: result.$2);
                            }
                          },
                        ),
                      ),
                ),
              },
            );
          },
        ),
      ),
    );
  }
}

class _PreferenceCard extends StatelessWidget {
  final NotificationPreference preference;
  final void Function(String channel, bool value) onChanged;

  const _PreferenceCard({required this.preference, required this.onChanged});

  /// `InApp` → `داخل التطبيق`; an unknown channel shows its backend name.
  static String _channelLabel(String channel) {
    final key = 'dashboard.notifications.channels.$channel';
    final label = key.tr();
    return label == key ? channel : label;
  }

  @override
  Widget build(BuildContext context) {
    final arabic = context.locale.languageCode == 'ar';
    final locked = preference.isMandatory;

    return DashCard(
      padding: const EdgeInsets.all(11.04),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  preference.description(arabic),
                  style: AppTextStyles.cairo(
                    12.88,
                    weight: FontWeight.w700,
                    lineHeight: 18.4,
                  ),
                ),
              ),
              if (locked)
                Text(
                  'dashboard.notifications.mandatory'.tr(),
                  style: AppTextStyles.cairo(
                    9.2,
                    weight: FontWeight.w600,
                    color: AppColors.hint,
                    lineHeight: 13.8,
                  ),
                ),
            ],
          ),
          for (final channel in preference.channels)
            Row(
              children: [
                Expanded(
                  child: Text(
                    _channelLabel(channel.channel),
                    style: AppTextStyles.cairo(
                      11.04,
                      color: AppColors.muted,
                      lineHeight: 15.2,
                    ),
                  ),
                ),
                SizedBox(
                  width: 44,
                  height: 32,
                  child: FittedBox(
                    child: CupertinoSwitch(
                      value: channel.isEnabled,
                      activeTrackColor: AppColors.primary,
                      onChanged:
                          locked
                              ? null
                              : (value) => onChanged(channel.channel, value),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
