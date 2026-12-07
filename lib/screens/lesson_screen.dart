import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../models/models.dart';
import '../state/app_store.dart';
import '../utils/notes_pdf.dart';
import '../utils/time_format.dart';
import 'pdf_screen.dart';

/// Lesson page: click-to-play official YouTube embed (WebView), resume,
/// completion toggle, PDF links, Telegram + audio links, and timestamped
/// notes.
///
/// Telegram: the per-lesson Telegram links are not published on the site
/// yet, so the button opens the Sheikh's channel (t.me/amgadsamir) until
/// per-lesson links are supplied (see QUESTIONS.md).
/// Audio: per-lesson Apple Podcasts / Spotify / SoundCloud links are not
/// captured yet — the buttons are disabled with «قريبًا» (see QUESTIONS.md).
///
/// The player is a facade until tapped — nothing loads (and no view counts)
/// before the student presses play, exactly like the site's modal player.
/// While playing, the YouTube IFrame API reports the current second through
/// a JS bridge (best effort); notes default to that second.
class LessonScreen extends StatefulWidget {
  final AppStore store;
  final Course course;
  final Lesson lesson;

  const LessonScreen({
    super.key,
    required this.store,
    required this.course,
    required this.lesson,
  });

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  WebViewController? _controller;
  bool _started = false;
  bool _exporting = false;
  int _currentSecond = 0;
  int _lastSavedSecond = -1;
  final TextEditingController _noteController = TextEditingController();

  AppStore get store => widget.store;
  Lesson get lesson => widget.lesson;

  @override
  void initState() {
    super.initState();
    _currentSecond = store.progressOf(lesson.id).lastPositionSeconds;
    _lastSavedSecond = _currentSecond;
  }

  @override
  void dispose() {
    if (_currentSecond > 0) {
      store.savePosition(lesson.id, _currentSecond);
    }
    _noteController.dispose();
    super.dispose();
  }

  void _startPlayback() {
    final videoId = lesson.youtubeId;
    if (videoId == null) return;
    final startAt = store.progressOf(lesson.id).lastPositionSeconds;
    final html = _embedHtml
        .replaceAll('%%VIDEO_ID%%', videoId)
        .replaceAll('%%START%%', '$startAt');
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'PlayerBridge',
        onMessageReceived: (message) {
          try {
            final data = jsonDecode(message.message) as Map<String, dynamic>;
            final t = (data['t'] as num?)?.toInt();
            if (t != null && mounted) {
              setState(() => _currentSecond = t);
              if ((t - _lastSavedSecond).abs() >= 5) {
                _lastSavedSecond = t;
                store.savePosition(lesson.id, t);
              }
            }
          } catch (_) {
            // Best effort only; manual note timestamps still work.
          }
        },
      )
      ..loadHtmlString(html, baseUrl: 'https://www.youtube.com');
    setState(() {
      _controller = controller;
      _started = true;
    });
  }

  Future<void> _addNote() async {
    final text = _noteController.text.trim();
    if (text.isEmpty) return;
    await store.addNote(
      courseId: widget.course.id,
      lessonId: lesson.id,
      second: _currentSecond,
      text: text,
    );
    _noteController.clear();
  }

  Future<void> _exportNotes() async {
    final notes = store.notesForLesson(lesson.id);
    if (notes.isEmpty || _exporting) return;
    setState(() => _exporting = true);
    try {
      await exportLessonNotesPdf(
        courseTitle: widget.course.title,
        lessonTitle: lesson.displayTitle,
        lessonId: lesson.id,
        notes: notes,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذّر إنشاء ملف PDF — حاول مجددًا')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _openTelegram() async {
    final uri = Uri.parse('https://t.me/amgadsamir');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = store.progressOf(lesson.id);
    final notes = store.notesForLesson(lesson.id);
    final videoId = lesson.youtubeId;

    return Scaffold(
      appBar: AppBar(title: Text(lesson.displayTitle)),
      body: ListView(
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: _started && _controller != null
                ? WebViewWidget(controller: _controller!)
                : Container(
                    color: Colors.black,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (videoId != null)
                          Image.network(
                            'https://i.ytimg.com/vi/$videoId/hqdefault.jpg',
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                const SizedBox.shrink(),
                          ),
                        Center(
                          child: IconButton.filled(
                            iconSize: 56,
                            onPressed: videoId == null ? null : _startPlayback,
                            icon: const Icon(Icons.play_arrow),
                          ),
                        ),
                        Positioned(
                          bottom: 8,
                          right: 12,
                          child: Text(
                            progress.lastPositionSeconds > 0
                                ? 'استئناف من ${formatPosition(progress.lastPositionSeconds)}'
                                : 'اضغط للتشغيل على يوتيوب',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(lesson.displayTitle, style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('أكملت هذا الدرس'),
                  value: progress.completed,
                  onChanged: (value) => store.setCompleted(lesson.id, value),
                ),
                if (lesson.summaryPdfUrl != null ||
                    lesson.mindmapPdfUrl != null)
                  Wrap(
                    spacing: 8,
                    children: [
                      if (lesson.summaryPdfUrl != null)
                        OutlinedButton.icon(
                          icon: const Icon(Icons.picture_as_pdf_outlined),
                          label: const Text('التلخيص'),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => PdfScreen(
                                url: lesson.summaryPdfUrl!,
                                title: 'تلخيص الدرس',
                              ),
                            ),
                          ),
                        ),
                      if (lesson.mindmapPdfUrl != null)
                        OutlinedButton.icon(
                          icon: const Icon(Icons.account_tree_outlined),
                          label: const Text('التشجير'),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => PdfScreen(
                                url: lesson.mindmapPdfUrl!,
                                title: 'تشجير الدرس',
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  icon: const Icon(Icons.send_outlined),
                  label: const Text('عرض على تيليجرام'),
                  onPressed: _openTelegram,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text('الاستماع الصوتي',
                        style: theme.textTheme.titleMedium),
                    const SizedBox(width: 8),
                    const Chip(label: Text('قريبًا')),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'روابط Apple Podcasts وSpotify وSoundCloud لكل درس '
                  'ستُضاف عند توفرها من الموقع.',
                ),
                const Divider(height: 32),
                Row(
                  children: [
                    Text('ملاحظاتي على الدرس',
                        style: theme.textTheme.titleMedium),
                    const Spacer(),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.picture_as_pdf_outlined),
                      label: Text(_exporting ? 'جارٍ الإنشاء…' : 'تصدير PDF'),
                      onPressed:
                          notes.isEmpty || _exporting ? null : _exportNotes,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _noteController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          hintText: 'اكتب ملاحظة عند هذه اللحظة من الدرس…',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      children: [
                        Chip(
                          avatar: const Icon(Icons.timer_outlined, size: 16),
                          label: Text(formatPosition(_currentSecond)),
                        ),
                        FilledButton(
                          onPressed: _addNote,
                          child: const Text('إضافة'),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (notes.isEmpty)
                  const Text('لا ملاحظات بعد — دوّن أول فائدة من الدرس.')
                else
                  for (final note in notes)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Chip(label: Text(formatPosition(note.second))),
                      title: Text(note.text),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => store.deleteNote(note.id),
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// YouTube IFrame API page. The official player only — no overlays, no
/// downloads, no background playback. Reports current time once per second.
const String _embedHtml = r'''
<!DOCTYPE html>
<html>
<head>
<meta name="viewport" content="width=device-width, initial-scale=1">
<style>
  html, body { margin:0; padding:0; background:#000; height:100%; }
  #player { width:100%; height:100%; }
</style>
</head>
<body>
<div id="player"></div>
<script src="https://www.youtube.com/iframe_api"></script>
<script>
  var player;
  function onYouTubeIframeAPIReady() {
    player = new YT.Player('player', {
      videoId: '%%VIDEO_ID%%',
      playerVars: { autoplay: 1, rel: 0, playsinline: 1, start: %%START%% },
      events: {
        onReady: function() {
          setInterval(function() {
            try {
              PlayerBridge.postMessage(
                JSON.stringify({ t: Math.floor(player.getCurrentTime()) }));
            } catch (e) {}
          }, 1000);
        }
      }
    });
  }
</script>
</body>
</html>
''';
