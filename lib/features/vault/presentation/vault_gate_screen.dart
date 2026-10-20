import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/features/vault/data/vault_service.dart';
import 'package:mo7spa/features/vault/platform/vault_guard.dart';
import 'package:mo7spa/features/vault/presentation/vault_list_screen.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_routes.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_setup_flow.dart';

/// Entry point of the hidden vault: first-run setup, or on to the list.
class VaultGateScreen extends StatefulWidget {
  const VaultGateScreen({super.key});

  @override
  State<VaultGateScreen> createState() => _VaultGateScreenState();
}

class _VaultGateScreenState extends State<VaultGateScreen> {
  final _vault = locator<VaultService>();
  late final bool _setUp = _vault.isSetUp;

  @override
  void initState() {
    super.initState();
    if (_setUp) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openList());
    }
  }

  void _openList({bool fresh = false}) {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      vaultRoute<void>(
        'vault',
        (_) => VaultListScreen(initialItems: fresh ? const [] : null),
      ),
    );
  }

  void _lock() => popOutOfVault(context);

  @override
  Widget build(BuildContext context) {
    return VaultGuard(
      onLock: _lock,
      child: _setUp
          ? Scaffold(backgroundColor: appColors.scaffoldBackground)
          : VaultSetupFlow(onDone: () => _openList(fresh: true)),
    );
  }
}
