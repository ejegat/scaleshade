/// Kinds of consumables (brick 10d, docs/specs_decalques.md §6): gloss
/// varnish, matt varnish and decal softener are generic needs of a kit with
/// decals, met by any product of the kind in stock, whatever its brand.
library;

import '../../core/database/app_database.dart';
import '../../core/utils/text_search.dart';
import 'pot_count.dart';

/// The kinds a kit with decals needs, in session order.
const decalSupplyKinds = [
  ConsumableKind.glossVarnish,
  ConsumableKind.mattVarnish,
  ConsumableKind.decalSoftener,
];

extension ConsumableKindText on ConsumableKind {
  /// « Vernis brillant »; « Aucun » for [ConsumableKind.none].
  String get label => switch (this) {
    ConsumableKind.none => 'Aucun',
    ConsumableKind.glossVarnish => 'Vernis brillant',
    ConsumableKind.mattVarnish => 'Vernis mat',
    ConsumableKind.decalSoftener => 'Assouplissant',
  };

  /// « assouplissant », inside a sentence.
  String get lowerLabel => label.toLowerCase();

  /// The shopping line of a generic need: « Assouplissant (au choix) ».
  String get genericLabel => '$label (au choix)';

  /// Products of the kind, as examples on the shopping line.
  String get examples => switch (this) {
    ConsumableKind.none => '',
    ConsumableKind.glossVarnish => 'Tamiya X-22, Mr. Hobby GX100…',
    ConsumableKind.mattVarnish => 'Tamiya XF-86, Vallejo 70.520…',
    ConsumableKind.decalSoftener => 'Micro Sol, Mr. Mark Softer…',
  };
}

/// The kind whose [ConsumableKindText.genericLabel] is [label] (case and
/// accents ignored); null for any other name.
ConsumableKind? genericKindOf(String? label) {
  if (label == null) return null;
  final key = searchKey(label);
  for (final kind in decalSupplyKinds) {
    if (searchKey(kind.genericLabel) == key) return kind;
  }
  return null;
}

/// The consumable that meets a need of [kind]: one of the kind with a pot,
/// else one of the kind at 0 pot (« vide »), else null.
StockItem? supplyOf(ConsumableKind kind, List<StockItem> consumables) {
  final ofKind = [
    for (final c in consumables)
      if (c.consumableKind == kind) c,
  ];
  return ofKind.where(hasPot).firstOrNull ?? ofKind.firstOrNull;
}
