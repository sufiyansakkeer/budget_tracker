/// How a tag is tidied, shown and compared.
///
/// Tags are shown with a "#" the app adds, so a tag is stored without one;
/// tags saved before that rule may still start with "#" or differ only in
/// case. Wherever a tag is shown, matched or checked for a duplicate, it
/// goes through [shown] or [key], so an old "#Work" and a new "work" read
/// and match as one tag. No stored tag is rewritten.
abstract final class ExpenseTag {
  /// The longest a new or changed tag may be, in characters.
  static const int maxLength = 30;

  /// The tag as shown after the app's "#" and as a new tag is saved: a
  /// leading "#" (or several) dropped, runs of spaces collapsed to one, and
  /// trimmed. "#work" → "work", "  Team   lunch " → "Team lunch".
  static String shown(String tag) => tag
      .trim()
      .replaceFirst(RegExp(r'^#+\s*'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  /// The tag with the app's "#": "#work", never "##work".
  static String label(String tag) => '#${shown(tag)}';

  /// What two tags are compared by: [shown], case ignored.
  static String key(String tag) => shown(tag).toLowerCase();

  /// Whether [a] and [b] are the same tag.
  static bool same(String a, String b) => key(a) == key(b);
}
