import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/general/general_cubit.dart';
import 'package:mo7spa/core/services/storage_service.dart';

/// فاتح / داكن / حسب الجهاز.
class ThemeModeSelector extends StatelessWidget {
  const ThemeModeSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final mode = context.select((GeneralCubit c) => c.state.themeMode);
    final selected = mode == ThemeModeEnum.islamic ? ThemeModeEnum.light : mode;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: SizedBox(
        width: double.infinity,
        child: SegmentedButton<ThemeModeEnum>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(
              value: ThemeModeEnum.light,
              icon: Icon(Icons.light_mode_outlined),
              label: Text('فاتح'),
            ),
            ButtonSegment(
              value: ThemeModeEnum.dark,
              icon: Icon(Icons.dark_mode_outlined),
              label: Text('داكن'),
            ),
            ButtonSegment(
              value: ThemeModeEnum.system,
              icon: Icon(Icons.brightness_auto_outlined),
              label: Text('حسب الجهاز'),
            ),
          ],
          selected: {selected},
          onSelectionChanged: (s) =>
              context.read<GeneralCubit>().changeAppTheme(s.first),
        ),
      ),
    );
  }
}
