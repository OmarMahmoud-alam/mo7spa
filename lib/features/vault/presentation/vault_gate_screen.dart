import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/features/vault/data/vault_service.dart';
import 'package:mo7spa/features/vault/platform/vault_guard.dart';
import 'package:mo7spa/features/vault/presentation/vault_list_screen.dart';
import 'package:mo7spa/features/vault/presentation/vault_session.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_password_sheet.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_routes.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_setup_flow.dart';

/// Entry point of the hidden vault: first-run setup, or the one master
/// password prompt that opens the session and leads to the list.
class VaultGateScreen extends StatefulWidget {
  const VaultGateScreen({super.key});

  @override
  State<VaultGateScreen> createState() => _VaultGateScreenState();
}

class _VaultGateScreenState extends State<VaultGateScreen> {
  final _vault = locator<VaultService>();
  late final bool _setUp = _vault.isSetUp;
  bool _handedOver = false;

  @override
  void initState() {
    super.initState();
    if (_setUp) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
    }
  }

  @override
  void dispose() {
    // Once the list took over, it owns the session.
    if (!_handedOver) VaultSession.instance.close();
    super.dispose();
  }

  Future<void> _unlock() async {
    final u = await askVaultPassword(context, title: 'افتح الخزنة');
    if (!mounted) {
      u?.wipe();
      return;
    }
    if (u == null) {
      Navigator.of(context).maybePop();
      return;
    }
    VaultSession.instance.open(u);
    _openList();
  }

  void _openList({bool fresh = false}) {
    if (!mounted) return;
    _handedOver = true;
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
