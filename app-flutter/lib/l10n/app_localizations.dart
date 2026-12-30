import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @tabHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get tabHome;

  /// No description provided for @tabEvents.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get tabEvents;

  /// No description provided for @tabPetHub.
  ///
  /// In en, this message translates to:
  /// **'Pet Hub'**
  String get tabPetHub;

  /// No description provided for @tabReels.
  ///
  /// In en, this message translates to:
  /// **'Reels'**
  String get tabReels;

  /// No description provided for @tabProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get tabProfile;

  /// No description provided for @homeEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No posts yet'**
  String get homeEmptyTitle;

  /// No description provided for @homeEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Posts from pets will show up here.'**
  String get homeEmptyBody;

  /// No description provided for @eventsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No events yet'**
  String get eventsEmptyTitle;

  /// No description provided for @eventsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Pet meetups near you will show up here.'**
  String get eventsEmptyBody;

  /// No description provided for @petHubEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No listings yet'**
  String get petHubEmptyTitle;

  /// No description provided for @petHubEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Adopt, sell, lost pets, help and playdates will show up here.'**
  String get petHubEmptyBody;

  /// No description provided for @reelsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No reels yet'**
  String get reelsEmptyTitle;

  /// No description provided for @reelsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Short pet videos will show up here.'**
  String get reelsEmptyBody;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Cannot reach the server. Check your connection.'**
  String get errorNetwork;

  /// No description provided for @errorRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a little.'**
  String get errorRateLimited;

  /// No description provided for @errorUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorUnknown;

  /// No description provided for @checkTitle.
  ///
  /// In en, this message translates to:
  /// **'Connection check'**
  String get checkTitle;

  /// No description provided for @checkHint.
  ///
  /// In en, this message translates to:
  /// **'Developer builds only. Sends a job to the server and waits for the live answer.'**
  String get checkHint;

  /// No description provided for @checkConnected.
  ///
  /// In en, this message translates to:
  /// **'Live connection: on'**
  String get checkConnected;

  /// No description provided for @checkDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Live connection: off'**
  String get checkDisconnected;

  /// No description provided for @checkRun.
  ///
  /// In en, this message translates to:
  /// **'Run check'**
  String get checkRun;

  /// No description provided for @checkPassed.
  ///
  /// In en, this message translates to:
  /// **'Answer received in {ms} ms'**
  String checkPassed(int ms);

  /// No description provided for @checkTimeout.
  ///
  /// In en, this message translates to:
  /// **'No answer came back. Is the worker running?'**
  String get checkTimeout;

  /// No description provided for @errorInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Email or password is wrong.'**
  String get errorInvalidCredentials;

  /// No description provided for @errorSuspended.
  ///
  /// In en, this message translates to:
  /// **'This account is suspended. You cannot use it right now.'**
  String get errorSuspended;

  /// No description provided for @errorBanned.
  ///
  /// In en, this message translates to:
  /// **'This account is closed.'**
  String get errorBanned;

  /// No description provided for @errorLoginAgain.
  ///
  /// In en, this message translates to:
  /// **'Please log in again.'**
  String get errorLoginAgain;

  /// No description provided for @errorCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'This code is not right. Check it and try again.'**
  String get errorCodeInvalid;

  /// No description provided for @errorCodeExpired.
  ///
  /// In en, this message translates to:
  /// **'This code no longer works. Ask for a new one.'**
  String get errorCodeExpired;

  /// No description provided for @errorStepExpired.
  ///
  /// In en, this message translates to:
  /// **'This took too long. Please start again.'**
  String get errorStepExpired;

  /// No description provided for @errorEmailTaken.
  ///
  /// In en, this message translates to:
  /// **'This email already has an account. Log in instead.'**
  String get errorEmailTaken;

  /// No description provided for @errorPetLimit.
  ///
  /// In en, this message translates to:
  /// **'You have the most pets one account can have.'**
  String get errorPetLimit;

  /// No description provided for @errorValidation.
  ///
  /// In en, this message translates to:
  /// **'Please check the fields and try again.'**
  String get errorValidation;

  /// No description provided for @errorGoogle.
  ///
  /// In en, this message translates to:
  /// **'Google login did not work. Please try again.'**
  String get errorGoogle;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Connecting pets and people'**
  String get tagline;

  /// No description provided for @letsGo.
  ///
  /// In en, this message translates to:
  /// **'Let\'s go'**
  String get letsGo;

  /// No description provided for @signUp.
  ///
  /// In en, this message translates to:
  /// **'Sign up'**
  String get signUp;

  /// No description provided for @logIn.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get logIn;

  /// No description provided for @logOut.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logOut;

  /// No description provided for @logOutQuestion.
  ///
  /// In en, this message translates to:
  /// **'Log out of BarkSocial?'**
  String get logOutQuestion;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @continueWithEmail.
  ///
  /// In en, this message translates to:
  /// **'Continue with email'**
  String get continueWithEmail;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @googleAgreement.
  ///
  /// In en, this message translates to:
  /// **'By continuing with Google you confirm that you are 13 or older and accept the terms.'**
  String get googleAgreement;

  /// No description provided for @haveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get haveAccount;

  /// No description provided for @noAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get noAccount;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @emailHint.
  ///
  /// In en, this message translates to:
  /// **'you@example.com'**
  String get emailHint;

  /// No description provided for @emailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email.'**
  String get emailInvalid;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @passwordHint.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get passwordHint;

  /// No description provided for @passwordShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters.'**
  String get passwordShort;

  /// No description provided for @passwordConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get passwordConfirm;

  /// No description provided for @passwordMismatch.
  ///
  /// In en, this message translates to:
  /// **'The passwords are not the same.'**
  String get passwordMismatch;

  /// No description provided for @passwordShow.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get passwordShow;

  /// No description provided for @passwordHide.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get passwordHide;

  /// No description provided for @passwordForgot.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get passwordForgot;

  /// No description provided for @passwordCreate.
  ///
  /// In en, this message translates to:
  /// **'Create password'**
  String get passwordCreate;

  /// No description provided for @passwordNew.
  ///
  /// In en, this message translates to:
  /// **'Create new password'**
  String get passwordNew;

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'Your password is changed. Log in with the new one.'**
  String get passwordChanged;

  /// No description provided for @resetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetTitle;

  /// No description provided for @resetBody.
  ///
  /// In en, this message translates to:
  /// **'We send a code to your email.'**
  String get resetBody;

  /// No description provided for @codeTitle.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get codeTitle;

  /// No description provided for @codeSentTo.
  ///
  /// In en, this message translates to:
  /// **'Enter the code sent to {email}'**
  String codeSentTo(String email);

  /// No description provided for @codeLabel.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get codeLabel;

  /// No description provided for @codeVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get codeVerify;

  /// No description provided for @codeResend.
  ///
  /// In en, this message translates to:
  /// **'Send a new code'**
  String get codeResend;

  /// No description provided for @codeResendIn.
  ///
  /// In en, this message translates to:
  /// **'You can ask for a new code in {time}'**
  String codeResendIn(String time);

  /// No description provided for @agreement.
  ///
  /// In en, this message translates to:
  /// **'I am 13 or older and I accept the terms.'**
  String get agreement;

  /// No description provided for @agreementNeeded.
  ///
  /// In en, this message translates to:
  /// **'Please confirm this to continue.'**
  String get agreementNeeded;

  /// No description provided for @ownerSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Owner profile setup'**
  String get ownerSetupTitle;

  /// No description provided for @petSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Primary pet profile setup'**
  String get petSetupTitle;

  /// No description provided for @ownerPhoto.
  ///
  /// In en, this message translates to:
  /// **'Profile picture'**
  String get ownerPhoto;

  /// No description provided for @petPhoto.
  ///
  /// In en, this message translates to:
  /// **'Pet picture'**
  String get petPhoto;

  /// No description provided for @photoCamera.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get photoCamera;

  /// No description provided for @photoGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get photoGallery;

  /// No description provided for @photoFailed.
  ///
  /// In en, this message translates to:
  /// **'The picture could not be uploaded. Tap it to choose again.'**
  String get photoFailed;

  /// No description provided for @photoUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading the picture…'**
  String get photoUploading;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @fullNameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your full name'**
  String get fullNameHint;

  /// No description provided for @fullNameInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter your name.'**
  String get fullNameInvalid;

  /// No description provided for @city.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get city;

  /// No description provided for @cityHint.
  ///
  /// In en, this message translates to:
  /// **'Select your city'**
  String get cityHint;

  /// No description provided for @cityInvalid.
  ///
  /// In en, this message translates to:
  /// **'Select your city.'**
  String get cityInvalid;

  /// No description provided for @area.
  ///
  /// In en, this message translates to:
  /// **'Area / neighbourhood'**
  String get area;

  /// No description provided for @areaHint.
  ///
  /// In en, this message translates to:
  /// **'Select your area'**
  String get areaHint;

  /// No description provided for @areaInvalid.
  ///
  /// In en, this message translates to:
  /// **'Select your area.'**
  String get areaInvalid;

  /// No description provided for @bio.
  ///
  /// In en, this message translates to:
  /// **'Bio'**
  String get bio;

  /// No description provided for @ownerBioHint.
  ///
  /// In en, this message translates to:
  /// **'Tell others about yourself (optional)'**
  String get ownerBioHint;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @petName.
  ///
  /// In en, this message translates to:
  /// **'Pet name'**
  String get petName;

  /// No description provided for @petNameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your pet\'s name'**
  String get petNameHint;

  /// No description provided for @petNameInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter your pet\'s name.'**
  String get petNameInvalid;

  /// No description provided for @species.
  ///
  /// In en, this message translates to:
  /// **'Species'**
  String get species;

  /// No description provided for @speciesInvalid.
  ///
  /// In en, this message translates to:
  /// **'Select a species.'**
  String get speciesInvalid;

  /// No description provided for @speciesName.
  ///
  /// In en, this message translates to:
  /// **'{species, select, CAT{Cat} DOG{Dog} BIRD{Bird} RABBIT{Rabbit} other{Other}}'**
  String speciesName(String species);

  /// No description provided for @breed.
  ///
  /// In en, this message translates to:
  /// **'Breed'**
  String get breed;

  /// No description provided for @breedHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your pet\'s breed (optional)'**
  String get breedHint;

  /// No description provided for @gender.
  ///
  /// In en, this message translates to:
  /// **'Gender (optional)'**
  String get gender;

  /// No description provided for @genderName.
  ///
  /// In en, this message translates to:
  /// **'{gender, select, MALE{Male} FEMALE{Female} other{Unknown}}'**
  String genderName(String gender);

  /// No description provided for @birthDate.
  ///
  /// In en, this message translates to:
  /// **'Birth date (optional)'**
  String get birthDate;

  /// No description provided for @birthDateHint.
  ///
  /// In en, this message translates to:
  /// **'Select a date'**
  String get birthDateHint;

  /// No description provided for @petBio.
  ///
  /// In en, this message translates to:
  /// **'Pet bio'**
  String get petBio;

  /// No description provided for @petBioHint.
  ///
  /// In en, this message translates to:
  /// **'Tell others about your pet (optional)'**
  String get petBioHint;

  /// No description provided for @petFinish.
  ///
  /// In en, this message translates to:
  /// **'Complete and enter BarkSocial'**
  String get petFinish;

  /// No description provided for @stepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of 2'**
  String stepOf(int step);

  /// No description provided for @petOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner: {name}'**
  String petOwner(String name);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
