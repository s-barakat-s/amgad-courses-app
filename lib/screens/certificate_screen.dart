import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_store.dart';
import '../utils/certificate_pdf.dart';

/// Certificate of completion for one course (Phase 5).
///
/// Unlock rule (QUESTIONS.md Q6): all AVAILABLE lessons complete — it does
/// not wait for the course's final lesson number. The name is typed by hand
/// (no accounts in V1) and the issue date is today's Hijri date.
class CertificateScreen extends StatefulWidget {
  final AppStore store;
  final Course course;

  const CertificateScreen({super.key, required this.store, required this.course});

  @override
  State<CertificateScreen> createState() => _CertificateScreenState();
}

class _CertificateScreenState extends State<CertificateScreen> {
  AppStore get store => widget.store;
  Course get course => widget.course;

  late final TextEditingController _nameController;
  bool _exporting = false;
  bool _editingName = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: store.certificateName);
    _editingName = store.certificateName.isEmpty;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _saveName() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اكتب اسمك أولًا ليظهر على الشهادة')),
      );
      return;
    }
    await store.setCertificateName(name);
    setState(() => _editingName = false);
  }

  Future<void> _shareCertificate() async {
    if (store.certificateName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اكتب اسمك أولًا ليظهر على الشهادة')),
      );
      return;
    }
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      await exportCertificatePdf(
        courseId: course.id,
        courseTitle: course.title,
        studentName: store.certificateName,
        issueDateLabel: store.todayHijri.label,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذّر إنشاء الشهادة — حاول مجددًا')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = store.certificateStatus(course);
    final name = store.certificateName;

    return Scaffold(
      appBar: AppBar(title: const Text('شهادة الدورة')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (!status.unlocked) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.lock_outline, color: theme.colorScheme.primary),
                        const SizedBox(width: 8),
                        Text(
                          'الشهادة مقفولة',
                          style: theme.textTheme.titleMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'تُفتح الشهادة تلقائيًا بعد إتمام جميع الدروس المتاحة '
                      'في الدورة.',
                    ),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: status.total == 0
                          ? 0.0
                          : status.done / status.total,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      status.total == 0
                          ? 'لا توجد دروس متاحة بعد في هذه الدورة.'
                          : 'أنجزت ${status.done} من ${status.total} درسًا '
                              'متاحًا — بقي ${status.remaining}.',
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            // The certificate itself, mirroring the site's wording.
            Card(
              color: theme.colorScheme.primaryContainer,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: theme.colorScheme.primary,
                  width: 2,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 28,
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.workspace_premium_outlined,
                      size: 56,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'شهادة إتمام',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('تُمنح هذه الشهادة إلى'),
                    const SizedBox(height: 4),
                    if (_editingName) ...[
                      TextField(
                        controller: _nameController,
                        textAlign: TextAlign.center,
                        decoration: const InputDecoration(
                          hintText: 'اكتب اسمك كما تريده على الشهادة',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed: _saveName,
                        child: const Text('حفظ الاسم'),
                      ),
                    ] else ...[
                      Text(
                        name,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('تعديل الاسم'),
                        onPressed: () => setState(() => _editingName = true),
                      ),
                    ],
                    const SizedBox(height: 8),
                    const Text('لإتمامه دورة'),
                    const SizedBox(height: 4),
                    Text(
                      course.title,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'نسأل الله أن ينفع بها وأن يبارك في علمه وعمله',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('أمجد سمير'),
                        Text('صدرت في ${store.todayHijri.label}'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              icon: _exporting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.share_outlined),
              label: const Text('مشاركة الشهادة PDF'),
              onPressed: _exporting ? null : _shareCertificate,
            ),
          ],
        ],
      ),
    );
  }
}
