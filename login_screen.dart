import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  String _email = '', _password = '';
  String? _error;
  bool _busy = false;

  Future<void> _submit(bool create) async {
    setState(() => _busy = true);
    try {
      final auth = FirebaseAuth.instance;
      if (create) {
        await auth.createUserWithEmailAndPassword(
            email: _email.trim(), password: _password);
      } else {
        await auth.signInWithEmailAndPassword(
            email: _email.trim(), password: _password);
      }
    } on FirebaseAuthException catch (e) {
      debugPrint('AUTH ERROR: ${e.code} | ${e.message}');
      if (mounted) setState(() => _error = '${e.code}: ${e.message}');
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ShelfLife sign in')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          TextField(
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email'),
            onChanged: (v) => _email = v,
          ),
          TextField(
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Password'),
            onChanged: (v) => _password = v,
          ),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 16),
          FilledButton(
              onPressed: _busy ? null : () => _submit(false),
              child: const Text('Sign in')),
          TextButton(
              onPressed: _busy ? null : () => _submit(true),
              child: const Text('Create account')),
        ],
      ),
    );
  }
}
