import 'package:flutter/material.dart';

import '../data/learn_content.dart';
import '../logic/progression.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = Theme.of(context);
    final risk = app.riskScore;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        children: [
          ScreenTitle(
            app.tr('Lernen', 'Learn'),
            trailing: Label(app.tr('${app.readLessons.length} von ${lessons.length} Lektionen', '${app.readLessons.length} of ${lessons.length} lessons')),
          ),
          AppCard(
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(app.tr('Lektionen', 'Lessons'), style: const TextStyle(fontWeight: FontWeight.w600)),
                for (final l in lessons)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      app.readLessons.contains(l.id) ? Icons.check_circle : Icons.menu_book_outlined,
                      color: app.readLessons.contains(l.id) ? p.colorScheme.secondary : p.colorScheme.primary,
                    ),
                    title: Text(app.tr(l.titleDe, l.titleEn)),
                    subtitle: Label('${l.minutes} ${app.tr('Min.', 'min')} · +${Xp.lesson} XP'),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => LessonScreen(l))),
                  ),
              ],
            ),
          ),
          AppCard(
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
    );
  }
}

class LessonScreen extends StatelessWidget {
  final Lesson lesson;
  const LessonScreen(this.lesson, {super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final done = app.readLessons.contains(lesson.id);
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(app.tr(lesson.titleDe, lesson.titleEn), style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          Text(app.tr(lesson.bodyDe, lesson.bodyEn), style: const TextStyle(fontSize: 17, height: 1.5)),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: done
                ? null
                : () async {
                    await app.markLesson(lesson.id);
                    if (context.mounted) Navigator.pop(context);
                  },
            child: Text(done ? app.tr('Bereits abgeschlossen', 'Already completed') : app.tr('Abschließen · +${Xp.lesson} XP', 'Complete · +${Xp.lesson} XP')),
          ),
        ],
      ),
    );
  }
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
