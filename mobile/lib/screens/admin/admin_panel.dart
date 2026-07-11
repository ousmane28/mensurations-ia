import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../profile_screen.dart';

/// Panneau admin : liste et suppression des utilisateurs.
class AdminPanel extends StatefulWidget {
  const AdminPanel({super.key});

  @override
  State<AdminPanel> createState() => _AdminPanelState();
}

class _AdminPanelState extends State<AdminPanel> {
  late Future<List<AppUser>> _usersFuture;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  void _loadUsers() {
    _usersFuture = context.read<AuthViewModel>().loadAllUsers();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthViewModel>();
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Administration'),
        actions: const [ProfileButton()],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(_loadUsers);
          await _usersFuture;
        },
        child: FutureBuilder<List<AppUser>>(
          future: _usersFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return ListView(children: [
                Padding(
                  padding: const EdgeInsets.all(40),
                  child: Center(
                      child: Text('${snapshot.error}',
                          style: TextStyle(color: scheme.error))),
                ),
              ]);
            }
            final users = snapshot.data ?? [];
            if (users.isEmpty) {
              return ListView(children: const [
                Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: Text('Aucun utilisateur inscrit')),
                ),
              ]);
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: users.length,
              itemBuilder: (_, i) {
                final user = users[i];
                final isTailor = user.role == UserRole.tailleur;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isTailor
                          ? scheme.tertiaryContainer
                          : scheme.primaryContainer,
                      child: Icon(
                          isTailor ? Icons.content_cut : Icons.person_outline,
                          size: 20),
                    ),
                    title: Text(user.fullName),
                    subtitle: Text(user.phone),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Chip(
                          label: Text(isTailor ? 'Tailleur' : 'Client',
                              style: const TextStyle(fontSize: 11)),
                          visualDensity: VisualDensity.compact,
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.red),
                          onPressed: () => _confirmDelete(context, auth, user),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
      BuildContext context, AuthViewModel auth, AppUser user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer cet utilisateur ?'),
        content: Text(
            '${user.fullName} (${user.phone}) et toutes ses mesures seront supprimés définitivement.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Colors.red, minimumSize: const Size(0, 40)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await auth.deleteUser(user.id);
      if (context.mounted) {
        setState(_loadUsers);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${user.fullName} supprimé')),
        );
      }
    }
  }
}
