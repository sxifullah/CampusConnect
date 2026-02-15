import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'user_profile.dart';

final userProfileProvider = StreamProvider<UserProfile?>((ref) {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return const Stream.empty();

  final docRef =
  FirebaseFirestore.instance.collection('users').doc(user.uid);

  return docRef.snapshots().map((snap) {
    if (!snap.exists) {
      // create a basic doc the first time
      docRef.set({
        'email': user.email,
        'displayName': user.displayName,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return UserProfile(uid: user.uid, email: user.email);
    }
    return UserProfile.fromMap(snap.id, snap.data()!);
  });
});
