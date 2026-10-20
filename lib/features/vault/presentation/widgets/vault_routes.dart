import 'package:flutter/material.dart';
import 'package:mo7spa/features/vault/presentation/vault_session.dart';

/// Every vault route (screens, sheets, dialogs) is named with this prefix so
/// a lock can pop them all in one go.
const vaultRoutePrefix = 'vault';

Route<T> vaultRoute<T>(String name, WidgetBuilder builder) =>
    MaterialPageRoute<T>(
      settings: RouteSettings(name: name),
      builder: builder,
    );

bool _isVault(Route<dynamic> r) =>
    (r.settings.name ?? '').startsWith(vaultRoutePrefix);

/// Closes the vault session (wipes the key) and pops back to the first
/// non-vault route. Safe to call repeatedly.
void popOutOfVault(BuildContext context) {
  VaultSession.instance.close();
  if (!context.mounted) return;
  Navigator.popUntil(context, (r) => !_isVault(r));
}

/// Bottom sheet that locking can close (route name starts with `vault`).
Future<T?> showVaultSheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      routeSettings: const RouteSettings(name: 'vault/sheet'),
      builder: builder,
    );

Future<T?> showVaultDialog<T>(BuildContext context, WidgetBuilder builder) =>
    showDialog<T>(
      context: context,
      routeSettings: const RouteSettings(name: 'vault/dialog'),
      builder: builder,
    );
