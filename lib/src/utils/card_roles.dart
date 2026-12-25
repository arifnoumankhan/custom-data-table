import '../models/mobile_layout.dart';
import '../models/table_column.dart';

/// Result of [resolveCardRoles]: which column plays which part on a card.
class CardRoles {
  const CardRoles({
    this.title,
    this.subtitle,
    this.chip,
    this.visibleDetails = const [],
    this.moreDetails = const [],
  });

  final TableColumn? title;
  final TableColumn? subtitle;
  final TableColumn? chip;

  /// Label / value rows always shown.
  final List<TableColumn> visibleDetails;

  /// Rows revealed by "Show N more".
  final List<TableColumn> moreDetails;
}

// `paid` only counts as a whole key (`paid`, `is_paid`): `total_paid` /
// `amount_paid` are money columns, not statuses.
final RegExp _statusLike = RegExp(
    r'(^|_)(status|state|stage|badge|approval)(_|$)|^(is_)?paid$');

/// snake_case a camelCase / kebab-case key so `paymentStatus`, `payment-status`
/// and `payment_status` all look the same.
String _snake(String key) => key
    .replaceAllMapped(
        RegExp(r'([a-z0-9])([A-Z])'), (m) => '${m[1]}_${m[2]}')
    .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')
    .toLowerCase();

/// True when [key] names a status-like column (status, payment_status, ...).
bool isStatusLikeKey(String key) => _statusLike.hasMatch(_snake(key));

/// Assigns card roles to [columns] (visible data columns in on-screen order,
/// system columns already removed).
///
/// 1. Explicit roles claim first; `hidden` columns are dropped everywhere;
///    the first explicit title / subtitle / chip wins.
/// 2. Title = first remaining auto column when none is explicit.
/// 3. Chip = explicit, else the first remaining auto column whose key looks
///    like a status (a column with a `customCellBuilder` is preferred).
/// 4. Subtitle = next remaining auto column when none is explicit and at least
///    3 auto columns are still free (fewer columns: the second stays a detail).
/// 5. Every other column is a detail; the first [visibleDetailCount] show
///    always, the rest sit under "Show N more".
CardRoles resolveCardRoles(
  List<TableColumn> columns, {
  int visibleDetailCount = 3,
}) {
  final cols = columns.where((c) => c.cardRole != CardColumnRole.hidden).toList();

  TableColumn? firstWith(CardColumnRole role) {
    for (final c in cols) {
      if (c.cardRole == role) return c;
    }
    return null;
  }

  var title = firstWith(CardColumnRole.title);
  var subtitle = firstWith(CardColumnRole.subtitle);
  var chip = firstWith(CardColumnRole.chip);

  // Columns still free for automatic assignment, in on-screen order.
  List<TableColumn> autos() => cols
      .where((c) =>
          c.cardRole == CardColumnRole.auto &&
          c != title &&
          c != subtitle &&
          c != chip)
      .toList();

  if (title == null) {
    final a = autos();
    if (a.isNotEmpty) title = a.first;
  }

  if (chip == null) {
    final matches = autos().where((c) => isStatusLikeKey(c.key)).toList();
    if (matches.isNotEmpty) {
      chip = matches.firstWhere((c) => c.customCellBuilder != null,
          orElse: () => matches.first);
    }
  }

  if (subtitle == null) {
    final a = autos();
    // Need the subtitle plus at least two details to be worth a subtitle.
    if (a.length >= 3) subtitle = a.first;
  }

  final details = cols
      .where((c) =>
          c != title &&
          c != subtitle &&
          c != chip)
      .toList();
  final n = visibleDetailCount < 0 ? 0 : visibleDetailCount;
  return CardRoles(
    title: title,
    subtitle: subtitle,
    chip: chip,
    visibleDetails: details.take(n).toList(),
    moreDetails: details.skip(n).toList(),
  );
}
