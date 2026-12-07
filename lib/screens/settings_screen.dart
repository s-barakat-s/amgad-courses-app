import 'package:flutter/material.dart';

import '../services/notification_service.dart';
import '../state/app_store.dart';
import '../utils/time_format.dart';

/// Settings: appearance (Phase 5), daily reminders (Phase 4),
/// local-data note, app info, reset.
class SettingsScreen extends StatelessWidget {
  final AppStore store;

  const SettingsScreen({super.key, required this.store});

  static final _fontSizeLabels = {
    0.85: 'صغير',
    1.0: 'عادي',
    1.15: 'كبير',
    1.3: 'أكبر',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(
        children: [
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode_outlined),
            title: const Text('الوضع الليلي'),
            subtitle: const Text('مظهر داكن مريح للقراءة ليلًا'),
            value: store.darkMode,
            onChanged: (value) => store.setDarkMode(value),
          ),
          ListTile(
            leading: const Icon(Icons.text_fields_outlined),
            title: const Text('حجم الخط'),
            subtitle: Wrap(
              spacing: 8,
              children: [
                for (final scale in AppStore.textScaleOptions)
                  ChoiceChip(
                    label: Text(_fontSizeLabels[scale]!),
                    selected: store.textScale == scale,
                    onSelected: (_) => store.setTextScale(scale),
                  ),
              ],
            ),
          ),
          const Divider(),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_outlined),
            title: const Text('تذكير درس اليوم'),
            subtitle: Text(
              'إشعار يومي في '
              '${formatClockTime(store.dailyLessonReminderMinutes)} '
              'بدرس اليوم — الضغط عليه يفتح الدرس',
            ),
            value: store.dailyLessonReminderEnabled,
            onChanged: (value) async {
              await store.setDailyLessonReminder(enabled: value);
              var granted = true;
              if (value) {
                granted = await notificationService.requestPermission();
              }
              await notificationService.scheduleDailyReminders(store);
              if (!granted && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'لم يُمنح إذن الإشعارات — فعّله من إعدادات النظام '
                      'ليصلك التذكير',
                    ),
                  ),
                );
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.access_time_outlined),
            title: const Text('وقت التذكير'),
            subtitle: Text(
              formatClockTime(store.dailyLessonReminderMinutes),
            ),
            enabled: store.dailyLessonReminderEnabled,
            trailing: const Icon(Icons.edit_outlined),
            onTap: store.dailyLessonReminderEnabled
                ? () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay(
                        hour: store.dailyLessonReminderMinutes ~/ 60,
                        minute: store.dailyLessonReminderMinutes % 60,
                      ),
                    );
                    if (picked == null) return;
                    await store.setDailyLessonReminder(
                      minutesSinceMidnight: picked.hour * 60 + picked.minute,
                    );
                    await notificationService.scheduleDailyReminders(store);
                  }
                : null,
          ),
          SwitchListTile(
            secondary: const Icon(Icons.self_improvement_outlined),
            title: const Text('تذكير يومي بذكر'),
            subtitle: const Text(
              'كل يوم ٩ مساءً — ذكر قصير (اختياري، مغلق افتراضيًا)',
            ),
            value: store.dailyDhikrReminderEnabled,
            onChanged: (value) async {
              await store.setDailyDhikrReminder(value);
              if (value) {
                await notificationService.requestPermission();
              }
              await notificationService.scheduleDailyReminders(store);
            },
          ),
          const ListTile(
            leading: Icon(Icons.admin_panel_settings_outlined),
            title: Text('محتوى درس اليوم'),
            subtitle: Text(
              'يُختار حاليًا تلقائيًا من الدروس المتاحة؛ وسيتحكم فيه '
              'حساب الأدمن لاحقًا.',
            ),
          ),
          const Divider(),
          const ListTile(
            leading: Icon(Icons.cloud_off_outlined),
            title: Text('بياناتك على جهازك فقط'),
            subtitle: Text(
              'الملاحظات والتقدم محفوظة محليًا — لا حسابات ولا خوادم في '
              'هذه النسخة، بخلاف تقدم الموقع المرتبط بالحساب.',
            ),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('عن التطبيق'),
            subtitle: const Text('مكتبة دورات الشيخ أمجد سمير مع طبقة مذاكرة'),
            onTap: () => showAboutDialog(
              context: context,
              applicationName: 'أمجد سمير',
              applicationVersion: '1.0.0',
              children: const [
                Text(
                  'يعرض هذا التطبيق دورات الشيخ أمجد سمير بنفس تنظيم موقعه، '
                  'ويضيف ملاحظات مرتبطة بلحظات الدرس، واستئنافًا من حيث '
                  'توقفت، وتجميعًا لفوائدك في كل دورة.',
                ),
              ],
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.delete_forever_outlined),
            title: const Text('مسح بياناتي المحلية'),
            subtitle: const Text('يحذف الملاحظات والتقدم والدورة المثبتة'),
            onTap: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('مسح البيانات المحلية؟'),
                  content: const Text(
                    'سيتم حذف كل ملاحظاتك وتقدمك من هذا الجهاز نهائيًا.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('إلغاء'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text('مسح'),
                    ),
                  ],
                ),
              );
              if (confirmed == true) {
                await store.resetAll();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم مسح البيانات المحلية')),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }
}
