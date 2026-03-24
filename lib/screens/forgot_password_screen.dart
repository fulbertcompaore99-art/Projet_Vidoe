import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordState();
}

class _ForgotPasswordState extends State<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  bool _loading    = false;
  bool _emailSent  = false;

  @override
  void dispose() { _emailCtrl.dispose(); super.dispose(); }

  Future<void> _sendReset() async {
    if (_emailCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Entrez votre email'),
          backgroundColor: Colors.orange),
      );
      return;
    }
    setState(() => _loading = true);

    final auth  = context.read<AuthProvider>();
    final error = await auth.sendPasswordReset(_emailCtrl.text);

    if (!mounted) return;
    setState(() { _loading = false; _emailSent = error == null; });

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mot de passe oublie')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: _emailSent ? _buildSuccess() : _buildForm(),
        ),
      ),
    );
  }

  Widget _buildForm() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 30),
      const Icon(Icons.email_outlined, size: 72, color: Colors.orange),
      const SizedBox(height: 20),
      const Text(
        'Reinitialiser le mot de passe',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 12),
      const Text(
        'Entrez votre email. Vous recevrez un lien de reinitialisation.',
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.grey, fontSize: 14),
      ),
      const SizedBox(height: 32),
      TextFormField(
        controller: _emailCtrl,
        decoration: const InputDecoration(
          labelText: 'Votre email',
          prefixIcon: Icon(Icons.email_outlined),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(12))),
        ),
        keyboardType: TextInputType.emailAddress,
      ),
      const SizedBox(height: 24),
      FilledButton(
        onPressed: _loading ? null : _sendReset,
        style: FilledButton.styleFrom(
          backgroundColor: Colors.orange,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)),
        ),
        child: _loading
          ? const CircularProgressIndicator(color: Colors.white)
          : const Text('Envoyer le lien', style: TextStyle(fontSize: 16)),
      ),
    ],
  );

  Widget _buildSuccess() => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Icon(Icons.check_circle_outline,
        size: 80, color: Colors.green),
      const SizedBox(height: 24),
      const Text('Email envoye !',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      Text(
        'Un lien de reinitialisation a ete envoye a ${_emailCtrl.text}.',
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.grey),
      ),
      const SizedBox(height: 12),
      const Text(
        'Verifiez vos spams si vous ne le voyez pas.',
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.grey, fontSize: 13),
      ),
      const SizedBox(height: 32),
      OutlinedButton(
        onPressed: () => context.go('/login'),
        child: const Text('Retour a la connexion'),
      ),
    ],
  );
}