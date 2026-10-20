import 'package:mo7spa/features/vault/data/models/vault_entry.dart';

/// Result of a successful editor save (held in memory only).
class VaultSaved {
  final VaultListItem item;
  final VaultEntryBody body;
  final String? extraPassword;
  const VaultSaved(this.item, this.body, this.extraPassword);
}

/// What an entry screen tells the list: an updated or deleted entry.
class VaultChange {
  final VaultListItem? item;
  final String? deletedId;
  const VaultChange.updated(VaultListItem this.item) : deletedId = null;
  const VaultChange.deleted(String this.deletedId) : item = null;
}
