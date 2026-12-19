/// One icon a typed name fits, and how well.
class IconMatch {
  /// The stored icon key.
  final String key;

  /// 4 (or a phrase's own higher weight) a phrase, 3 a whole word, 2 a
  /// weaker fit or a word starting with a long term, 1 a word still being
  /// typed.
  final int score;

  /// The term that matched, folded.
  final String term;

  const IconMatch(this.key, this.score, this.term);

  @override
  String toString() => 'IconMatch($key, $score, $term)';
}

/// Orders the icon picker's suggestions for a category's name: the icons
/// that fit it come first. It only orders; it never chooses an icon.
///
/// Each icon has terms in English, Hinglish, Hindi and Arabic. A term
/// scores 3 on a whole-word match; "term:2" is a weaker fit (Commute also
/// fits a bus). A term with a space is a phrase and scores 4 (Car loan is
/// EMI, not the car). Terms of 4 letters or fewer match whole words only
/// (car is not cart, pet is not petrol, bus is not business). Longer terms
/// also match a word that starts with them (medicine, medicines) and, while
/// typing, a last word of 4 letters or more that starts a term (petr,
/// petrol: score 1). Plurals in -s, -es and -ies are read as the singular.
abstract final class CategoryIconMatcher {
  /// Terms per icon key, in the order ties are broken. "_" joins a phrase.
  static const Map<String, String> _terms = {
    'restaurant':
        'food lunch dinner breakfast restaurant eat eating meal dining brunch dhaba tiffin bakery patisserie khana مطاعم खाना भोजन طعام أكل مطعم',
    'help_outline': 'misc miscellaneous sundry sundries',
    'fastfood':
        'burger pizza takeaway swiggy zomato fries snack junk fast_food',
    'local_cafe': 'coffee cafe café chai tea starbucks चाय قهوة',
    'local_grocery_store':
        'grocery groceries vegetable veggies kirana supermarket milk fruit ration provisions sabzi sabji सब्जी किराना दूध राशन फल خضار بقالة حليب',
    'shopping_cart': 'cart',
    'shopping_bag': 'shopping shop mall amazon flipkart खरीदारी تسوق',
    'checkroom':
        'clothes clothing kurta dress shoes apparel fashion कपड़े ملابس',
    'local_gas_station': 'fuel petrol diesel gas:2 cng पेट्रोल डीजल بنزين وقود',
    'auto_rickshaw': 'auto rickshaw autorickshaw tuk commute:2 ऑटो रिक्शा',
    'directions_car':
        'car cab taxi uber ola parking toll commute:2 car_insurance',
    'directions_bus': 'bus commute:2',
    'train': 'train metro rail railway local commute:2',
    'flight': 'flight plane air airfare airline',
    'route': 'travel trip commute journey transport bike:2 यात्रा سفر مواصلات',
    'hotel': 'hotel hostel stay airbnb lodging oyo',
    'home': 'rent house flat apartment pg kiraya किराया إيجار ايجار',
    'payments':
        'emi loan instalment installment mortgage car_loan home_loan bike_loan credit_card qist किस्त قسط',
    'receipt_long':
        'bill utilities utility invoice gas:2 lpg cylinder credit_card credit_card_bill:5 car_insurance बिल فاتورة فواتير',
    'electric_bolt': 'electricity power current bijli बिजली كهرباء',
    'water_drop': 'water पानी ماء مياه',
    'wifi': 'internet wifi broadband data',
    'phone_android': 'phone mobile recharge postpaid prepaid फोन هاتف جوال',
    'subscriptions': 'subscription netflix ott spotify hotstar prime',
    'construction':
        'repair plumber electrician maintenance service:2 bike_service car_service',
    'cleaning_services':
        'cleaning maid laundry dhobi ironing housekeeping house_help bai kaamwali',
    'movie': 'movie film cinema ticket:2 show',
    'music_note': 'music concert',
    'sports_esports': 'game gaming playstation xbox',
    'fitness_center': 'gym fitness yoga sport',
    'spa': 'spa salon massage haircut beauty parlour',
    'favorite':
        'health doctor medical clinic dental dentist insurance:2 डॉक्टर طبيب صحة',
    'local_hospital': 'hospital surgery',
    'medication':
        'medicine pharmacy chemist tablet dawai दवा दवाई دواء أدوية صيدلية',
    'school':
        'education school college fee:2 fees:2 tuition course book university stationery stationary स्कूल पढ़ाई مدرسة مدارس',
    'child_care': 'kid kids child children baby daycare creche',
    'pets': 'pet dog cat vet',
    'card_giftcard': 'gift present birthday',
    'celebration': 'party celebration wedding festival diwali eid',
    'volunteer_activism': 'charity donation zakat temple church',
    'work': 'work business office',
    'laptop': 'laptop computer electronics gadget',
    'account_balance_wallet': 'salary income wage paycheck adjustment',
    'savings': 'saving savings invest investment sip gold:2 fd mutual_fund',
  };

  static final List<({String key, String term, int weight})> _lexicon = [
    for (final MapEntry(:key, :value) in _terms.entries)
      for (final raw in value.split(' '))
        (
          key: key,
          term: fold(raw.split(':').first.replaceAll('_', ' ')),
          weight: raw.contains(':') ? int.parse(raw.split(':').last) : 3,
        ),
  ];

  static final List<String> _order = _terms.keys.toList(growable: false);

  static final RegExp _split = RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true);

  /// [name] in the form terms are compared in: lower case, Latin accents
  /// dropped (Café is cafe), the Devanagari nukta dropped (सब्ज़ी is
  /// सब्जी), Arabic alef forms and tā marbūṭa folded.
  static String fold(String text) {
    final out = StringBuffer();
    for (final rune in text.toLowerCase().runes) {
      if (rune == 0x093C) continue; // combining nukta
      final folded = _foldRune[rune];
      if (folded != null) {
        out.write(folded);
      } else {
        out.writeCharCode(rune);
      }
    }
    return out.toString();
  }

  static final Map<int, String> _foldRune = {
    for (final (from, to) in const [
      ('àáâãäåāăą', 'a'),
      ('çćčĉ', 'c'),
      ('ďđ', 'd'),
      ('èéêëēĕėęě', 'e'),
      ('ĝğġģ', 'g'),
      ('ìíîïĩīĭįı', 'i'),
      ('ñńņňṅ', 'n'),
      ('òóôõöøōŏő', 'o'),
      ('ŕřṛ', 'r'),
      ('śŝşšṣ', 's'),
      ('ţťṭ', 't'),
      ('ùúûüũūŭůűų', 'u'),
      ('ýÿŷ', 'y'),
      ('źżž', 'z'),
      ('ł', 'l'),
      ('ḥ', 'h'),
      // Devanagari letters with a nukta, precomposed.
      ('ऩ', 'न'),
      ('ऱ', 'र'),
      ('ऴ', 'ळ'),
      ('क़', 'क'),
      ('ख़', 'ख'),
      ('ग़', 'ग'),
      ('ज़', 'ज'),
      ('ड़', 'ड'),
      ('ढ़', 'ढ'),
      ('फ़', 'फ'),
      ('य़', 'य'),
      // Arabic: alef with hamza or madda is alef; tā marbūṭa is hā.
      ('إأآ', 'ا'),
      ('ة', 'ه'),
    ])
      for (final r in from.runes) r: to,
  };

  static List<String> _words(String text) =>
      fold(text).split(_split).where((w) => w.isNotEmpty).toList();

  /// A typed word and the singulars it may stand for: English -ies, -es,
  /// -s; Hindi -ियाँ and -इयाँ (सब्जियाँ, दवाइयाँ); the Arabic article ال
  /// (الإيجار is إيجار).
  static List<String> _forms(String w) => [
    w,
    if (w.endsWith('ies')) '${w.substring(0, w.length - 3)}y',
    if (w.endsWith('es')) w.substring(0, w.length - 2),
    if (w.endsWith('s')) w.substring(0, w.length - 1),
    if (_hindiIya.hasMatch(w)) w.replaceFirst(_hindiIya, 'ी'),
    if (_hindiIa.hasMatch(w)) w.replaceFirst(_hindiIa, 'ई'),
    if (w.startsWith('ال') && w.length > 3) w.substring(2),
  ];

  static final RegExp _hindiIya = RegExp(r'ियाँ$|ियां$');
  static final RegExp _hindiIa = RegExp(r'इयाँ$|इयां$');

  /// The icons [name] fits, best first; ties go to the earlier icon.
  /// [typing]: the last word may still be half typed.
  static List<IconMatch> match(String name, {bool typing = false}) {
    final words = _words(name);
    if (words.isEmpty) return const [];
    final joined = ' ${words.join(' ')} ';
    final best = <String, IconMatch>{};
    void put(String key, int score, String term) {
      final had = best[key];
      if (had == null || had.score < score) {
        best[key] = IconMatch(key, score, term);
      }
    }

    for (final (:key, :term, :weight) in _lexicon) {
      if (term.contains(' ')) {
        if (joined.contains(' $term ')) put(key, weight < 4 ? 4 : weight, term);
        continue;
      }
      for (var i = 0; i < words.length; i++) {
        final w = words[i];
        if (_forms(w).contains(term)) {
          put(key, weight, term);
        } else if (term.length >= 5 && w.startsWith(term)) {
          put(key, weight < 2 ? weight : 2, term);
        } else if (typing &&
            i == words.length - 1 &&
            w.length >= 4 &&
            term.length > w.length &&
            term.startsWith(w)) {
          put(key, 1, term);
        }
      }
    }
    return best.values.toList()..sort(
      (a, b) => b.score != a.score
          ? b.score - a.score
          : _order.indexOf(a.key) - _order.indexOf(b.key),
    );
  }

  /// The [count] icons that fit [name] best, as it is being typed.
  static List<String> suggest(String name, {int count = 4}) => [
    for (final m in match(name, typing: true).take(count)) m.key,
  ];
}
