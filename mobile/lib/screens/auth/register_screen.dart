import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../main.dart';
import '../../models/app_user.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/glass_scaffold.dart';
import 'google_role_sheet.dart';

/// Longueur exacte attendue pour un numero de telephone local (9 chiffres,
/// ex : 77 123 45 67 sans indicatif). Identifiant de connexion, obligatoire
/// pour tous les roles.
const phoneLength = 9;

/// Ecran d'inscription (client ou tailleur), style glassmorphism.
class RegisterScreen extends StatefulWidget {
  final String initialRole;

  const RegisterScreen({super.key, this.initialRole = UserRole.client});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  late String _role = widget.initialRole;
  bool _loading = false;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final auth = context.read<AuthViewModel>();
    final error = await auth.register(
      firstName: _firstNameCtrl.text,
      lastName: _lastNameCtrl.text,
      phone: _phoneCtrl.text,
      password: _passwordCtrl.text,
      role: _role,
    );
    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.red),
      );
    } else {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => homeForRole(auth.currentUser!)),
        (_) => false,
      );
    }
  }

  Future<void> _continueWithGoogle() async {
    final role = await pickRoleForGoogle(context);
    if (role == null) return;
    setState(() => _role = role);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text(
            'Renseigne ton numero de telephone ci-dessous pour finaliser ton compte.'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GlassBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: GlassCard(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'CREER UN COMPTE',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Choix du role
                    SegmentedButton<String>(
                      style: SegmentedButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.10),
                        foregroundColor: Colors.white,
                        selectedBackgroundColor:
                            Colors.white.withValues(alpha: 0.9),
                        selectedForegroundColor:
                            Theme.of(context).colorScheme.primary,
                        side:
                            BorderSide(color: Colors.white.withValues(alpha: 0.3)),
                      ),
                      segments: const [
                        ButtonSegment(
                            value: UserRole.client,
                            label: Text('Client'),
                            icon: Icon(Icons.person_outline)),
                        ButtonSegment(
                            value: UserRole.tailleur,
                            label: Text('Tailleur'),
                            icon: Icon(Icons.content_cut)),
                      ],
                      selected: {_role},
                      onSelectionChanged: (s) =>
                          setState(() => _role = s.first),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: GlassTextField(
                            controller: _firstNameCtrl,
                            label: 'Prenom',
                            icon: Icons.badge_outlined,
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Requis'
                                : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: GlassTextField(
                            controller: _lastNameCtrl,
                            label: 'Nom',
                            icon: Icons.badge_outlined,
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Requis'
                                : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    GlassTextField(
                      controller: _phoneCtrl,
                      label: 'Telephone (obligatoire)',
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      // Chiffres uniquement, longueur fixe : evite la
                      // saisie infinie et les valeurs non numeriques.
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(phoneLength),
                      ],
                      helperText: _role == UserRole.tailleur
                          ? 'Numero obligatoire ($phoneLength chiffres) : '
                              'il permet de verifier ton compte tailleur.'
                          : 'Numero obligatoire ($phoneLength chiffres), '
                              'utilise pour se connecter.',
                      validator: (v) {
                        final value = v?.trim() ?? '';
                        if (value.length != phoneLength) {
                          return 'Le numero doit contenir $phoneLength chiffres';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    GlassTextField(
                      controller: _passwordCtrl,
                      label: 'Mot de passe',
                      icon: Icons.lock_outline,
                      obscureText: true,
                      validator: (v) => v == null || v.length < 4
                          ? 'Minimum 4 caracteres'
                          : null,
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 52,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor:
                              Theme.of(context).colorScheme.primary,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: _loading ? null : _submit,
                        child: _loading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2.5))
                            : const Text('S\'inscrire'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                            child: Divider(
                                color: Colors.white.withValues(alpha: 0.3))),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text('ou',
                              style: TextStyle(
                                  color:
                                      Colors.white.withValues(alpha: 0.6))),
                        ),
                        Expanded(
                            child: Divider(
                                color: Colors.white.withValues(alpha: 0.3))),
                      ],
                    ),
                    const SizedBox(height: 16),
                    GoogleContinueButton(onPressed: _continueWithGoogle),
                    const SizedBox(height: 12),
                    Center(
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(
                          'Deja un compte ? Se connecter',
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
