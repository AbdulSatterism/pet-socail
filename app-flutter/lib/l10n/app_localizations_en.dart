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

  @override
  String get errorInvalidCredentials => 'Email or password is wrong.';

  @override
  String get errorSuspended =>
      'This account is suspended. You cannot use it right now.';

  @override
  String get errorBanned => 'This account is closed.';

  @override
  String get errorLoginAgain => 'Please log in again.';

  @override
  String get errorCodeInvalid =>
      'This code is not right. Check it and try again.';

  @override
  String get errorCodeExpired =>
      'This code no longer works. Ask for a new one.';

  @override
  String get errorStepExpired => 'This took too long. Please start again.';

  @override
  String get errorEmailTaken =>
      'This email already has an account. Log in instead.';

  @override
  String get errorPetLimit => 'You have the most pets one account can have.';

  @override
  String get errorValidation => 'Please check the fields and try again.';

  @override
  String get errorGoogle => 'Google login did not work. Please try again.';

  @override
  String get tagline => 'Connecting pets and people';

  @override
  String get letsGo => 'Let\'s go';

  @override
  String get signUp => 'Sign up';

  @override
  String get logIn => 'Log in';

  @override
  String get logOut => 'Log out';

  @override
  String get logOutQuestion => 'Log out of BarkSocial?';

  @override
  String get cancel => 'Cancel';

  @override
  String get continueLabel => 'Continue';

  @override
  String get continueWithEmail => 'Continue with email';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get googleAgreement =>
      'By continuing with Google you confirm that you are 13 or older and accept the terms.';

  @override
  String get haveAccount => 'Already have an account?';

  @override
  String get noAccount => 'Don\'t have an account?';

  @override
  String get email => 'Email';

  @override
  String get emailHint => 'you@example.com';

  @override
  String get emailInvalid => 'Enter a valid email.';

  @override
  String get password => 'Password';

  @override
  String get passwordHint => 'At least 8 characters';

  @override
  String get passwordShort => 'Use at least 8 characters.';

  @override
  String get passwordConfirm => 'Confirm password';

  @override
  String get passwordMismatch => 'The passwords are not the same.';

  @override
  String get passwordShow => 'Show password';

  @override
  String get passwordHide => 'Hide password';

  @override
  String get passwordForgot => 'Forgot password?';

  @override
  String get passwordCreate => 'Create password';

  @override
  String get passwordNew => 'Create new password';

  @override
  String get passwordChanged =>
      'Your password is changed. Log in with the new one.';

  @override
  String get resetTitle => 'Reset password';

  @override
  String get resetBody => 'We send a code to your email.';

  @override
  String get codeTitle => '6-digit code';

  @override
  String codeSentTo(String email) {
    return 'Enter the code sent to $email';
  }

  @override
  String get codeLabel => 'Code';

  @override
  String get codeVerify => 'Verify';

  @override
  String get codeResend => 'Send a new code';

  @override
  String codeResendIn(String time) {
    return 'You can ask for a new code in $time';
  }

  @override
  String get agreement => 'I am 13 or older and I accept the terms.';

  @override
  String get agreementNeeded => 'Please confirm this to continue.';

  @override
  String get ownerSetupTitle => 'Owner profile setup';

  @override
  String get petSetupTitle => 'Primary pet profile setup';

  @override
  String get ownerPhoto => 'Profile picture';

  @override
  String get petPhoto => 'Pet picture';

  @override
  String get photoCamera => 'Take a photo';

  @override
  String get photoGallery => 'Choose from gallery';

  @override
  String get photoFailed =>
      'The picture could not be uploaded. Tap it to choose again.';

  @override
  String get photoUploading => 'Uploading the picture…';

  @override
  String get fullName => 'Full name';

  @override
  String get fullNameHint => 'Enter your full name';

  @override
  String get fullNameInvalid => 'Enter your name.';

  @override
  String get city => 'City';

  @override
  String get cityHint => 'Select your city';

  @override
  String get cityInvalid => 'Select your city.';

  @override
  String get area => 'Area / neighbourhood';

  @override
  String get areaHint => 'Select your area';

  @override
  String get areaInvalid => 'Select your area.';

  @override
  String get bio => 'Bio';

  @override
  String get ownerBioHint => 'Tell others about yourself (optional)';

  @override
  String get next => 'Next';

  @override
  String get petName => 'Pet name';

  @override
  String get petNameHint => 'Enter your pet\'s name';

  @override
  String get petNameInvalid => 'Enter your pet\'s name.';

  @override
  String get species => 'Species';

  @override
  String get speciesInvalid => 'Select a species.';

  @override
  String speciesName(String species) {
    String _temp0 = intl.Intl.selectLogic(species, {
      'CAT': 'Cat',
      'DOG': 'Dog',
      'BIRD': 'Bird',
      'RABBIT': 'Rabbit',
      'other': 'Other',
    });
    return '$_temp0';
  }

  @override
  String get breed => 'Breed';

  @override
  String get breedHint => 'Enter your pet\'s breed (optional)';

  @override
  String get gender => 'Gender (optional)';

  @override
  String genderName(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'MALE': 'Male',
      'FEMALE': 'Female',
      'other': 'Unknown',
    });
    return '$_temp0';
  }

  @override
  String get birthDate => 'Birth date (optional)';

  @override
  String get birthDateHint => 'Select a date';

  @override
  String get petBio => 'Pet bio';

  @override
  String get petBioHint => 'Tell others about your pet (optional)';

  @override
  String get petFinish => 'Complete and enter BarkSocial';

  @override
  String stepOf(int step) {
    return 'Step $step of 2';
  }

  @override
  String petOwner(String name) {
    return 'Owner: $name';
  }
}
