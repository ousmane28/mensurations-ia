import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_user.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../viewmodels/measurement_viewmodel.dart';
import 'auth/login_screen.dart';

/// Espace profil : informations du compte et deconnexion.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<int> _measureCountFuture;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthViewModel>();
    final vm = context.read<MeasurementViewModel>();
    final user = auth.currentUser!;
    _measureCountFuture = user.role == UserRole.tailleur
        ? vm.forTailor(user.id).then((l) => l.length)
        : vm.forClient(user.id).then((l) => l.length);
  }

  String _roleLabel(String role) {
    switch (role) {
      case UserRole.tailleur:
        return 'Tailleur';
      case UserRole.admin:
        return 'Administrateur';
      default:
        return 'Client';
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final user = auth.currentUser!;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Mon profil')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // En-tete : avatar + nom + role
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 44,
                  backgroundColor: scheme.primaryContainer,
                  child: Text(
                    user.firstName.isNotEmpty
                        ? user.firstName[0].toUpperCase()
                        : '?',
                    style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: scheme.primary),
                  ),
                ),
                const SizedBox(height: 12),
                Text(user.fullName,
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    Chip(
                      label: Text(_roleLabel(user.role)),
                      visualDensity: VisualDensity.compact,
                    ),
                    if (user.isVerifiedTailor)
                      Chip(
                        avatar: Icon(Icons.verified,
                            size: 18, color: scheme.primary),
                        label: const Text('Verifie'),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Informations du compte
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.phone_outlined),
                  title: const Text('Telephone'),
                  subtitle: Text(user.phone),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.straighten),
                  title: Text(user.role == UserRole.tailleur
                      ? 'Mesures recues'
                      : 'Mes mesures'),
                  subtitle: FutureBuilder<int>(
                    future: _measureCountFuture,
                    builder: (context, snapshot) =>
                        Text('${snapshot.data ?? '…'}'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Deconnexion
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: scheme.errorContainer,
              foregroundColor: scheme.onErrorContainer,
            ),
            icon: const Icon(Icons.logout),
            label: const Text('Se deconnecter'),
            onPressed: () async {
              await auth.logout();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (_) => false,
                );
              }
            },
          ),
        ],
      ),
    );
  }
}

/// Bouton avatar a placer dans les AppBar : ouvre l'espace profil.
class ProfileButton extends StatelessWidget {
  const ProfileButton({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthViewModel>().currentUser;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ProfileScreen())),
        child: CircleAvatar(
          backgroundColor: scheme.primaryContainer,
          child: Text(
            (user?.firstName.isNotEmpty ?? false)
                ? user!.firstName[0].toUpperCase()
                : '?',
            style: TextStyle(
                fontWeight: FontWeight.bold, color: scheme.primary),
          ),
        ),
      ),
    );
  }
}
