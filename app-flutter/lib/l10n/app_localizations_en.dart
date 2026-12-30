// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get tabHome => 'Home';

  @override
  String get tabEvents => 'Events';

  @override
  String get tabPetHub => 'Pet Hub';

  @override
  String get tabReels => 'Reels';

  @override
  String get tabProfile => 'Profile';

  @override
  String get homeEmptyTitle => 'No posts yet';

  @override
  String get homeEmptyBody => 'Posts from pets will show up here.';

  @override
  String get eventsEmptyTitle => 'No events yet';

  @override
  String get eventsEmptyBody => 'Pet meetups near you will show up here.';

  @override
  String get petHubEmptyTitle => 'No listings yet';

  @override
  String get petHubEmptyBody =>
      'Adopt, sell, lost pets, help and playdates will show up here.';

  @override
  String get reelsEmptyTitle => 'No reels yet';

  @override
  String get reelsEmptyBody => 'Short pet videos will show up here.';

  @override
  String get profileEmptyTitle => 'No pet profile yet';

  @override
  String get profileEmptyBody => 'Your pet\'s profile will show up here.';

  @override
  String get retry => 'Try again';

  @override
  String get errorNetwork => 'Cannot reach the server. Check your connection.';

  @override
  String get errorRateLimited => 'Too many attempts. Please wait a little.';

  @override
  String get errorUnknown => 'Something went wrong. Please try again.';

  @override
  String get checkTitle => 'Connection check';

  @override
  String get checkHint =>
      'Developer builds only. Sends a job to the server and waits for the live answer.';

  @override
  String get checkConnected => 'Live connection: on';

  @override
  String get checkDisconnected => 'Live connection: off';

  @override
  String get checkRun => 'Run check';

  @override
  String checkPassed(int ms) {
    return 'Answer received in $ms ms';
  }

  @override
  String get checkTimeout => 'No answer came back. Is the worker running?';
}
