// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get unexpectedError => 'An unexpected error occurred.';

  @override
  String get connectionTimeout => 'Connection timeout. Please try again.';

  @override
  String get serverError => 'Server error.';

  @override
  String get noNetwork => 'No network. Please check your connection.';

  @override
  String get pickLocation => 'Pick Location';

  @override
  String get requiredField => 'required Field';

  @override
  String get requiredPhone => 'required phone';

  @override
  String get phoneDoseNotMatch => 'phone dose not match';

  @override
  String get requiredEmail => 'required Email';

  @override
  String get wrongEmailValidation => 'wrong Email Validation';

  @override
  String get requiredPassword => 'required Password';

  @override
  String get smallPassword => 'small Password';

  @override
  String get confirmPassword => 'Confirm Password';

  @override
  String get passwordNotMatch => 'password not match';

  @override
  String get camera => 'Camera';

  @override
  String get gallery => 'Gallery';

  @override
  String get noImageSelected => 'No image was selected.';

  @override
  String get mediaPickError => 'An error occurred while selecting the image.';

  @override
  String get permissionRequired => 'Permission Required';

  @override
  String get enablePermissions =>
      'Please enable the required permissions from app settings.';

  @override
  String get cancel => 'Cancel';

  @override
  String get settings => 'Settings';

  @override
  String get next => 'Next';
}
