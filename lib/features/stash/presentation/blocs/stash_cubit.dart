import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import 'package:mo7spa/core/utils/arabic_text.dart';
import 'package:mo7spa/features/stash/data/models/stored_item_model.dart';
import 'package:mo7spa/features/stash/data/repositories/stored_item_repository.dart';

/// Stored items, most recently updated first.
class StashCubit extends Cubit<List<StoredItemModel>> {
  final StoredItemRepository _repo;
  final DateTime Function() _now;

  StashCubit({required StoredItemRepository repo, DateTime Function()? now})
    : _repo = repo,
      _now = now ?? DateTime.now,
      super(const []);

  void load() {
    final items = _repo.getAll()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    emit(items);
  }

  /// Saves [item] at [location]. An item with the same name is moved instead
  /// of duplicated. Returns (saved, previous) — previous is null for new
  /// items and lets the UI undo.
  Future<(StoredItemModel, StoredItemModel?)> store(
    String item,
    String location,
  ) async {
    final existing = exactMatch(item);
    final now = _now();
    if (existing != null) {
      final moved = existing.moveTo(location.trim(), now);
      await _repo.update(moved.id, moved);
      load();
      return (moved, existing);
    }
    final created = StoredItemModel(
      id: const Uuid().v4(),
      name: item.trim(),
      location: location.trim(),
      createdAt: now,
      updatedAt: now,
    );
    await _repo.add(created);
    load();
    return (created, null);
  }

  Future<void> save(StoredItemModel item) async {
    await _repo.update(item.id, item);
    load();
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    load();
  }

  StoredItemModel? exactMatch(String name) {
    final key = ArabicText.key(name);
    for (final i in state) {
      if (ArabicText.key(i.name) == key) return i;
    }
    return null;
  }

  /// Items matching [query], best first.
  List<StoredItemModel> search(String query) {
    final q = ArabicText.key(query);
    if (q.isEmpty) return const [];
    final scored = <(StoredItemModel, int)>[];
    for (final item in state) {
      final s = _score(q, ArabicText.key(item.name));
      if (s > 0) scored.add((item, s));
    }
    scored.sort((a, b) => b.$2.compareTo(a.$2));
    return [for (final s in scored) s.$1];
  }

  /// Items whose location matches [location] ("في الدولاب" → الدولاب).
  List<StoredItemModel> inLocation(String location) {
    final words = ArabicText.key(location).split(' ');
    const preps = {'في', 'ف', 'جوه', 'جوا', 'تحت', 'فوق', 'علي', 'ع', 'عند'};
    final q = words.where((w) => !preps.contains(w)).join(' ');
    if (q.isEmpty) return const [];
    return state.where((i) {
      final loc = ArabicText.key(i.location);
      return loc.contains(q) || _score(q, loc) >= 60;
    }).toList();
  }

  static int _score(String q, String name) {
    if (q == name) return 100;
    if (name.startsWith(q) || q.startsWith(name)) return 85;
    if (name.contains(q) || q.contains(name)) return 75;
    final qw = q.split(' ').toSet();
    final nw = name.split(' ').toSet();
    if (qw.intersection(nw).isNotEmpty) return 65;
    // Small typos from speech recognition: allow ~1 edit per 4 letters.
    for (final a in qw) {
      for (final b in nw) {
        if (a.length < 3 || b.length < 3) continue;
        final d = ArabicText.distance(a, b);
        if (d <= (a.length / 4).ceil()) return 60 - d;
      }
    }
    return 0;
  }
}
