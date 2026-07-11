import 'package:flutter/material.dart';

import '../../models/app_user.dart';

/// Demande le role (client ou tailleur) avant de continuer avec Google,
/// necessaire car un compte Google simule n'a pas encore de role connu.
Future<String?> pickRoleForGoogle(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Continuer en tant que',
                style: Theme.of(ctx)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Client'),
              onTap: () => Navigator.pop(ctx, UserRole.client),
            ),
            ListTile(
              leading: const Icon(Icons.content_cut),
              title: const Text('Tailleur'),
              onTap: () => Navigator.pop(ctx, UserRole.tailleur),
            ),
          ],
        ),
      ),
    ),
  );
}
