import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firebase_service.dart';
import '../models/telemetry.dart';

class MatchService {
  static final _db = FirebaseFirestore.instance;

  static String newCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random();
    return List.generate(6, (_) => chars[r.nextInt(chars.length)]).join();
  }

  /// Crée un match avec seed partagé et te place comme player1
  static Future<String> createMatch() async {
    final code = newCode();
    final uid = FirebaseService.uid!;
    final seed = DateTime.now().millisecondsSinceEpoch & 0x7fffffff;

    await _db.collection('matches').doc(code).set({
      'seed': seed,
      'createdAt': FieldValue.serverTimestamp(),
      'startedAt': null,
      'status': 'waiting',
      'players': {
        uid: {'ready': false, 'joinedAt': FieldValue.serverTimestamp()},
      },
    });

    return code;
  }

  /// Rejoint (ou crée l’entrée) pour ce match
  static Future<void> joinMatch(String code) async {
    final uid = FirebaseService.uid!;
    final ref = _db.collection('matches').doc(code);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) throw Exception('Match inexistant');
      final data = snap.data()!;
      final players = Map<String, dynamic>.from(data['players'] ?? {});
      players[uid] = {'ready': false, 'joinedAt': FieldValue.serverTimestamp()};
      tx.update(ref, {'players': players});
    });
  }

  static Stream<DocumentSnapshot<Map<String, dynamic>>> watchMatch(String code) {
    return _db.collection('matches').doc(code).snapshots();
  }

  static Future<void> setReady(String code, bool ready) async {
    final uid = FirebaseService.uid!;
    final ref = _db.collection('matches').doc(code);
    await ref.update({'players.$uid.ready': ready});
  }



  /// Lance la partie si 2 joueurs et tous prêts
  static Future<void> startIfReady(String code) async {
    final ref = _db.collection('matches').doc(code);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final data = snap.data()!;
      if (data['status'] == 'playing') return;
      final players = Map<String, dynamic>.from(data['players'] ?? {});
      if (players.length < 2) return;
      final allReady = players.values.every((v) => (v as Map)['ready'] == true);
      if (allReady) {
        tx.update(ref, {
          'status': 'playing',
          'startedAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  // --- télémétrie ---

  static Future<void> pushTelemetry(String code, Telemetry t) async {
    final uid = FirebaseService.uid!;
    final ref = _db.collection('matches').doc(code).collection('telemetry').doc(uid);
    await ref.set(t.toMap(), SetOptions(merge: true));
  }

  static Stream<Telemetry?> watchOpponentTelemetry(String code) {
    final uid = FirebaseService.uid!;
    final col = _db.collection('matches').doc(code).collection('telemetry');
    return col.snapshots().map((qs) {
      for (final d in qs.docs) {
        if (d.id != uid) {
          final m = d.data();
          if (m.isEmpty) return null;
          return Telemetry.fromMap(m);
        }
      }
      return null;
    });
  }
}
