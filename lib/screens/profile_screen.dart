import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey     = GlobalKey<FormState>();
  final _nomCtrl     = TextEditingController();
  final _prenomCtrl  = TextEditingController();
  final _contactCtrl = TextEditingController();
  bool  _loading     = false;
  bool  _editing     = false;
  File? _imageFile;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final auth = context.read<AuthProvider>();
    _nomCtrl.text    = auth.nom;
    _prenomCtrl.text = auth.prenom;

    // Charger contact depuis Firestore
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(auth.currentUser!.uid)
          .get();
      if (doc.exists) {
        _contactCtrl.text = doc.data()?['contact'] ?? '';
      }
    } catch (_) {}
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
    );
    if (picked != null) {
      setState(() => _imageFile = File(picked.path));
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    try {
      final auth = context.read<AuthProvider>();
      await FirebaseFirestore.instance
          .collection('users')
          .doc(auth.currentUser!.uid)
          .update({
        'nom':     _nomCtrl.text.trim(),
        'prenom':  _prenomCtrl.text.trim(),
        'contact': _contactCtrl.text.trim(),
      });

      await auth.loadUserProfile();

      if (!mounted) return;
      setState(() {
        _loading = false;
        _editing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil mis à jour avec succès !'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erreur lors de la mise à jour'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    _nomCtrl.dispose();
    _prenomCtrl.dispose();
    _contactCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth  = context.watch<AuthProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mon Profil'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: Colors.white,
        actions: [
          if (!_editing)
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: 'Modifier',
              onPressed: () => setState(() => _editing = true),
            )
          else
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: 'Annuler',
              onPressed: () {
                setState(() => _editing = false);
                _loadProfile();
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ─── En-tête profil
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: const BorderRadius.only(
                  bottomLeft:  Radius.circular(30),
                  bottomRight: Radius.circular(30),
                ),
              ),
              child: Column(
                children: [
                  // Photo de profil
                  GestureDetector(
                    onTap: _editing ? _pickImage : null,
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        CircleAvatar(
                          radius: 55,
                          backgroundColor: Colors.white24,
                          backgroundImage: _imageFile != null
                            ? FileImage(_imageFile!) as ImageProvider
                            : null,
                          child: _imageFile == null
                            ? const Icon(Icons.person,
                                color: Colors.white, size: 60)
                            : null,
                        ),
                        if (_editing)
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.camera_alt,
                              color: theme.colorScheme.primary,
                              size: 18),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    auth.nomComplet.isNotEmpty
                      ? auth.nomComplet
                      : 'Utilisateur',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    auth.currentUser?.email ?? '',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // ─── Formulaire
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Informations personnelles',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Prénom
                    _buildField(
                      controller: _prenomCtrl,
                      label: 'Prénom',
                      icon: Icons.person_outline,
                      enabled: _editing,
                      validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Champ obligatoire' : null,
                    ),
                    const SizedBox(height: 14),

                    // Nom
                    _buildField(
                      controller: _nomCtrl,
                      label: 'Nom',
                      icon: Icons.person_outline,
                      enabled: _editing,
                      validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Champ obligatoire' : null,
                    ),
                    const SizedBox(height: 14),

                    // Contact
                    _buildField(
                      controller: _contactCtrl,
                      label: 'Contact (téléphone)',
                      icon: Icons.phone_outlined,
                      enabled: _editing,
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 14),

                    // Email (non modifiable)
                    _buildField(
                      controller: TextEditingController(
                        text: auth.currentUser?.email ?? ''),
                      label: 'Email',
                      icon: Icons.email_outlined,
                      enabled: false,
                    ),

                    const SizedBox(height: 28),

                    // Bouton Enregistrer
                    if (_editing)
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _loading ? null : _saveProfile,
                          icon: _loading
                            ? const SizedBox(
                                width: 18, height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ))
                            : const Icon(Icons.save_outlined),
                          label: Text(_loading
                            ? 'Enregistrement...'
                            : 'Enregistrer les modifications'),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),

                    const SizedBox(height: 16),

                    // Bouton Déconnexion
                    if (!_editing)
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Déconnexion'),
                                content: const Text(
                                  'Voulez-vous vous déconnecter ?'),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(ctx, false),
                                    child: const Text('Annuler'),
                                  ),
                                  ElevatedButton(
                                    onPressed: () =>
                                        Navigator.pop(ctx, true),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.red,
                                      foregroundColor: Colors.white,
                                    ),
                                    child: const Text('Déconnecter'),
                                  ),
                                ],
                              ),
                            );
                            if (confirm == true && mounted) {
                              await auth.signOut();
                            }
                          },
                          icon: const Icon(Icons.logout,
                            color: Colors.red),
                          label: const Text('Déconnexion',
                            style: TextStyle(color: Colors.red)),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              vertical: 14),
                            side: const BorderSide(color: Colors.red),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),

                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool enabled = true,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller:   controller,
      enabled:      enabled,
      keyboardType: keyboardType,
      validator:    validator,
      decoration: InputDecoration(
        labelText:  label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled:    !enabled,
        fillColor: enabled ? null : Colors.grey[100],
      ),
    );
  }
}