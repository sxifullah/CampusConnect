import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'user_profile_provider.dart';
import 'user_profile.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
      ),
      body: profileAsync.when(
        data: (profile) => _ProfileForm(profile: profile),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

class _ProfileForm extends StatefulWidget {
  final UserProfile? profile;
  const _ProfileForm({required this.profile});

  @override
  State<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<_ProfileForm> {
  final _programCtrl = TextEditingController();
  final _yearCtrl = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _programCtrl.text = widget.profile?.program ?? '';
    _yearCtrl.text = widget.profile?.year ?? '';
  }

  @override
  void dispose() {
    _programCtrl.dispose();
    _yearCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final email = widget.profile?.email ?? '';

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          ListTile(
            title: const Text('Email'),
            subtitle: Text(email),
          ),
          TextField(
            controller: _programCtrl,
            decoration: const InputDecoration(labelText: 'Programme'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _yearCtrl,
            decoration: const InputDecoration(labelText: 'Year of study'),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving…' : 'Save'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _saving = true);

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .set({
      'program': _programCtrl.text.trim(),
      'year': _yearCtrl.text.trim(),
    }, SetOptions(merge: true));

    if (mounted) setState(() => _saving = false);
  }
}
