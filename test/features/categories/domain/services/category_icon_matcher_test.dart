import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/categories/domain/entities/category_catalog.dart';
import 'package:monivo/features/categories/domain/services/category_icon_matcher.dart';

/// Names a person might type, in English, Hinglish, Hindi and Arabic, and
/// the traps (Cart, Pet food, Business, Car loan), with the spec's answers:
/// the best three as key:score, then the picker's four suggestions. A name
/// ending in * is matched while still being typed.
const _cases = <(String, List<String>, List<String>)>[
  ("Food", ["restaurant:3"], ["restaurant"]),
  ("Groceries", ["local_grocery_store:3"], ["local_grocery_store"]),
  (
    "Grocery shopping",
    ["local_grocery_store:3", "shopping_bag:3"],
    ["local_grocery_store", "shopping_bag"],
  ),
  ("Milk", ["local_grocery_store:3"], ["local_grocery_store"]),
  ("Vegetables", ["local_grocery_store:3"], ["local_grocery_store"]),
  ("Sabzi", ["local_grocery_store:3"], ["local_grocery_store"]),
  ("सब्ज़ी", ["local_grocery_store:3"], ["local_grocery_store"]),
  ("खाना", ["restaurant:3"], ["restaurant"]),
  ("Khana", ["restaurant:3"], ["restaurant"]),
  ("طعام", ["restaurant:3"], ["restaurant"]),
  ("خضار", ["local_grocery_store:3"], ["local_grocery_store"]),
  ("Lunch with team", ["restaurant:3"], ["restaurant"]),
  ("Swiggy orders", ["fastfood:3"], ["fastfood"]),
  ("Chai", ["local_cafe:3"], ["local_cafe"]),
  ("Coffee", ["local_cafe:3"], ["local_cafe"]),
  ("Petrol", ["local_gas_station:3"], ["local_gas_station"]),
  ("पेट्रोल", ["local_gas_station:3"], ["local_gas_station"]),
  (
    "Gas",
    ["local_gas_station:2", "receipt_long:2"],
    ["local_gas_station", "receipt_long"],
  ),
  ("Car", ["directions_car:3"], ["directions_car"]),
  (
    "Car loan",
    ["payments:4", "directions_car:3"],
    ["payments", "directions_car"],
  ),
  (
    "Car service",
    ["construction:4", "directions_car:3"],
    ["construction", "directions_car"],
  ),
  ("Cart", ["shopping_cart:3"], ["shopping_cart"]),
  ("Pet food", ["restaurant:3", "pets:3"], ["restaurant", "pets"]),
  ("Pets", ["pets:3"], ["pets"]),
  ("Petrol pump", ["local_gas_station:3"], ["local_gas_station"]),
  ("Bus pass", ["directions_bus:3"], ["directions_bus"]),
  ("Business", ["work:3"], ["work"]),
  ("Metro card", ["train:3"], ["train"]),
  (
    "Commute",
    ["route:3", "auto_rickshaw:2", "directions_car:2"],
    ["route", "auto_rickshaw", "directions_car", "directions_bus"],
  ),
  ("Auto", ["auto_rickshaw:3"], ["auto_rickshaw"]),
  ("Office", ["work:3"], ["work"]),
  ("Flights", ["flight:3"], ["flight"]),
  ("Hotel stays", ["hotel:3"], ["hotel"]),
  ("Rent", ["home:3"], ["home"]),
  ("किराया", ["home:3"], ["home"]),
  ("Kiraya", ["home:3"], ["home"]),
  ("إيجار", ["home:3"], ["home"]),
  ("House rent", ["home:3"], ["home"]),
  ("Home loan", ["payments:4"], ["payments"]),
  ("EMI", ["payments:3"], ["payments"]),
  (
    "Electricity bill",
    ["receipt_long:3", "electric_bolt:3"],
    ["receipt_long", "electric_bolt"],
  ),
  ("Water", ["water_drop:3"], ["water_drop"]),
  ("Internet", ["wifi:3"], ["wifi"]),
  ("Mobile recharge", ["phone_android:3"], ["phone_android"]),
  ("Netflix", ["subscriptions:3"], ["subscriptions"]),
  ("Insurance", ["favorite:2"], ["favorite"]),
  ("Medical", ["favorite:3"], ["favorite"]),
  ("Medicines", ["medication:3"], ["medication"]),
  ("Doctor visits", ["favorite:3"], ["favorite"]),
  ("Gym", ["fitness_center:3"], ["fitness_center"]),
  ("Salon", ["spa:3"], ["spa"]),
  ("Kids school fees", ["school:3", "child_care:3"], ["school", "child_care"]),
  ("Tuition", ["school:3"], ["school"]),
  ("Gifts", ["card_giftcard:3"], ["card_giftcard"]),
  ("Wedding", ["celebration:3"], ["celebration"]),
  ("Donations", ["volunteer_activism:3"], ["volunteer_activism"]),
  ("Salary", ["account_balance_wallet:3"], ["account_balance_wallet"]),
  ("Savings", ["savings:3"], ["savings"]),
  ("Zumba class", [], []),
  ("Misc", ["help_outline:3"], ["help_outline"]),
  ("Train ticket", ["train:3", "movie:2"], ["train", "movie"]),
  ("Movie ticket", ["movie:3"], ["movie"]),
  ("Ticket", ["movie:2"], ["movie"]),
  (
    "House help",
    ["cleaning_services:4", "home:3"],
    ["cleaning_services", "home"],
  ),
  ("Maid", ["cleaning_services:3"], ["cleaning_services"]),
  ("Bai", ["cleaning_services:3"], ["cleaning_services"]),
  ("Bike service", ["construction:4", "route:2"], ["construction", "route"]),
  ("Stationery", ["school:3"], ["school"]),
  (
    "Credit card",
    ["payments:4", "receipt_long:4"],
    ["payments", "receipt_long"],
  ),
  (
    "Credit card bill",
    ["receipt_long:5", "payments:4"],
    ["receipt_long", "payments"],
  ),
  ("LPG", ["receipt_long:3"], ["receipt_long"]),
  (
    "Gas cylinder",
    ["receipt_long:3", "local_gas_station:2"],
    ["receipt_long", "local_gas_station"],
  ),
  ("सब्ज़ियाँ", ["local_grocery_store:3"], ["local_grocery_store"]),
  ("दूध", ["local_grocery_store:3"], ["local_grocery_store"]),
  ("राशन", ["local_grocery_store:3"], ["local_grocery_store"]),
  ("الإيجار", ["home:3"], ["home"]),
  ("الطعام", ["restaurant:3"], ["restaurant"]),
  ("Café", ["local_cafe:3"], ["local_cafe"]),
  ("Crèche", ["child_care:3"], ["child_care"]),
  ("Pâtisserie", ["restaurant:3"], ["restaurant"]),
  ("Uber rides", ["directions_car:3"], ["directions_car"]),
  ("Ola", ["directions_car:3"], ["directions_car"]),
  ("Diesel", ["local_gas_station:3"], ["local_gas_station"]),
  ("Medicine", ["medication:3"], ["medication"]),
  ("Pharmacy", ["medication:3"], ["medication"]),
  ("Vet", ["pets:3"], ["pets"]),
  ("Birthday gifts", ["card_giftcard:3"], ["card_giftcard"]),
  ("Zakat", ["volunteer_activism:3"], ["volunteer_activism"]),
  (
    "Diwali shopping",
    ["shopping_bag:3", "celebration:3"],
    ["shopping_bag", "celebration"],
  ),
  ("Dentist", ["favorite:3"], ["favorite"]),
  (
    "Car insurance",
    ["directions_car:4", "receipt_long:4", "favorite:2"],
    ["directions_car", "receipt_long", "favorite"],
  ),
  ("Late fee", ["school:2"], ["school"]),
  ("Dhobi", ["cleaning_services:3"], ["cleaning_services"]),
  ("Brunch", ["restaurant:3"], ["restaurant"]),
  ("दवाइयाँ", ["medication:3"], ["medication"]),
  ("المطاعم", ["restaurant:3"], ["restaurant"]),
  ("مواصلات", ["route:3"], ["route"]),
  (
    "Comm*",
    ["auto_rickshaw:1", "directions_car:1", "directions_bus:1"],
    ["auto_rickshaw", "directions_car", "directions_bus", "train"],
  ),
  ("Petr*", ["local_gas_station:1"], ["local_gas_station"]),
  ("Medic*", ["favorite:1", "medication:1"], ["favorite", "medication"]),
  ("Groc*", ["local_grocery_store:1"], ["local_grocery_store"]),
];

void main() {
  group('CategoryIconMatcher', () {
    for (final (name, best, suggested) in _cases) {
      test(name, () {
        final typing = name.endsWith('*');
        final typed = typing ? name.substring(0, name.length - 1) : name;
        expect([
          for (final m in CategoryIconMatcher.match(
            typed,
            typing: typing,
          ).take(3))
            '${m.key}:${m.score}',
        ], best);
        expect(CategoryIconMatcher.suggest(typed), suggested);
      });
    }

    test('folds accents, the nukta and Arabic letter forms', () {
      expect(CategoryIconMatcher.fold('Café'), 'cafe');
      expect(CategoryIconMatcher.fold('सब्ज़ी'), 'सब्जी');
      expect(CategoryIconMatcher.fold('إيجار'), 'ايجار');
    });

    test('only orders: an empty name suggests nothing', () {
      expect(CategoryIconMatcher.suggest(''), isEmpty);
      expect(CategoryIconMatcher.suggest('   '), isEmpty);
    });

    test('every suggested key is in the catalogue', () {
      for (final (name, _, suggested) in _cases) {
        for (final key in suggested) {
          expect(CategoryCatalog.isKnownIcon(key), isTrue, reason: name);
        }
      }
    });
  });
}
