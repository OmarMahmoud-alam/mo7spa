import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/vault/data/models/vault_entry.dart';
import 'package:mo7spa/features/vault/data/vault_service.dart';
import 'package:mo7spa/features/vault/platform/vault_guard.dart';
import 'package:mo7spa/features/vault/presentation/vault_editor_screen.dart';
import 'package:mo7spa/features/vault/presentation/vault_entry_screen.dart';
import 'package:mo7spa/features/vault/presentation/vault_settings_screen.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_change.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_password_sheet.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_routes.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_ui.dart';

const _me = 'أنا';

String ownerOf(VaultEntryHeader h) {
  final o = h.owner?.trim() ?? '';
  return o.isEmpty ? _me : o;
}

/// Titles of every entry. Asks the master password on open (unless the vault
/// was just created), reads the headers and wipes the key immediately.
class VaultListScreen extends StatefulWidget {
  /// Non-null when the vault is brand new (nothing to unlock).
  final List<VaultListItem>? initialItems;
  const VaultListScreen({super.key, this.initialItems});

  @override
  State<VaultListScreen> createState() => _VaultListScreenState();
}

class _VaultListScreenState extends State<VaultListScreen> {
  final _vault = locator<VaultService>();
  final _search = TextEditingController();
  List<VaultListItem>? _items;
  VaultEntryType? _type;
  String? _owner;
  bool _locked = false;

  @override
  void initState() {
    super.initState();
    _items = widget.initialItems == null ? null : [...widget.initialItems!];
    if (_items == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
  }

  @override
  void dispose() {
    _search.clear();
    _search.dispose();
    _items = null;
    super.dispose();
  }

  void _lock() {
    if (_locked) return;
    _locked = true;
    _search.clear();
    _items = null;
    popOutOfVault(context);
  }

  Future<void> _load() async {
    final u = await askVaultPassword(context, title: 'افتح الخزنة');
    if (!mounted) {
      u?.wipe();
      return;
    }
    if (u == null) {
      Navigator.of(context).maybePop();
      return;
    }
    try {
      final items = await _vault.readList(u);
      if (!mounted) return;
      setState(() => _items = items);
    } catch (_) {
      if (!mounted) return;
      vaultSnack(context, 'مقدرتش أفتح الخزنة');
      Navigator.of(context).maybePop();
    } finally {
      u.wipe();
    }
  }

  List<String> get _owners {
    final set = <String>{};
    for (final i in _items ?? const <VaultListItem>[]) {
      set.add(ownerOf(i.header));
    }
    return set.toList()..sort();
  }

  List<String> get _realOwners => _owners.where((o) => o != _me).toList();

  List<VaultListItem> get _visible {
    final q = _search.text.trim().toLowerCase();
    return [
      for (final i in _items ?? const <VaultListItem>[])
        if ((_type == null || i.header.type == _type) &&
            (_owner == null || ownerOf(i.header) == _owner) &&
            (q.isEmpty ||
                i.header.title.toLowerCase().contains(q) ||
                ownerOf(i.header).toLowerCase().contains(q)))
          i,
    ];
  }

  void _apply(VaultChange c) {
    if (!mounted || _items == null) return;
    setState(() {
      if (c.deletedId != null) {
        _items!.removeWhere((i) => i.id == c.deletedId);
      } else {
        final item = c.item!;
        _items!.removeWhere((i) => i.id == item.id);
        _items!.add(item);
        _items!.sort(
          (a, b) => b.header.updatedAt.compareTo(a.header.updatedAt),
        );
      }
    });
  }

  Future<void> _add() async {
    final type = await showVaultSheet<VaultEntryType>(
      context,
      (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SheetHandle(),
              const SheetHeader('إضافة إيه؟'),
              const SizedBox(height: 8),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final t in VaultEntryType.values)
                      ListTile(
                        leading: IconBadge(t.icon, appColors.primary, size: 40),
                        title: Text(t.arabicLabel),
                        onTap: () => Navigator.pop(ctx, t),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (type == null || !mounted) return;
    final saved = await Navigator.push<VaultSaved>(
      context,
      vaultRoute(
        'vault/editor',
        (_) => VaultEditorScreen.create(type: type, owners: _realOwners),
      ),
    );
    if (saved != null) _apply(VaultChange.updated(saved.item));
  }

  Future<void> _open(VaultListItem item) => Navigator.push(
    context,
    vaultRoute(
      'vault/entry',
      (_) =>
          VaultEntryScreen(item: item, owners: _realOwners, onChange: _apply),
    ),
  );

  Future<void> _settings() async {
    await Navigator.push(
      context,
      vaultRoute('vault/settings', (_) => const VaultSettingsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return VaultGuard(
      onLock: _lock,
      child: Scaffold(
        backgroundColor: appColors.scaffoldBackground,
        appBar: AppBar(
          title: const Text('الخزنة'),
          actions: [
            IconButton(
              tooltip: 'الإعدادات',
              icon: const Icon(LucideIcons.settings),
              onPressed: items == null ? null : _settings,
            ),
          ],
        ),
        floatingActionButton: items == null
            ? null
            : FloatingActionButton(
                tooltip: 'إضافة',
                onPressed: _add,
                child: const Icon(Icons.add),
              ),
        body: items == null
            ? const Center(child: CircularProgressIndicator())
            : items.isEmpty
            ? const EmptyState(
                icon: LucideIcons.vault,
                title: 'الخزنة فاضية',
                message:
                    'خزّن باسوردات، واي فاي، كروت، أكواد، وثائق، وأي حاجة '
                    'سرية. كله مشفّر على موبايلك. دوس + عشان تضيف.',
              )
            : _buildList(),
      ),
    );
  }

  Widget _buildList() {
    final visible = _visible;
    final owners = _owners;
    final types = {for (final i in _items!) i.header.type}.toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        TextField(
          controller: _search,
          autocorrect: false,
          enableSuggestions: false,
          enableIMEPersonalizedLearning: false,
          onChanged: (_) {
            VaultGuard.touch();
            setState(() {});
          },
          decoration: const InputDecoration(
            hintText: 'دوّر بالاسم أو صاحب الحاجة',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _chip('الكل', _type == null, () => setState(() => _type = null)),
              for (final t in types)
                _chip(
                  t.arabicLabel,
                  _type == t,
                  () => setState(() => _type = _type == t ? null : t),
                ),
            ],
          ),
        ),
        if (owners.length > 1)
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final o in owners)
                  _chip(
                    o,
                    _owner == o,
                    () => setState(() => _owner = _owner == o ? null : o),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        if (visible.isEmpty)
          Padding(
            padding: const EdgeInsets.all(32),
            child: Center(
              child: Text(
                'مفيش نتايج',
                style: TextStyles.font14BlackRegular.copyWith(
                  color: appColors.textSecondary,
                ),
              ),
            ),
          ),
        for (final i in visible)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              padding: const EdgeInsets.all(12),
              onTap: () => _open(i),
              child: Row(
                children: [
                  IconBadge(i.header.type.icon, appColors.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(i.header.title, style: TextStyles.font16BlackBold),
                        const SizedBox(height: 2),
                        Text(
                          ownerOf(i.header),
                          style: TextStyles.font12BlackLight.copyWith(
                            color: appColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (i.hasExtraLock)
                    Icon(
                      LucideIcons.lock,
                      size: 18,
                      color: appColors.textSecondary,
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
    padding: const EdgeInsetsDirectional.only(end: 8),
    child: ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    ),
  );
}
