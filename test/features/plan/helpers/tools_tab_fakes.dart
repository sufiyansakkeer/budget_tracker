import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:monivo/features/currency_converter/data/repository/currency_converter_repository_impl.dart';
import 'package:monivo/features/currency_converter/domain/entities/converter_preferences.dart';
import 'package:monivo/features/currency_converter/domain/entities/exchange_rate.dart';
import 'package:monivo/features/currency_converter/domain/entities/exchange_rate_failure.dart';
import 'package:monivo/features/currency_converter/domain/usecases/converter_preferences_usecases.dart';
import 'package:monivo/features/currency_converter/domain/usecases/get_exchange_rate_usecase.dart';
import 'package:monivo/features/currency_converter/domain/usecases/get_supported_currencies_usecase.dart';
import 'package:monivo/features/currency_converter/presentation/bloc/currency_converter_bloc.dart';
import 'package:monivo/features/plan/presentation/pages/tools_tab_screen.dart';
import 'package:monivo/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:monivo/features/settings/presentation/bloc/settings_event.dart';
import 'package:monivo/features/settings/presentation/bloc/settings_state.dart';
import 'package:monivo/features/widgets/home_widget_shortcut.dart';

import '../../currency_converter/helpers/converter_fakes.dart';

/// Noon, local, so "today 12:00 PM" reads the same in every zone.
final DateTime toolsNoon = DateTime(2026, 9, 26, 12);

/// The converter as the Tools tab's goldens show it: $25 → ₹ at [rate],
/// fetched today at noon. [failWith] makes every network call fail;
/// [cached] is a rate already saved on the phone.
CurrencyConverterBloc toolsConverterBloc({
  String rate = '88.42',
  String amount = '25',
  ExchangeRateFailure? failWith,
  ExchangeRate? cached,
  String sourceCode = 'USD',
  String targetCode = 'INR',
  bool start = true,
}) {
  final local = FakeCurrencyLocalDataSource()
    ..preferences = ConverterPreferences(
      sourceCode: sourceCode,
      targetCode: targetCode,
      amountText: amount,
    );
  if (cached != null) local.rates[cached.id] = cached;
  final remote = FakeCurrencyRemoteDataSource(
    rates: {'USD_INR': rate, 'INR_USD': '0.01131'},
    clock: () => toolsNoon,
  )..failWith = failWith;
  final repository = CurrencyConverterRepositoryImpl(
    remoteDataSource: remote,
    localDataSource: local,
    clock: () => toolsNoon,
  );
  final bloc = CurrencyConverterBloc(
    getSupportedCurrencies: GetSupportedCurrenciesUseCase(
      repository: repository,
    ),
    getExchangeRate: GetExchangeRateUseCase(repository: repository),
    loadPreferences: LoadConverterPreferencesUseCase(repository: repository),
    savePreferences: SaveConverterPreferencesUseCase(repository: repository),
  );
  return start ? (bloc..add(const CurrencyConverterStarted())) : bloc;
}

class MockSettingsBloc extends MockBloc<SettingsEvent, SettingsState>
    implements SettingsBloc {
  /// Every event the screen sent.
  final List<SettingsEvent> added = [];

  @override
  void add(SettingsEvent event) => added.add(event);
}

/// A settings bloc that stays on [state].
MockSettingsBloc toolsSettingsBloc([
  SettingsState state = const SettingsState(status: SettingsStatus.loaded),
]) {
  final bloc = MockSettingsBloc();
  whenListen(bloc, const Stream<SettingsState>.empty(), initialState: state);
  return bloc;
}

/// The home-screen widget as a test wants it.
class FakeWidgetShortcut extends HomeWidgetShortcut {
  bool added;
  bool pinSupported;
  int pinRequests = 0;

  FakeWidgetShortcut({this.added = false, this.pinSupported = true});

  @override
  Future<bool> isAdded() async => added;

  @override
  Future<bool> canPin() async => pinSupported;

  @override
  Future<void> requestPin() async => pinRequests++;
}

/// The Tools tab with its two blocs, as Plan provides them.
Widget toolsTab({
  required CurrencyConverterBloc converter,
  required SettingsBloc settings,
  HomeWidgetShortcut? shortcut,
  String? budgetCurrency = 'INR',
}) => MultiBlocProvider(
  providers: [
    BlocProvider<CurrencyConverterBloc>.value(value: converter),
    BlocProvider<SettingsBloc>.value(value: settings),
  ],
  child: ToolsTabScreen(
    widgetShortcut: shortcut ?? FakeWidgetShortcut(),
    budgetCurrency: () async => budgetCurrency,
  ),
);
