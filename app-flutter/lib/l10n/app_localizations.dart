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
  /// **'Follow other pets or share your first post.'**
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

  /// No description provided for @reelNew.
  ///
  /// In en, this message translates to:
  /// **'New reel'**
  String get reelNew;

  /// No description provided for @reelFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get reelFromGallery;

  /// No description provided for @reelRecord.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get reelRecord;

  /// No description provided for @reelCover.
  ///
  /// In en, this message translates to:
  /// **'Cover'**
  String get reelCover;

  /// No description provided for @reelShare.
  ///
  /// In en, this message translates to:
  /// **'Share reel'**
  String get reelShare;

  /// No description provided for @reelMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get reelMute;

  /// No description provided for @reelUnmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get reelUnmute;

  /// No description provided for @reelProcessing.
  ///
  /// In en, this message translates to:
  /// **'Processing your reel…'**
  String get reelProcessing;

  /// No description provided for @reelProcessingShort.
  ///
  /// In en, this message translates to:
  /// **'Processing'**
  String get reelProcessingShort;

  /// No description provided for @reelStillProcessing.
  ///
  /// In en, this message translates to:
  /// **'This reel is still processing.'**
  String get reelStillProcessing;

  /// No description provided for @reelUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Your reel could not be uploaded.'**
  String get reelUploadFailed;

  /// No description provided for @reelKeepUploading.
  ///
  /// In en, this message translates to:
  /// **'Keep uploading in the background'**
  String get reelKeepUploading;

  /// No description provided for @reelTooLong.
  ///
  /// In en, this message translates to:
  /// **'Reels can be at most {count} seconds.'**
  String reelTooLong(int count);

  /// No description provided for @reelUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading… {percent}%'**
  String reelUploading(int percent);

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

  /// No description provided for @errorPageLimit.
  ///
  /// In en, this message translates to:
  /// **'You have the most pages one account can have.'**
  String get errorPageLimit;

  /// No description provided for @errorNotFound.
  ///
  /// In en, this message translates to:
  /// **'This is not available.'**
  String get errorNotFound;

  /// No description provided for @errorProfileHidden.
  ///
  /// In en, this message translates to:
  /// **'A moderator has hidden this profile. It cannot do this.'**
  String get errorProfileHidden;

  /// No description provided for @errorPasswordWrong.
  ///
  /// In en, this message translates to:
  /// **'The password is wrong.'**
  String get errorPasswordWrong;

  /// No description provided for @noticeDeletion.
  ///
  /// In en, this message translates to:
  /// **'Your account is hidden now and will be deleted in 14 days. Log in before then to keep it.'**
  String get noticeDeletion;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search pets, pages and owners'**
  String get searchHint;

  /// No description provided for @searchRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get searchRecent;

  /// No description provided for @searchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get searchClear;

  /// No description provided for @searchSuggested.
  ///
  /// In en, this message translates to:
  /// **'Suggested for you'**
  String get searchSuggested;

  /// No description provided for @searchPets.
  ///
  /// In en, this message translates to:
  /// **'Pets'**
  String get searchPets;

  /// No description provided for @searchPages.
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get searchPages;

  /// No description provided for @searchEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get searchEmptyTitle;

  /// No description provided for @searchEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Try another name or @handle.'**
  String get searchEmptyBody;

  /// No description provided for @posts.
  ///
  /// In en, this message translates to:
  /// **'posts'**
  String get posts;

  /// No description provided for @followers.
  ///
  /// In en, this message translates to:
  /// **'followers'**
  String get followers;

  /// No description provided for @following.
  ///
  /// In en, this message translates to:
  /// **'following'**
  String get following;

  /// No description provided for @friends.
  ///
  /// In en, this message translates to:
  /// **'friends'**
  String get friends;

  /// No description provided for @titleFollowers.
  ///
  /// In en, this message translates to:
  /// **'Followers'**
  String get titleFollowers;

  /// No description provided for @titleFollowing.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get titleFollowing;

  /// No description provided for @titleFriends.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get titleFriends;

  /// No description provided for @listEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nobody here yet'**
  String get listEmptyTitle;

  /// No description provided for @listEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Profiles will show up here.'**
  String get listEmptyBody;

  /// No description provided for @follow.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get follow;

  /// No description provided for @followingButton.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get followingButton;

  /// No description provided for @requested.
  ///
  /// In en, this message translates to:
  /// **'Requested'**
  String get requested;

  /// No description provided for @unfollow.
  ///
  /// In en, this message translates to:
  /// **'Unfollow'**
  String get unfollow;

  /// No description provided for @followCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel follow request'**
  String get followCancel;

  /// No description provided for @followsYou.
  ///
  /// In en, this message translates to:
  /// **'Follows you'**
  String get followsYou;

  /// No description provided for @addFriend.
  ///
  /// In en, this message translates to:
  /// **'Add friend'**
  String get addFriend;

  /// No description provided for @friendSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get friendSent;

  /// No description provided for @friendAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept request'**
  String get friendAccept;

  /// No description provided for @friendsButton.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get friendsButton;

  /// No description provided for @friendCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel friend request'**
  String get friendCancel;

  /// No description provided for @unfriend.
  ///
  /// In en, this message translates to:
  /// **'Unfriend'**
  String get unfriend;

  /// No description provided for @friendDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline request'**
  String get friendDecline;

  /// No description provided for @mute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get mute;

  /// No description provided for @unmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get unmute;

  /// No description provided for @muted.
  ///
  /// In en, this message translates to:
  /// **'Muted'**
  String get muted;

  /// No description provided for @mutedNote.
  ///
  /// In en, this message translates to:
  /// **'You will not see their posts and stories. They are not told.'**
  String get mutedNote;

  /// No description provided for @block.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get block;

  /// No description provided for @blockOwner.
  ///
  /// In en, this message translates to:
  /// **'Block {name}?'**
  String blockOwner(String name);

  /// No description provided for @blockBody.
  ///
  /// In en, this message translates to:
  /// **'This blocks the owner with all their pets and pages. You will not find each other any more, and follows and friendships end.'**
  String get blockBody;

  /// No description provided for @blockedDone.
  ///
  /// In en, this message translates to:
  /// **'Blocked. You can undo this in Settings.'**
  String get blockedDone;

  /// No description provided for @report.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get report;

  /// No description provided for @reportTitle.
  ///
  /// In en, this message translates to:
  /// **'Why do you report this?'**
  String get reportTitle;

  /// No description provided for @reportReason.
  ///
  /// In en, this message translates to:
  /// **'{reason, select, SPAM{Spam} HARASSMENT{Harassment} ANIMAL_CRUELTY{Animal cruelty} ILLEGAL_WILDLIFE{Illegal wildlife} SCAM{Scam} NUDITY_OR_VIOLENCE{Nudity or violence} IMPERSONATION{Pretends to be someone else} other{Something else}}'**
  String reportReason(String reason);

  /// No description provided for @reportDetails.
  ///
  /// In en, this message translates to:
  /// **'Details (optional)'**
  String get reportDetails;

  /// No description provided for @reportDetailsHint.
  ///
  /// In en, this message translates to:
  /// **'What happened?'**
  String get reportDetailsHint;

  /// No description provided for @reportSend.
  ///
  /// In en, this message translates to:
  /// **'Send report'**
  String get reportSend;

  /// No description provided for @reportDone.
  ///
  /// In en, this message translates to:
  /// **'Thank you. Our team will look at it.'**
  String get reportDone;

  /// No description provided for @reportNeedsReason.
  ///
  /// In en, this message translates to:
  /// **'Choose a reason.'**
  String get reportNeedsReason;

  /// No description provided for @moreActions.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get moreActions;

  /// No description provided for @petProfile.
  ///
  /// In en, this message translates to:
  /// **'Pet profile'**
  String get petProfile;

  /// No description provided for @pageProfile.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get pageProfile;

  /// No description provided for @privateTitle.
  ///
  /// In en, this message translates to:
  /// **'This profile is private'**
  String get privateTitle;

  /// No description provided for @privateBody.
  ///
  /// In en, this message translates to:
  /// **'Follow it to see posts and friends.'**
  String get privateBody;

  /// No description provided for @noPostsTitle.
  ///
  /// In en, this message translates to:
  /// **'No posts yet'**
  String get noPostsTitle;

  /// No description provided for @noPostsBody.
  ///
  /// In en, this message translates to:
  /// **'Photos and videos will show up here.'**
  String get noPostsBody;

  /// No description provided for @hiddenNote.
  ///
  /// In en, this message translates to:
  /// **'A moderator has hidden this profile. Only you can see it.'**
  String get hiddenNote;

  /// No description provided for @yearsOld.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 year old} other{{count} years old}}'**
  String yearsOld(int count);

  /// No description provided for @monthsOld.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Newborn} =1{1 month old} other{{count} months old}}'**
  String monthsOld(int count);

  /// No description provided for @requestsTitle.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get requestsTitle;

  /// No description provided for @requestsFriends.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get requestsFriends;

  /// No description provided for @requestsFollowers.
  ///
  /// In en, this message translates to:
  /// **'Followers'**
  String get requestsFollowers;

  /// No description provided for @requestsSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get requestsSent;

  /// No description provided for @requestsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No requests'**
  String get requestsEmptyTitle;

  /// No description provided for @requestsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'New requests will show up here.'**
  String get requestsEmptyBody;

  /// No description provided for @accept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get accept;

  /// No description provided for @decline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get decline;

  /// No description provided for @switchProfile.
  ///
  /// In en, this message translates to:
  /// **'Switch profile'**
  String get switchProfile;

  /// No description provided for @addPet.
  ///
  /// In en, this message translates to:
  /// **'Add a pet'**
  String get addPet;

  /// No description provided for @createPage.
  ///
  /// In en, this message translates to:
  /// **'Create a page'**
  String get createPage;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @actingAs.
  ///
  /// In en, this message translates to:
  /// **'You are {name} now'**
  String actingAs(String name);

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @traits.
  ///
  /// In en, this message translates to:
  /// **'Traits (optional)'**
  String get traits;

  /// No description provided for @traitsHint.
  ///
  /// In en, this message translates to:
  /// **'Friendly with cats'**
  String get traitsHint;

  /// No description provided for @traitsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get traitsAdd;

  /// No description provided for @traitRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove {trait}'**
  String traitRemove(String trait);

  /// No description provided for @pageName.
  ///
  /// In en, this message translates to:
  /// **'Page name'**
  String get pageName;

  /// No description provided for @pageNameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the name of your page'**
  String get pageNameHint;

  /// No description provided for @pageNameInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a name.'**
  String get pageNameInvalid;

  /// No description provided for @pagePhoto.
  ///
  /// In en, this message translates to:
  /// **'Page picture'**
  String get pagePhoto;

  /// No description provided for @pageBio.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get pageBio;

  /// No description provided for @pageBioHint.
  ///
  /// In en, this message translates to:
  /// **'What do you offer? (optional)'**
  String get pageBioHint;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @categoryHint.
  ///
  /// In en, this message translates to:
  /// **'Select a category'**
  String get categoryHint;

  /// No description provided for @categoryInvalid.
  ///
  /// In en, this message translates to:
  /// **'Select a category.'**
  String get categoryInvalid;

  /// No description provided for @categoryName.
  ///
  /// In en, this message translates to:
  /// **'{category, select, PET_SHOP{Pet shop} FOOD_SELLER{Food seller} VET_CLINIC{Vet clinic} SHELTER{Shelter} GROOMER{Groomer} TRAINER{Trainer} other{Other}}'**
  String categoryName(String category);

  /// No description provided for @birthDateClear.
  ///
  /// In en, this message translates to:
  /// **'Remove the birth date'**
  String get birthDateClear;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @settingsOwner.
  ///
  /// In en, this message translates to:
  /// **'Your details'**
  String get settingsOwner;

  /// No description provided for @settingsSessions.
  ///
  /// In en, this message translates to:
  /// **'Logged-in phones'**
  String get settingsSessions;

  /// No description provided for @settingsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get settingsPrivacy;

  /// No description provided for @settingsBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked owners'**
  String get settingsBlocked;

  /// No description provided for @settingsDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get settingsDelete;

  /// No description provided for @privacyFor.
  ///
  /// In en, this message translates to:
  /// **'For {name}'**
  String privacyFor(String name);

  /// No description provided for @privateSwitch.
  ///
  /// In en, this message translates to:
  /// **'Private profile'**
  String get privateSwitch;

  /// No description provided for @privateSwitchBody.
  ///
  /// In en, this message translates to:
  /// **'New followers wait for your answer, and only followers see posts and friends.'**
  String get privateSwitchBody;

  /// No description provided for @blockedEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nobody is blocked'**
  String get blockedEmptyTitle;

  /// No description provided for @blockedEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Owners you block will show up here.'**
  String get blockedEmptyBody;

  /// No description provided for @unblock.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get unblock;

  /// No description provided for @unnamedOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get unnamedOwner;

  /// No description provided for @sessionThis.
  ///
  /// In en, this message translates to:
  /// **'This phone'**
  String get sessionThis;

  /// No description provided for @sessionOther.
  ///
  /// In en, this message translates to:
  /// **'Another phone'**
  String get sessionOther;

  /// No description provided for @sessionLast.
  ///
  /// In en, this message translates to:
  /// **'Last used {date}'**
  String sessionLast(String date);

  /// No description provided for @deleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account'**
  String get deleteTitle;

  /// No description provided for @deleteBody.
  ///
  /// In en, this message translates to:
  /// **'Your account and all your pets and pages are hidden at once. After 14 days everything is deleted for good. Log in before then to keep your account.'**
  String get deleteBody;

  /// No description provided for @deleteButton.
  ///
  /// In en, this message translates to:
  /// **'Delete my account'**
  String get deleteButton;

  /// No description provided for @restoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Your account is being deleted'**
  String get restoreTitle;

  /// No description provided for @restoreBody.
  ///
  /// In en, this message translates to:
  /// **'It will be gone for good after {date}. Nobody can see your pets until then.'**
  String restoreBody(String date);

  /// No description provided for @restoreButton.
  ///
  /// In en, this message translates to:
  /// **'Keep my account'**
  String get restoreButton;

  /// No description provided for @errorCommentsLocked.
  ///
  /// In en, this message translates to:
  /// **'Comments are closed on this post.'**
  String get errorCommentsLocked;

  /// No description provided for @errorPicture.
  ///
  /// In en, this message translates to:
  /// **'This picture could not be used. Choose another one.'**
  String get errorPicture;

  /// No description provided for @shareHint.
  ///
  /// In en, this message translates to:
  /// **'Share a bark or meow...'**
  String get shareHint;

  /// No description provided for @postNew.
  ///
  /// In en, this message translates to:
  /// **'Create post'**
  String get postNew;

  /// No description provided for @postEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit post'**
  String get postEdit;

  /// No description provided for @postHint.
  ///
  /// In en, this message translates to:
  /// **'What has your pet been up to?'**
  String get postHint;

  /// No description provided for @postPublish.
  ///
  /// In en, this message translates to:
  /// **'Publish'**
  String get postPublish;

  /// No description provided for @postDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete post'**
  String get postDelete;

  /// No description provided for @postDeleteQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete this post?'**
  String get postDeleteQuestion;

  /// No description provided for @postDeleted.
  ///
  /// In en, this message translates to:
  /// **'The post is deleted.'**
  String get postDeleted;

  /// No description provided for @postOne.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get postOne;

  /// No description provided for @postGone.
  ///
  /// In en, this message translates to:
  /// **'This post is not available.'**
  String get postGone;

  /// No description provided for @postEdited.
  ///
  /// In en, this message translates to:
  /// **'edited'**
  String get postEdited;

  /// No description provided for @picturesAdd.
  ///
  /// In en, this message translates to:
  /// **'Add photos'**
  String get picturesAdd;

  /// No description provided for @pictureRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove photo {number}'**
  String pictureRemove(int number);

  /// No description provided for @pictureOf.
  ///
  /// In en, this message translates to:
  /// **'Photo {number} of {count}'**
  String pictureOf(int number, int count);

  /// No description provided for @picturesMax.
  ///
  /// In en, this message translates to:
  /// **'{count} of 10 photos'**
  String picturesMax(int count);

  /// No description provided for @audience.
  ///
  /// In en, this message translates to:
  /// **'Who can see it'**
  String get audience;

  /// No description provided for @audienceName.
  ///
  /// In en, this message translates to:
  /// **'{audience, select, PUBLIC{Everyone} FOLLOWERS{Followers} other{Friends}}'**
  String audienceName(String audience);

  /// No description provided for @commentsAllowed.
  ///
  /// In en, this message translates to:
  /// **'Allow comments'**
  String get commentsAllowed;

  /// No description provided for @discardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard this post?'**
  String get discardTitle;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @keepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditing;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'more'**
  String get more;

  /// No description provided for @less.
  ///
  /// In en, this message translates to:
  /// **'less'**
  String get less;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @uploadPost.
  ///
  /// In en, this message translates to:
  /// **'Publishing your post'**
  String get uploadPost;

  /// No description provided for @uploadStory.
  ///
  /// In en, this message translates to:
  /// **'Publishing your story'**
  String get uploadStory;

  /// No description provided for @uploadStep.
  ///
  /// In en, this message translates to:
  /// **'Photo {number} of {count}'**
  String uploadStep(int number, int count);

  /// No description provided for @uploadWaiting.
  ///
  /// In en, this message translates to:
  /// **'No connection. Trying again…'**
  String get uploadWaiting;

  /// No description provided for @uploadFailed.
  ///
  /// In en, this message translates to:
  /// **'This was not published.'**
  String get uploadFailed;

  /// No description provided for @paw.
  ///
  /// In en, this message translates to:
  /// **'Give a paw'**
  String get paw;

  /// No description provided for @pawUndo.
  ///
  /// In en, this message translates to:
  /// **'Take the paw back'**
  String get pawUndo;

  /// No description provided for @pawCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 paw} other{{count} paws}}'**
  String pawCount(int count);

  /// No description provided for @commentCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 comment} other{{count} comments}}'**
  String commentCount(int count);

  /// No description provided for @save_post.
  ///
  /// In en, this message translates to:
  /// **'Save post'**
  String get save_post;

  /// No description provided for @unsave_post.
  ///
  /// In en, this message translates to:
  /// **'Remove from saved'**
  String get unsave_post;

  /// No description provided for @reactions.
  ///
  /// In en, this message translates to:
  /// **'Reactions'**
  String get reactions;

  /// No description provided for @likedBy.
  ///
  /// In en, this message translates to:
  /// **'Liked by'**
  String get likedBy;

  /// No description provided for @reactionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No paws yet'**
  String get reactionsEmpty;

  /// No description provided for @comments.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get comments;

  /// No description provided for @commentsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No comments yet'**
  String get commentsEmptyTitle;

  /// No description provided for @commentsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Be the first to say something.'**
  String get commentsEmptyBody;

  /// No description provided for @commentAs.
  ///
  /// In en, this message translates to:
  /// **'Comment as {name}...'**
  String commentAs(String name);

  /// No description provided for @replyAs.
  ///
  /// In en, this message translates to:
  /// **'Reply as {name}...'**
  String replyAs(String name);

  /// No description provided for @replyingTo.
  ///
  /// In en, this message translates to:
  /// **'Replying to {name}'**
  String replyingTo(String name);

  /// No description provided for @reply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get reply;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @repliesView.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{View 1 reply} other{View {count} replies}}'**
  String repliesView(int count);

  /// No description provided for @repliesMore.
  ///
  /// In en, this message translates to:
  /// **'View more replies'**
  String get repliesMore;

  /// No description provided for @repliesHide.
  ///
  /// In en, this message translates to:
  /// **'Hide replies'**
  String get repliesHide;

  /// No description provided for @commentDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete comment'**
  String get commentDelete;

  /// No description provided for @timeNow.
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get timeNow;

  /// No description provided for @timeMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count}m'**
  String timeMinutes(int count);

  /// No description provided for @timeHours.
  ///
  /// In en, this message translates to:
  /// **'{count}h'**
  String timeHours(int count);

  /// No description provided for @timeDays.
  ///
  /// In en, this message translates to:
  /// **'{count}d'**
  String timeDays(int count);

  /// No description provided for @saved_title.
  ///
  /// In en, this message translates to:
  /// **'Saved posts'**
  String get saved_title;

  /// No description provided for @savedEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Posts you save will show up here.'**
  String get savedEmptyBody;

  /// No description provided for @searchPosts.
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get searchPosts;

  /// No description provided for @storyYours.
  ///
  /// In en, this message translates to:
  /// **'Your story'**
  String get storyYours;

  /// No description provided for @storyAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to your story'**
  String get storyAdd;

  /// No description provided for @storyNew.
  ///
  /// In en, this message translates to:
  /// **'New story'**
  String get storyNew;

  /// No description provided for @storyCaption.
  ///
  /// In en, this message translates to:
  /// **'Text on the story (optional)'**
  String get storyCaption;

  /// No description provided for @storyShare.
  ///
  /// In en, this message translates to:
  /// **'Share for 24 hours'**
  String get storyShare;

  /// No description provided for @storyOf.
  ///
  /// In en, this message translates to:
  /// **'Story of {name}'**
  String storyOf(String name);

  /// No description provided for @storySeenBy.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nobody has seen it yet} =1{Seen by 1} other{Seen by {count}}}'**
  String storySeenBy(int count);

  /// No description provided for @storyViewers.
  ///
  /// In en, this message translates to:
  /// **'Seen by'**
  String get storyViewers;

  /// No description provided for @storyDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete story'**
  String get storyDelete;

  /// No description provided for @storyNext.
  ///
  /// In en, this message translates to:
  /// **'Next story'**
  String get storyNext;

  /// No description provided for @storyPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous story'**
  String get storyPrevious;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @aboutProfile.
  ///
  /// In en, this message translates to:
  /// **'More about {name}'**
  String aboutProfile(String name);

  /// No description provided for @errorCannotMessage.
  ///
  /// In en, this message translates to:
  /// **'You cannot write to this profile.'**
  String get errorCannotMessage;

  /// No description provided for @errorRequestPending.
  ///
  /// In en, this message translates to:
  /// **'Wait for an answer before you write more.'**
  String get errorRequestPending;

  /// No description provided for @messages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get messages;

  /// No description provided for @messagesSearch.
  ///
  /// In en, this message translates to:
  /// **'Search chats, pets or owners'**
  String get messagesSearch;

  /// No description provided for @messagesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No chats yet'**
  String get messagesEmptyTitle;

  /// No description provided for @messagesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Open a profile and tap Message to start one.'**
  String get messagesEmptyBody;

  /// No description provided for @messageRequests.
  ///
  /// In en, this message translates to:
  /// **'Message requests'**
  String get messageRequests;

  /// No description provided for @requestsWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 is waiting} other{{count} are waiting}}'**
  String requestsWaiting(int count);

  /// No description provided for @messageRequestsHint.
  ///
  /// In en, this message translates to:
  /// **'From profiles that are not your friends. They do not see that you have read them.'**
  String get messageRequestsHint;

  /// No description provided for @message.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get message;

  /// No description provided for @messageHint.
  ///
  /// In en, this message translates to:
  /// **'Message...'**
  String get messageHint;

  /// No description provided for @online.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get online;

  /// No description provided for @typing.
  ///
  /// In en, this message translates to:
  /// **'typing...'**
  String get typing;

  /// No description provided for @requestQuestion.
  ///
  /// In en, this message translates to:
  /// **'{name} is not your friend. Do you want to chat?'**
  String requestQuestion(String name);

  /// No description provided for @requestWaits.
  ///
  /// In en, this message translates to:
  /// **'{name} has to accept your message first.'**
  String requestWaits(String name);

  /// No description provided for @chatClosed.
  ///
  /// In en, this message translates to:
  /// **'You cannot write to this profile.'**
  String get chatClosed;

  /// No description provided for @chatStart.
  ///
  /// In en, this message translates to:
  /// **'Say hello to {name}.'**
  String chatStart(String name);

  /// No description provided for @chatDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete chat'**
  String get chatDelete;

  /// No description provided for @chatDeleteQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete this chat for you? {name} keeps it.'**
  String chatDeleteQuestion(String name);

  /// No description provided for @chatMute.
  ///
  /// In en, this message translates to:
  /// **'Mute notifications'**
  String get chatMute;

  /// No description provided for @chatUnmute.
  ///
  /// In en, this message translates to:
  /// **'Turn notifications on'**
  String get chatUnmute;

  /// No description provided for @chatPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get chatPhoto;

  /// No description provided for @chatPost.
  ///
  /// In en, this message translates to:
  /// **'Shared a post'**
  String get chatPost;

  /// No description provided for @chatStory.
  ///
  /// In en, this message translates to:
  /// **'Replied to a story'**
  String get chatStory;

  /// No description provided for @chatPostGone.
  ///
  /// In en, this message translates to:
  /// **'This post is not available to you.'**
  String get chatPostGone;

  /// No description provided for @chatStoryGone.
  ///
  /// In en, this message translates to:
  /// **'The story has ended.'**
  String get chatStoryGone;

  /// No description provided for @messageRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed by a moderator'**
  String get messageRemoved;

  /// No description provided for @messageYou.
  ///
  /// In en, this message translates to:
  /// **'You: {text}'**
  String messageYou(String text);

  /// No description provided for @messageCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get messageCopy;

  /// No description provided for @messageDeleteForMe.
  ///
  /// In en, this message translates to:
  /// **'Delete for me'**
  String get messageDeleteForMe;

  /// No description provided for @messageCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get messageCopied;

  /// No description provided for @messageSending.
  ///
  /// In en, this message translates to:
  /// **'Sending'**
  String get messageSending;

  /// No description provided for @messageWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a connection'**
  String get messageWaiting;

  /// No description provided for @messageFailed.
  ///
  /// In en, this message translates to:
  /// **'Not sent. Tap to try again.'**
  String get messageFailed;

  /// No description provided for @messageSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get messageSent;

  /// No description provided for @messageSeen.
  ///
  /// In en, this message translates to:
  /// **'Seen'**
  String get messageSeen;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @shareWith.
  ///
  /// In en, this message translates to:
  /// **'Send to'**
  String get shareWith;

  /// No description provided for @shareOutside.
  ///
  /// In en, this message translates to:
  /// **'Share a link'**
  String get shareOutside;

  /// No description provided for @shareSent.
  ///
  /// In en, this message translates to:
  /// **'Sent to {name}'**
  String shareSent(String name);

  /// No description provided for @storyReplyHint.
  ///
  /// In en, this message translates to:
  /// **'Message...'**
  String get storyReplyHint;

  /// No description provided for @storyReplied.
  ///
  /// In en, this message translates to:
  /// **'Your answer is on its way.'**
  String get storyReplied;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @notificationsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing new'**
  String get notificationsEmptyTitle;

  /// No description provided for @notificationsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Paws, comments and new friends will show up here.'**
  String get notificationsEmptyBody;

  /// No description provided for @notificationsAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get notificationsAllRead;

  /// No description provided for @whoOne.
  ///
  /// In en, this message translates to:
  /// **'{name}'**
  String whoOne(String name);

  /// No description provided for @whoMany.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{name} and 1 other} other{{name} and {count} others}}'**
  String whoMany(String name, int count);

  /// No description provided for @nFollow.
  ///
  /// In en, this message translates to:
  /// **'{who} started following {pet}'**
  String nFollow(String who, String pet);

  /// No description provided for @nFollowRequest.
  ///
  /// In en, this message translates to:
  /// **'{who} wants to follow {pet}'**
  String nFollowRequest(String who, String pet);

  /// No description provided for @nFriendRequest.
  ///
  /// In en, this message translates to:
  /// **'{who} sent {pet} a friend request'**
  String nFriendRequest(String who, String pet);

  /// No description provided for @nFriendAccepted.
  ///
  /// In en, this message translates to:
  /// **'{who} and {pet} are friends now'**
  String nFriendAccepted(String who, String pet);

  /// No description provided for @nReaction.
  ///
  /// In en, this message translates to:
  /// **'{who} gave {pet}\'s post a paw'**
  String nReaction(String who, String pet);

  /// No description provided for @nComment.
  ///
  /// In en, this message translates to:
  /// **'{who} commented on {pet}\'s post'**
  String nComment(String who, String pet);

  /// No description provided for @nReply.
  ///
  /// In en, this message translates to:
  /// **'{who} replied to {pet}'**
  String nReply(String who, String pet);

  /// No description provided for @nMention.
  ///
  /// In en, this message translates to:
  /// **'{who} mentioned {pet}'**
  String nMention(String who, String pet);

  /// No description provided for @settingsPush.
  ///
  /// In en, this message translates to:
  /// **'Push notifications'**
  String get settingsPush;

  /// No description provided for @pushMessages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get pushMessages;

  /// No description provided for @pushFriends.
  ///
  /// In en, this message translates to:
  /// **'Followers and friends'**
  String get pushFriends;

  /// No description provided for @pushReactions.
  ///
  /// In en, this message translates to:
  /// **'Paws'**
  String get pushReactions;

  /// No description provided for @pushComments.
  ///
  /// In en, this message translates to:
  /// **'Comments, replies and mentions'**
  String get pushComments;

  /// No description provided for @pushAnnouncements.
  ///
  /// In en, this message translates to:
  /// **'News from BarkSocial'**
  String get pushAnnouncements;

  /// No description provided for @pushHint.
  ///
  /// In en, this message translates to:
  /// **'These arrive while the app is closed. Everything still shows up in the app.'**
  String get pushHint;

  /// No description provided for @whoMayMessage.
  ///
  /// In en, this message translates to:
  /// **'Who may write to {name}'**
  String whoMayMessage(String name);

  /// No description provided for @policyName.
  ///
  /// In en, this message translates to:
  /// **'{policy, select, EVERYONE{Everyone} FRIENDS{Friends only} other{Nobody}}'**
  String policyName(String policy);

  /// No description provided for @unread.
  ///
  /// In en, this message translates to:
  /// **'{count} unread'**
  String unread(int count);

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;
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
