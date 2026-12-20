import 'dart:math';

import 'package:flutter/material.dart';

import '../data/learn_content.dart';
import '../logic/progression.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../logic/cosmetics.dart';
import '../widgets/common.dart';
import '../widgets/profile_avatar.dart';

/// Bereiche im Lernen-Tab, zu denen z. B. die Hilfe-Suche springen kann.
enum LearnSection { risk, lessons, glossary }

class LearnScreen extends StatefulWidget {
  /// Bereich, zu dem beim Öffnen gescrollt wird.
  final LearnSection? focus;
  const LearnScreen({super.key, this.focus});

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  final _keys = {for (final s in LearnSection.values) s: GlobalKey()};

  @override
  void initState() {
    super.initState();
    final f = widget.focus;
    if (f != null && f != LearnSection.risk) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = _keys[f]!.currentContext;
        if (c != null) Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = Theme.of(context);
    final risk = app.riskScore;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenTitle(
              app.tr('Lernen', 'Learn'),
              trailing: Label(app.tr('${app.readLessons.length} von ${lessons.length} Lektionen', '${app.readLessons.length} of ${lessons.length} lessons')),
            ),
            AppCard(
              key: _keys[LearnSection.risk],
              hero: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Label(app.tr('Dein Risikoprofil', 'Your risk profile')),
                  Text(
                    risk == null ? app.tr('Noch offen', 'Not set yet') : app.tr(riskNames[risk]!.$1, riskNames[risk]!.$2),
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (var i = 1; i <= 5; i++)
                        Expanded(
                          child: Padding(padding: const EdgeInsets.only(right: 4), child: Progress(risk != null && i <= risk ? 1 : 0, height: 8)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Label(
                    risk == null
                        ? app.tr('Finde in 4 Fragen heraus, welches Risiko zu dir passt.', 'Find out in 4 questions which risk level suits you.')
                        : '${app.tr(riskTexts[risk]!.$1, riskTexts[risk]!.$2)} ${app.tr('Allgemeine Info, keine persönliche Empfehlung.', 'General information, not a personal recommendation.')}',
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RiskCheckScreen())),
                    child: Text(risk == null ? app.tr('Risiko-Check starten', 'Start risk check') : app.tr('Risiko-Check wiederholen', 'Retake risk check')),
                  ),
                ],
              ),
            ),
            AppCard(
              key: _keys[LearnSection.lessons],
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(app.tr('Lektionen', 'Lessons'), style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  _ScholarReward(done: lessons.where((l) => app.readLessons.contains(l.id)).length),
                  for (final l in lessons)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        app.readLessons.contains(l.id) ? Icons.check_circle : Icons.menu_book_outlined,
                        color: app.readLessons.contains(l.id) ? p.colorScheme.secondary : p.colorScheme.primary,
                      ),
                      title: Text(app.tr(l.titleDe, l.titleEn)),
                      subtitle: Label('${l.minutes} ${app.tr('Min.', 'min')} · ${l.quiz.length} ${app.tr('Quizfragen', 'quiz questions')} · +${Xp.lesson} XP'),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => LessonScreen(l))),
                    ),
                ],
              ),
            ),
            AppCard(
              key: _keys[LearnSection.glossary],
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(app.tr('Glossar', 'Glossary'), style: const TextStyle(fontWeight: FontWeight.w600)),
                  for (final g in glossary)
                    Theme(
                      data: p.copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        childrenPadding: const EdgeInsets.only(bottom: 12),
                        expandedAlignment: Alignment.centerLeft,
                        title: Text(app.tr(g.de, g.en), style: const TextStyle(fontWeight: FontWeight.w600)),
                        children: [Label(app.tr(g.textDe, g.textEn))],
                      ),
                    ),
                ],
              ),
            ),
            const Disclaimer(),
          ],
        ),
      ),
    );
  }
}

class LessonScreen extends StatefulWidget {
  final Lesson lesson;
  const LessonScreen(this.lesson, {super.key});
  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  /// Gewählte Antwort je Frage (Index in der Originalliste), null = noch offen.
  late List<int?> _picked;

  /// Reihenfolge der Antworten je Frage, wird bei jedem Versuch neu gemischt.
  late List<List<int>> _order;
  var _attempt = 0;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    final rnd = Random(widget.lesson.id.hashCode + _attempt * 7919);
    _picked = List.filled(widget.lesson.quiz.length, null);
    _order = [for (final q in widget.lesson.quiz) List.generate(q.answers.length, (i) => i)..shuffle(rnd)];
  }

  int get _right => [
    for (var i = 0; i < _picked.length; i++)
      if (_picked[i] == widget.lesson.quiz[i].correct) 1,
  ].length;
  bool get _allAnswered => _picked.every((x) => x != null);
  bool get _passed => _allAnswered && _right == _picked.length;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final l = widget.lesson;
    final done = app.readLessons.contains(l.id);
    const body = TextStyle(fontSize: 16.5, height: 1.5);
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          Text(app.tr(l.titleDe, l.titleEn), style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 6),
          Label(
            '${l.minutes} ${app.tr('Min.', 'min')} · ${l.studies.length} ${app.tr(l.studies.length == 1 ? 'Studie' : 'Studien', l.studies.length == 1 ? 'study' : 'studies')} · ${l.quiz.length} ${app.tr('Fragen', 'questions')}',
          ),
          const SizedBox(height: 16),
          Text(app.tr(l.introDe, l.introEn), style: body.copyWith(fontWeight: FontWeight.w500)),
          for (final s in l.sections) ...[
            const SizedBox(height: 22),
            Text(app.tr(s.headDe, s.headEn), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(app.tr(s.textDe, s.textEn), style: body),
          ],
          const SizedBox(height: 22),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.science_outlined, size: 20, color: p.acc2),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(app.tr('Was die Forschung sagt', 'What the research says'), style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
                for (final st in l.studies) ...[
                  const SizedBox(height: 12),
                  Text(
                    st.source,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.sub, height: 1.35),
                  ),
                  const SizedBox(height: 3),
                  Text(app.tr(st.findingDe, st.findingEn), style: const TextStyle(fontSize: 14.5, height: 1.45)),
                ],
              ],
            ),
          ),
          AppCard(
            hero: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lightbulb_outline, color: p.acc2),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(app.tr('Merke', 'Key takeaway'), style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(app.tr(l.takeawayDe, l.takeawayEn), style: const TextStyle(fontSize: 15, height: 1.45)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(app.tr('Teste dein Wissen', 'Test your knowledge'), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Label(
            done
                ? app.tr('Du hast die Lektion schon abgeschlossen. Hier kannst du üben.', 'You already completed this lesson. Practise here.')
                : app.tr('Beantworte alle Fragen richtig, um die Lektion abzuschließen.', 'Answer every question correctly to complete the lesson.'),
          ),
          for (var i = 0; i < l.quiz.length; i++) _question(i),
          const SizedBox(height: 8),
          if (_allAnswered && !_passed) ...[
            Text(
              app.tr(
                '$_right von ${l.quiz.length} richtig. Lies die Lektion noch einmal und versuch es erneut.',
                '$_right of ${l.quiz.length} correct. Read the lesson again and try once more.',
              ),
              style: TextStyle(color: p.down, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const ValueKey('quiz-retry'),
              onPressed: () => setState(() {
                _attempt++;
                _reset();
              }),
              icon: const Icon(Icons.refresh),
              label: Text(app.tr('Quiz wiederholen', 'Retry quiz')),
            ),
          ],
          if (_passed && !done)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                app.tr('Alles richtig, stark!', 'All correct, great!'),
                style: TextStyle(color: p.up, fontWeight: FontWeight.w700),
              ),
            ),
          const SizedBox(height: 6),
          FilledButton(
            key: const ValueKey('lesson-complete'),
            onPressed: done || !_passed
                ? null
                : () async {
                    final before = app.isFrameUnlocked(scholarFrame);
                    await app.markLesson(l.id);
                    if (!before && app.isFrameUnlocked(scholarFrame) && context.mounted) {
                      await showScholarUnlocked(context);
                    }
                    if (context.mounted) Navigator.pop(context);
                  },
            child: Text(
              done
                  ? app.tr('Bereits abgeschlossen', 'Already completed')
                  : _passed
                  ? app.tr('Abschließen · +${Xp.lesson} XP', 'Complete · +${Xp.lesson} XP')
                  : app.tr('Erst das Quiz bestehen', 'Pass the quiz first'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _question(int i) {
    final app = context.app;
    final p = context.pal;
    final q = widget.lesson.quiz[i];
    final picked = _picked[i];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Label(app.tr('Frage ${i + 1} von ${widget.lesson.quiz.length}', 'Question ${i + 1} of ${widget.lesson.quiz.length}')),
          const SizedBox(height: 4),
          Text(app.tr(q.de, q.en), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.35)),
          const SizedBox(height: 10),
          for (final k in _order[i])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _answer(
                text: app.tr(q.answers[k].$1, q.answers[k].$2),
                // Nach der Antwort: richtige grün, falsch gewählte rot, Rest neutral.
                state: picked == null
                    ? 0
                    : k == q.correct
                    ? 1
                    : k == picked
                    ? 2
                    : 3,
                onTap: picked == null ? () => setState(() => _picked[i] = k) : null,
                key: ValueKey('q$i-a$k'),
              ),
            ),
          if (picked != null) ...[
            const SizedBox(height: 2),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(picked == q.correct ? Icons.check_circle : Icons.cancel, size: 18, color: picked == q.correct ? p.up : p.down),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${picked == q.correct ? app.tr('Richtig! ', 'Correct! ') : app.tr('Leider falsch. ', 'Not quite. ')}${app.tr(q.explainDe, q.explainEn)}',
                    style: TextStyle(fontSize: 14, height: 1.4, color: p.sub),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// state: 0 offen, 1 richtig, 2 falsch gewählt, 3 nicht gewählt.
  Widget _answer({required String text, required int state, required VoidCallback? onTap, Key? key}) {
    final p = context.pal;
    final color = switch (state) {
      1 => p.up,
      2 => p.down,
      _ => p.line2,
    };
    final strong = state == 1 || state == 2;
    return Container(
      key: key,
      decoration: BoxDecoration(
        color: strong ? Color.lerp(p.card2, color, .16) : p.card2,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color, width: strong ? 1.6 : 1),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(text, style: TextStyle(fontSize: 15, height: 1.3, color: state == 3 ? p.faint : p.text)),
                ),
                if (state == 1) Icon(Icons.check, size: 18, color: p.up),
                if (state == 2) Icon(Icons.close, size: 18, color: p.down),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

FrameDef get scholarFrame => frames.firstWhere((f) => f.id == 'scholar');

/// Belohnung für alle Lektionen: Rahmen "Gelehrter" mit Fortschritt.
class _ScholarReward extends StatelessWidget {
  final int done;
  const _ScholarReward({required this.done});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final unlocked = app.isFrameUnlocked(scholarFrame);
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
      decoration: BoxDecoration(
        color: p.card2,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      child: Row(
        children: [
          ProfileAvatar(portrait: app.portrait, frame: scholarFrame, size: 64, lang: app.lang, locked: !unlocked),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  unlocked
                      ? app.tr('Rahmen „Gelehrter“ freigeschaltet', 'Scholar frame unlocked')
                      : app.tr('Belohnung: Rahmen „Gelehrter“', 'Reward: Scholar frame'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Label(
                  unlocked
                      ? app.tr('Du findest ihn im Profil bei den Rahmen.', 'You can find it in your profile under frames.')
                      : app.tr(
                          'Schließe alle ${lessons.length} Lektionen ab. Noch ${lessons.length - done} offen.',
                          'Complete all ${lessons.length} lessons. ${lessons.length - done} to go.',
                        ),
                ),
                const SizedBox(height: 6),
                Progress(done / lessons.length, height: 6),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showScholarUnlocked(BuildContext context) {
  final app = context.app;
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(app.tr('Neuer Rahmen freigeschaltet!', 'New frame unlocked!'), textAlign: TextAlign.center),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ProfileAvatar(portrait: app.portrait, frame: scholarFrame, size: 170, lang: app.lang),
          const SizedBox(height: 12),
          Text(app.tr('Gelehrter', 'Scholar'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Label(app.tr('Für alle Lektionen mit bestandenem Quiz.', 'For completing every lesson and quiz.'), align: TextAlign.center),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(app.tr('Später', 'Later'))),
        FilledButton(
          onPressed: () async {
            await app.setFrame('scholar');
            if (ctx.mounted) Navigator.pop(ctx);
          },
          child: Text(app.tr('Anlegen', 'Equip')),
        ),
      ],
    ),
  );
}

class RiskCheckScreen extends StatefulWidget {
  const RiskCheckScreen({super.key});
  @override
  State<RiskCheckScreen> createState() => _RiskCheckScreenState();
}

class _RiskCheckScreenState extends State<RiskCheckScreen> {
  final _answers = <int>[];

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final i = _answers.length;
    if (i == riskQuestions.length) {
      final prof = riskProfile(_answers.fold(0, (a, b) => a + b));
      return Scaffold(
        appBar: AppBar(),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Label(app.tr('Dein Ergebnis', 'Your result')),
              Text(app.tr(riskNames[prof]!.$1, riskNames[prof]!.$2), style: Theme.of(context).textTheme.headlineLarge),
              const SizedBox(height: 12),
              Text(app.tr(riskTexts[prof]!.$1, riskTexts[prof]!.$2), style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 8),
              Label(
                app.tr(
                  'Das ist allgemeine Finanzbildung und keine persönliche Anlageberatung.',
                  'This is general financial education, not personal investment advice.',
                ),
              ),
              const Spacer(),
              FilledButton(
                onPressed: () async {
                  await app.setRisk(prof);
                  await app.completeMission('risk', Xp.dailyQuiz);
                  if (context.mounted) Navigator.pop(context);
                },
                child: Text(app.tr('Speichern', 'Save')),
              ),
            ],
          ),
        ),
      );
    }
    final q = riskQuestions[i];
    return Scaffold(
      appBar: AppBar(title: Text('${i + 1} / ${riskQuestions.length}')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Progress((i) / riskQuestions.length),
            const SizedBox(height: 24),
            Text(app.tr(q.de, q.en), style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 20),
            for (var k = 0; k < q.answers.length; k++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: OutlinedButton(onPressed: () => setState(() => _answers.add(k + 1)), child: Text(app.tr(q.answers[k].$1, q.answers[k].$2))),
              ),
          ],
        ),
      ),
    );
  }
}
