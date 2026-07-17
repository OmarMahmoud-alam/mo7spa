import 'package:home_widget/home_widget.dart';
import 'package:flutter/material.dart';

class HomeWidgetService {
  static const String _appGroupId = 'group.com.tech.mo7sba';
  static const String _iOSWidgetName = 'Mo7sbaWidget';
  static const String _androidWidgetName = 'Mo7sbaWidgetProvider';

  static Future<void> init() async {
    await HomeWidget.setAppGroupId(_appGroupId);
  }

  /// Updates the widget with the latest balance.
  static Future<void> updateBalanceWidget(int totalBalanceInCents) async {
    final balance = totalBalanceInCents / 100.0;

    // Format the balance as needed
    final formattedBalance = balance.toStringAsFixed(2);

    // Save the data so the native side can read it
    await HomeWidget.saveWidgetData<String>('total_balance', formattedBalance);

    // Trigger an update
    await HomeWidget.updateWidget(
      iOSName: _iOSWidgetName,
      androidName: _androidWidgetName,
    );
  }
}
