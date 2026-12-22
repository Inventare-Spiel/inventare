import 'package:supabase_flutter/supabase_flutter.dart';

/// Profil eines echten Mitspielers, wie es der Server liefert.
class CloudProfile {
  final String id, name, friendCode, portrait, frame, tier;
  final int titleIndex, lp, bestStreak;
  final List<int> record;
  const CloudProfile({
    required this.id,
    required this.name,
    required this.friendCode,
    required this.portrait,
    required this.frame,
    required this.tier,
    required this.titleIndex,
    required this.lp,
    required this.bestStreak,
    required this.record,
  });

  factory CloudProfile.fromRow(Map<String, dynamic> r) => CloudProfile(
    id: r['id'] as String,
    name: r['name'] as String,
    friendCode: r['friend_code'] as String,
    portrait: r['portrait'] as String,
    frame: r['frame'] as String,
    tier: r['tier'] as String,
    titleIndex: (r['title_index'] as num).toInt(),
    lp: (r['lp'] as num).toInt(),
    bestStreak: (r['best_streak'] as num).toInt(),
    record: [
      for (final v in (r['record'] as List? ?? const [0, 0, 0])) (v as num).toInt(),
    ],
  );

  Map<String, dynamic> toRow() => {
    'id': id,
    'name': name,
    'friend_code': friendCode,
    'portrait': portrait,
    'frame': frame,
    'tier': tier,
    'title_index': titleIndex,
    'lp': lp,
    'best_streak': bestStreak,
    'record': record,
  };
}

/// Freundesliste vom Server: befreundet, eingegangene und gesendete Anfragen.
class CloudFriends {
  final List<CloudProfile> friends, incoming, outgoing;
  const CloudFriends(this.friends, this.incoming, this.outgoing);
}

/// Zugang zum Supabase-Server: Konto, Spielstand, Profil und Freunde.
class Cloud {
  final SupabaseClient db;
  Cloud(this.db);

  User? get user => db.auth.currentUser;
  String? get uid => user?.id;
  bool get isGuest => user?.isAnonymous ?? true;
  String? get email => user?.email;

  /// Jeder Spieler bekommt sofort ein Gast-Konto. Mit E-Mail und Passwort wird es später gesichert.
  Future<void> ensureSession() async {
    if (db.auth.currentSession != null) return;
    await db.auth.signInAnonymously();
  }

  /// Gast-Konto mit E-Mail und Passwort sichern (Spielstand bleibt erhalten).
  Future<void> secureAccount(String email, String password) async {
    // Supabase: erst die E-Mail ans Gast-Konto hängen, dann das Passwort setzen.
    await db.auth.updateUser(UserAttributes(email: email.trim()));
    await db.auth.updateUser(UserAttributes(password: password));
  }

  /// Auf einem anderen Gerät mit einem gesicherten Konto anmelden.
  Future<void> signIn(String email, String password) async {
    await db.auth.signInWithPassword(email: email.trim(), password: password);
  }

  Future<void> signOut() async {
    await db.auth.signOut();
    await ensureSession();
  }

  /// Konto mit allen Daten endgültig vom Server löschen (supabase/migrations/0008_konto_loeschen.sql).
  /// Danach ist das Gerät mit einem neuen, leeren Gast-Konto angemeldet.
  Future<void> deleteAccount() async {
    await db.rpc('delete_account');
    try {
      await db.auth.signOut(scope: SignOutScope.local);
    } catch (_) {
      // Das Konto ist schon weg; die Abmeldung auf dem Gerät gilt trotzdem.
    }
    try {
      await ensureSession();
    } catch (_) {
      // Ohne Netz: Das neue Gast-Konto entsteht beim nächsten Start.
    }
  }

  // ---------------- Spielstand ----------------

  Future<({Map<String, dynamic> data, int savedAt})?> loadSave() async {
    final r = await db.from('saves').select('data, saved_at').eq('user_id', uid!).maybeSingle();
    if (r == null) return null;
    return (data: Map<String, dynamic>.from(r['data'] as Map), savedAt: (r['saved_at'] as num).toInt());
  }

  Future<void> storeSave(Map<String, dynamic> data, int savedAt) async {
    await db.from('saves').upsert({'user_id': uid, 'data': data, 'saved_at': savedAt, 'updated_at': DateTime.now().toUtc().toIso8601String()});
  }

  // ---------------- Profil ----------------

  /// Eigenes Profil anlegen oder aktualisieren. Liefert das Profil mit Freundescode zurück.
  Future<CloudProfile> storeProfile(Map<String, dynamic> fields) async {
    final r = await db.from('profiles').upsert({'id': uid, ...fields, 'updated_at': DateTime.now().toUtc().toIso8601String()}).select().single();
    return CloudProfile.fromRow(r);
  }

  // ---------------- Freunde ----------------

  Future<CloudFriends> loadFriends() async {
    final me = uid!;
    final rows = await db.from('friendships').select('from_id, to_id, status');
    final ids = {for (final r in rows) r['from_id'] == me ? r['to_id'] as String : r['from_id'] as String};
    final profiles = <String, CloudProfile>{};
    if (ids.isNotEmpty) {
      final ps = await db.from('profiles').select().inFilter('id', ids.toList());
      for (final p in ps) {
        final cp = CloudProfile.fromRow(p);
        profiles[cp.id] = cp;
      }
    }
    final friends = <CloudProfile>[], incoming = <CloudProfile>[], outgoing = <CloudProfile>[];
    for (final r in rows) {
      final mine = r['from_id'] == me;
      final p = profiles[mine ? r['to_id'] : r['from_id']];
      if (p == null) continue;
      if (r['status'] == 'accepted') {
        friends.add(p);
      } else {
        (mine ? outgoing : incoming).add(p);
      }
    }
    return CloudFriends(friends, incoming, outgoing);
  }

  /// 'sent', 'friends', 'already', 'self', 'notfound' oder 'ambiguous'.
  Future<String> sendFriendRequest(String target) async => await db.rpc('send_friend_request', params: {'target': target}) as String;

  Future<void> acceptFriend(String id) async => db.rpc('accept_friend', params: {'other': id});

  /// Anfrage ablehnen, zurückziehen oder Freund entfernen.
  Future<void> removeFriendship(String id) async {
    final me = uid!;
    await db.from('friendships').delete().or('and(from_id.eq.$me,to_id.eq.$id),and(from_id.eq.$id,to_id.eq.$me)');
  }
}
