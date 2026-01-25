import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:mo7spa/core/services/storage_service.dart' hide ThemeMode;
import 'package:mo7spa/core/utils/locator.dart';

import '../localization/localization_helper.dart';

part 'general_state.dart';

class GeneralCubit extends Cubit<GeneralState> {
  GeneralCubit()
    : super(
        GeneralState(
          themeMode: ThemeModeEnum.system,
          locale: LocalizationHelper.currentLocalName,
        ),
      ) {
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final isDark = await locator<StorageService>().getTheme();
    emit(state.copyWith(themeMode: isDark));
  }

  static GeneralCubit get(BuildContext context) =>
      BlocProvider.of<GeneralCubit>(context);

  void changeAppTheme(ThemeModeEnum themeMode) {
    emit(state.copyWith(themeMode: themeMode));
    locator<StorageService>().setTheme(themeMode: themeMode);
  }

  void changeLocale(String localeName) {
    if (state.locale == localeName) return;

    LocalizationHelper.setLocale(localeName);
    emit(state.copyWith(locale: LocalizationHelper.currentLocalName));
  }
}
