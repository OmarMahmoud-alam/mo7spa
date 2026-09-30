import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';

/// One option of a [MultiSelectDropdown].
class MultiSelectItem<T> {
  final T value;
  final String label;
  final Color? color;

  const MultiSelectItem(this.value, this.label, {this.color});
}

/// Dropdown-looking field that expands inline into a checkbox list.
/// An empty selection means "all" ([allLabel]).
class MultiSelectDropdown<T> extends StatefulWidget {
  final List<MultiSelectItem<T>> items;
  final Set<T> selected;
  final String allLabel;
  final ValueChanged<Set<T>> onChanged;

  const MultiSelectDropdown({
    super.key,
    required this.items,
    required this.selected,
    required this.allLabel,
    required this.onChanged,
  });

  @override
  State<MultiSelectDropdown<T>> createState() => _MultiSelectDropdownState<T>();
}

class _MultiSelectDropdownState<T> extends State<MultiSelectDropdown<T>> {
  bool _open = false;
  String _query = '';
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<MultiSelectItem<T>> get _visible {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return widget.items;
    return widget.items
        .where((i) => i.label.toLowerCase().contains(q))
        .toList();
  }

  void _toggle(T value) {
    final next = {...widget.selected};
    next.contains(value) ? next.remove(value) : next.add(value);
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final selectedItems = widget.items
        .where((i) => widget.selected.contains(i.value))
        .toList();
    final hasSelection = selectedItems.isNotEmpty;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: appColors.scaffoldBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _open || hasSelection ? appColors.primary : appColors.border,
          width: _open ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => setState(() {
              _open = !_open;
              if (!_open) {
                _query = '';
                _search.clear();
              }
            }),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: hasSelection
                        ? Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final i in selectedItems.take(3))
                                _SelectedTag(
                                  label: i.label,
                                  color: i.color ?? appColors.primary,
                                  onRemove: () => _toggle(i.value),
                                ),
                              if (selectedItems.length > 3)
                                _SelectedTag(
                                  label: "+${selectedItems.length - 3}",
                                  color: appColors.textSecondary,
                                ),
                            ],
                          )
                        : Text(
                            widget.allLabel,
                            style: TextStyles.font14BlackMedium.copyWith(
                              color: appColors.textPrimary,
                            ),
                          ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: appColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: _open ? _panel() : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  Widget _panel() {
    final visible = _visible;
    final allVisibleSelected =
        visible.isNotEmpty &&
        visible.every((i) => widget.selected.contains(i.value));
    return Column(
      children: [
        Divider(height: 1, color: appColors.border),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
          child: TextField(
            controller: _search,
            onChanged: (v) => setState(() => _query = v),
            style: TextStyles.font14BlackMedium.copyWith(
              color: appColors.textPrimary,
            ),
            decoration: InputDecoration(
              isDense: true,
              hintText: "بحث...",
              hintStyle: TextStyles.font14BlackMedium.copyWith(
                color: appColors.textSecondary,
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                size: 20,
                color: appColors.primary,
              ),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () => setState(() {
                        _query = '';
                        _search.clear();
                      }),
                    ),
              filled: true,
              fillColor: appColors.cardBackground,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: appColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: appColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: appColors.primary, width: 1.5),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          child: Row(
            children: [
              TextButton(
                onPressed: visible.isEmpty
                    ? null
                    : () {
                        final next = {...widget.selected};
                        for (final i in visible) {
                          allVisibleSelected
                              ? next.remove(i.value)
                              : next.add(i.value);
                        }
                        widget.onChanged(next);
                      },
                child: Text(
                  allVisibleSelected ? "إلغاء تحديد الكل" : "تحديد الكل",
                ),
              ),
              const Spacer(),
              if (widget.selected.isNotEmpty)
                TextButton(
                  onPressed: () => widget.onChanged(<T>{}),
                  child: Text("مسح", style: TextStyle(color: appColors.error)),
                ),
            ],
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 230),
          child: visible.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    _query.isEmpty ? "لا توجد عناصر" : "لا توجد نتائج",
                    style: TextStyles.font12BlackLight.copyWith(
                      color: appColors.textSecondary,
                    ),
                  ),
                )
              : ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(bottom: 8),
                  children: [for (final i in visible) _row(i)],
                ),
        ),
      ],
    );
  }

  Widget _row(MultiSelectItem<T> i) {
    final on = widget.selected.contains(i.value);
    final color = i.color ?? appColors.primary;
    return InkWell(
      onTap: () => _toggle(i.value),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: on ? color : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: on ? color : appColors.border,
                  width: 1.5,
                ),
              ),
              child: on
                  ? const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: Colors.white,
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            if (i.color != null) ...[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: i.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text(
                i.label,
                style: TextStyles.font14BlackMedium.copyWith(
                  color: appColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectedTag extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback? onRemove;

  const _SelectedTag({required this.label, required this.color, this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(10, 4, 6, 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyles.font12BlackBold.copyWith(color: color),
            ),
          ),
          if (onRemove != null) ...[
            const SizedBox(width: 4),
            GestureDetector(
              onTap: onRemove,
              child: Icon(Icons.close_rounded, size: 14, color: color),
            ),
          ] else
            const SizedBox(width: 4),
        ],
      ),
    );
  }
}
