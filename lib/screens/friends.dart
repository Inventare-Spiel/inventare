import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../logic/cosmetics.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/player_card.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/tier_badge.dart';

/// Freunde im Profil: Vorschau mit Anzahl, offenen Anfragen und Profilbildern.
class FriendsCard extends StatelessWidget {
  const FriendsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    final open = app.friendIn.length;
    return AppCard(
      key: const Key('friendsCard'),
      onTap: () {
        app.refreshFriends().ignore();
        Navigator.push(context, MaterialPageRoute(builder: (_) => const FriendsScreen()));
      },
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(colors: [Color(0xFF60A5FA), Color(0xFF2563EB)]),
            ),
            child: const Icon(Icons.people_alt_rounded, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(app.tr('Freunde', 'Friends'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                Label(
                  app.friends.isEmpty
                      ? app.tr('Füge Freunde hinzu und vergleicht euch', 'Add friends and compare')
                      : app.friends.length == 1
                      ? app.tr('1 Freund', '1 friend')
                      : app.tr('${app.friends.length} Freunde', '${app.friends.length} friends'),
                ),
              ],
            ),
          ),
          for (final n in app.friends.take(3))
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: _MiniAvatar(info: friendInfo(n), size: 30),
            ),
          if (open > 0)
            Container(
              margin: const EdgeInsets.only(left: 8),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: const Color(0xFFF97316), borderRadius: BorderRadius.circular(99)),
              child: Text(
                app.tr('$open neu', '$open new'),
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11, color: Colors.white),
              ),
            ),
          Icon(Icons.chevron_right_rounded, color: p.sub),
        ],
      ),
    );
  }
}

class _MiniAvatar extends StatelessWidget {
  final PlayerInfo info;
  final double size;
  const _MiniAvatar({required this.info, required this.size});

  @override
  Widget build(BuildContext context) => ProfileAvatar(
    portrait: portraits.firstWhere((x) => x.id == info.portraitId, orElse: () => portraits.first),
    frame: frames.firstWhere((x) => x.id == info.frameId, orElse: () => frames.first),
    size: size,
    lang: context.app.lang,
  );
}

/// Freunde: Anfragen annehmen, Freunde hinzufügen, Profile ansehen.
class FriendsScreen extends StatelessWidget {
  const FriendsScreen({super.key});

  Future<void> _add(BuildContext context) async {
    final app = context.app;
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(app.tr('Freund hinzufügen', 'Add friend')),
        content: TextField(
          key: const Key('friendField'),
          controller: ctrl,
          autofocus: true,
          decoration: InputDecoration(hintText: app.tr('Spielername oder Freundescode', 'Player name or friend code')),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(app.tr('Abbrechen', 'Cancel'))),
          FilledButton(key: const Key('friendSend'), onPressed: () => Navigator.pop(ctx, ctrl.text), child: Text(app.tr('Anfrage senden', 'Send request'))),
        ],
      ),
    );
    if (name == null || !context.mounted) return;
    final r = await app.sendFriendRequest(name);
    if (!context.mounted) return;
    final msg = switch (r) {
      'sent' => app.tr('Anfrage an ${name.trim()} gesendet', 'Request sent to ${name.trim()}'),
      'friends' => app.tr('Ihr seid jetzt befreundet', 'You are now friends'),
      'already' => app.tr('Schon befreundet oder angefragt', 'Already friends or requested'),
      'self' => app.tr('Das bist du selbst', "That's you"),
      'notfound' => app.tr('Niemanden mit diesem Namen oder Code gefunden', 'No player with this name or code'),
      'ambiguous' => app.tr('Mehrere Spieler heißen so. Bitte den Freundescode nehmen', 'Several players have this name. Please use the friend code'),
      'error' => app.tr('Keine Verbindung zum Server', 'No connection to the server'),
      _ => app.tr('Bitte einen Namen eingeben', 'Please enter a name'),
    };
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = context.pal;
    Widget section(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
      child: Text(
        t.toUpperCase(),
        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1.1, color: p.sub),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(app.tr('Freunde', 'Friends'))),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('friendAddFab'),
        onPressed: () => _add(context),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: Text(app.tr('Hinzufügen', 'Add')),
      ),
      body: RefreshIndicator(
        onRefresh: app.refreshFriends,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
          children: [
            AppCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Label(app.tr('Dein Freundescode', 'Your friend code')),
                        Text(app.friendCode, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 22, letterSpacing: 1.5)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: app.tr('Kopieren', 'Copy'),
                    icon: const Icon(Icons.copy_rounded),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: app.friendCode));
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(app.tr('Code kopiert', 'Code copied'))));
                    },
                  ),
                ],
              ),
            ),
            if (app.friendIn.isNotEmpty) ...[
              section(app.tr('Anfragen', 'Requests')),
              for (final n in app.friendIn)
                _row(
                  context,
                  n,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        key: Key('decline_$n'),
                        tooltip: app.tr('Ablehnen', 'Decline'),
                        icon: Icon(Icons.close_rounded, color: p.sub),
                        onPressed: () => app.declineFriend(n),
                      ),
                      FilledButton(
                        key: Key('accept_$n'),
                        style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                        onPressed: () => app.acceptFriend(n),
                        child: Text(app.tr('Annehmen', 'Accept')),
                      ),
                    ],
                  ),
                ),
            ],
            section('${app.tr('Freunde', 'Friends')} · ${app.friends.length}'),
            if (app.friends.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Label(
                  app.tr(
                    'Noch keine Freunde. Tippe auf „Hinzufügen“ oder in der Liga auf einen Spieler.',
                    'No friends yet. Tap “Add” or a player in your league.',
                  ),
                ),
              ),
            for (final n in app.friends)
              _row(
                context,
                n,
                onTap: () => showPlayerCard(context, friendInfo(n)),
                trailing: PopupMenuButton<String>(
                  onSelected: (_) => app.removeFriend(n),
                  itemBuilder: (_) => [PopupMenuItem(value: 'rm', child: Text(app.tr('Freund entfernen', 'Remove friend')))],
                ),
              ),
            if (app.friendOut.isNotEmpty) ...[
              section(app.tr('Gesendet', 'Sent')),
              for (final n in app.friendOut)
                _row(
                  context,
                  n,
                  sub: app.tr('wartet auf Antwort', 'waiting for reply'),
                  trailing: TextButton(onPressed: () => app.cancelFriendRequest(n), child: Text(app.tr('Zurückziehen', 'Withdraw'))),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String name, {Widget? trailing, VoidCallback? onTap, String? sub}) {
    final app = context.app;
    final p = context.pal;
    final info = friendInfo(name);
    final (_, dc) = TierBadge.colors[info.tier]!;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      child: ListTile(
        key: Key('friend_$name'),
        onTap: onTap ?? () => showPlayerCard(context, info),
        leading: _MiniAvatar(info: info, size: 42),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Row(
          children: [
            TierBadge(info.tier, size: 16),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                sub ?? '${info.tier.name2(app.lang)} · ${info.winRate} % ${app.tr('Siege', 'wins')}',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: sub == null ? dc : p.sub, fontSize: 12),
              ),
            ),
          ],
        ),
        trailing: trailing,
      ),
    );
  }
}
