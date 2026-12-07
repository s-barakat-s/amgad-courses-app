import 'package:flutter/material.dart';

import '../state/app_store.dart';

/// Settings placeholder: app info, notification note, and local data reset.
class SettingsScreen extends StatelessWidget {
  final AppStore store;

  const SettingsScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(
        children: [
          const ListTile(
            leading: Icon(Icons.notifications_outlined),
            title: Text('تنبيه الدرس الجديد ودرس اليوم'),
            subtitle: Text('قريبًا'),
            trailing: Switch(value: false, onChanged: null),
          ),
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
              applicationName: 'دورات أمجد سمير',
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
