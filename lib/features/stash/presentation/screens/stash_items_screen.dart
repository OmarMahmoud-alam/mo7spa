import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/arabic_text.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/stash/data/models/stored_item_model.dart';
import 'package:mo7spa/features/stash/presentation/blocs/stash_cubit.dart';
import 'package:mo7spa/features/stash/presentation/widgets/stash_text.dart';

/// Every stored item, searchable and grouped by place.
class StashItemsScreen extends StatefulWidget {
  const StashItemsScreen({super.key});

  @override
  State<StashItemsScreen> createState() => _StashItemsScreenState();
}

class _StashItemsScreenState extends State<StashItemsScreen> {
  String _query = '';

  Future<void> _edit([StoredItemModel? item]) async {
    final cubit = context.read<StashCubit>();
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (_) => _ItemDialog(item: item),
    );
    if (result == null) return;
    final (n, l) = result;
    if (item == null) {
      await cubit.store(n, l);
    } else {
      await cubit.save(item.copyWith(name: n).moveTo(l, DateTime.now()));
    }
  }

  Future<void> _delete(StoredItemModel item) async {
    final cubit = context.read<StashCubit>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('مسح الحاجة'),
        content: Text(
          'هتمسح "${item.name}" (${StashText.where(item.location)}) من حاجاتك؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('لا'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('مسح', style: TextStyle(color: appColors.error)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await cubit.delete(item.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('اتمسح "${item.name}"'),
          persist: false,
          action: SnackBarAction(
            label: 'تراجع',
            onPressed: () => cubit.save(item),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<StashCubit>();
    final items = _query.trim().isEmpty
        ? cubit.state
        : {...cubit.search(_query), ...cubit.inLocation(_query)}.toList();

    // Group by normalized place, keeping the first spelling seen.
    final groups = <String, List<StoredItemModel>>{};
    final titles = <String, String>{};
    for (final i in items) {
      final key = ArabicText.key(StashText.where(i.location));
      groups.putIfAbsent(key, () => []).add(i);
      titles.putIfAbsent(key, () => StashText.where(i.location));
    }
    final now = DateTime.now();

    return Scaffold(
      backgroundColor: appColors.scaffoldBackground,
      appBar: AppBar(title: const Text('كل حاجاتي')),
      floatingActionButton: FloatingActionButton(
        heroTag: 'add_stash_item',
        onPressed: () => _edit(),
        child: const Icon(Icons.add_rounded),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        children: [
          TextField(
            decoration: const InputDecoration(
              hintText: 'دور على حاجة أو مكان',
              prefixIcon: Icon(Icons.search_rounded),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 16),
          if (items.isEmpty)
            EmptyState(
              icon: Icons.inventory_2_outlined,
              color: appColors.purple,
              title: _query.isEmpty ? 'مفيش حاجات متسجلة' : 'مفيش نتايج',
              message: _query.isEmpty
                  ? 'سجّل من الشات: "حطيت الباسبور في الدرج"'
                  : null,
            ),
          for (final entry in groups.entries) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 8, top: 4),
              child: Row(
                children: [
                  Icon(Icons.place_rounded, size: 18, color: appColors.purple),
                  const SizedBox(width: 6),
                  Text(
                    titles[entry.key]!,
                    style: TextStyles.font14BlackBold.copyWith(
                      color: appColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < entry.value.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: appColors.border),
                    ListTile(
                      onTap: () => _edit(entry.value[i]),
                      title: Text(
                        entry.value[i].name,
                        style: TextStyles.font14BlackBold.copyWith(
                          color: appColors.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        StashText.ago(entry.value[i].updatedAt, now),
                        style: TextStyles.font12BlackLight.copyWith(
                          color: appColors.textSecondary,
                        ),
                      ),
                      trailing: IconButton(
                        icon: Icon(
                          Icons.delete_outline,
                          color: appColors.textSecondary,
                        ),
                        onPressed: () => _delete(entry.value[i]),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}

/// Add/edit dialog. Owns its controllers so they are disposed only after the
/// dialog's closing animation, not while its text fields are still on screen.
class _ItemDialog extends StatefulWidget {
  final StoredItemModel? item;
  const _ItemDialog({this.item});

  @override
  State<_ItemDialog> createState() => _ItemDialogState();
}

class _ItemDialogState extends State<_ItemDialog> {
  late final _name = TextEditingController(text: widget.item?.name);
  late final _location = TextEditingController(text: widget.item?.location);

  @override
  void dispose() {
    _name.dispose();
    _location.dispose();
    super.dispose();
  }

  void _save() {
    final n = _name.text.trim();
    final l = _location.text.trim();
    if (n.isEmpty || l.isEmpty) return;
    Navigator.pop(context, (n, l));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.item == null ? 'حاجة جديدة' : 'تعديل'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            autofocus: widget.item == null,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: 'الحاجة'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _location,
            onSubmitted: (_) => _save(),
            decoration: const InputDecoration(
              labelText: 'مكانها',
              hintText: 'في الدولاب',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: _save,
          style: FilledButton.styleFrom(minimumSize: const Size(80, 40)),
          child: const Text('حفظ'),
        ),
      ],
    );
  }
}
