part of 'general_cubit.dart';

@immutable
class GeneralState {
  final ThemeModeEnum themeMode;
  final String locale;

  const GeneralState({required this.themeMode, required this.locale});

  GeneralState copyWith({ThemeModeEnum? themeMode, String? locale}) {
    return GeneralState(
      themeMode: themeMode ?? this.themeMode,
      locale: locale ?? this.locale,
    );
  }
}
