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

  @override
  String get errorPageLimit => 'You have the most pages one account can have.';

  @override
  String get errorNotFound => 'This is not available.';

  @override
  String get errorProfileHidden =>
      'A moderator has hidden this profile. It cannot do this.';

  @override
  String get errorPasswordWrong => 'The password is wrong.';

  @override
  String get noticeDeletion =>
      'Your account is hidden now and will be deleted in 14 days. Log in before then to keep it.';

  @override
  String get search => 'Search';

  @override
  String get searchHint => 'Search pets, pages and owners';

  @override
  String get searchRecent => 'Recent';

  @override
  String get searchClear => 'Clear';

  @override
  String get searchSuggested => 'Suggested for you';

  @override
  String get searchPets => 'Pets';

  @override
  String get searchPages => 'Pages';

  @override
  String get searchEmptyTitle => 'Nothing found';

  @override
  String get searchEmptyBody => 'Try another name or @handle.';

  @override
  String get posts => 'posts';

  @override
  String get followers => 'followers';

  @override
  String get following => 'following';

  @override
  String get friends => 'friends';

  @override
  String get titleFollowers => 'Followers';

  @override
  String get titleFollowing => 'Following';

  @override
  String get titleFriends => 'Friends';

  @override
  String get listEmptyTitle => 'Nobody here yet';

  @override
  String get listEmptyBody => 'Profiles will show up here.';

  @override
  String get follow => 'Follow';

  @override
  String get followingButton => 'Following';

  @override
  String get requested => 'Requested';

  @override
  String get unfollow => 'Unfollow';

  @override
  String get followCancel => 'Cancel follow request';

  @override
  String get followsYou => 'Follows you';

  @override
  String get addFriend => 'Add friend';

  @override
  String get friendSent => 'Request sent';

  @override
  String get friendAccept => 'Accept request';

  @override
  String get friendsButton => 'Friends';

  @override
  String get friendCancel => 'Cancel friend request';

  @override
  String get unfriend => 'Unfriend';

  @override
  String get friendDecline => 'Decline request';

  @override
  String get mute => 'Mute';

  @override
  String get unmute => 'Unmute';

  @override
  String get muted => 'Muted';

  @override
  String get mutedNote =>
      'You will not see their posts and stories. They are not told.';

  @override
  String get block => 'Block';

  @override
  String blockOwner(String name) {
    return 'Block $name?';
  }

  @override
  String get blockBody =>
      'This blocks the owner with all their pets and pages. You will not find each other any more, and follows and friendships end.';

  @override
  String get blockedDone => 'Blocked. You can undo this in Settings.';

  @override
  String get report => 'Report';

  @override
  String get reportTitle => 'Why do you report this?';

  @override
  String reportReason(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'SPAM': 'Spam',
      'HARASSMENT': 'Harassment',
      'ANIMAL_CRUELTY': 'Animal cruelty',
      'ILLEGAL_WILDLIFE': 'Illegal wildlife',
      'SCAM': 'Scam',
      'NUDITY_OR_VIOLENCE': 'Nudity or violence',
      'IMPERSONATION': 'Pretends to be someone else',
      'other': 'Something else',
    });
    return '$_temp0';
  }

  @override
  String get reportDetails => 'Details (optional)';

  @override
  String get reportDetailsHint => 'What happened?';

  @override
  String get reportSend => 'Send report';

  @override
  String get reportDone => 'Thank you. Our team will look at it.';

  @override
  String get reportNeedsReason => 'Choose a reason.';

  @override
  String get moreActions => 'More actions';

  @override
  String get petProfile => 'Pet profile';

  @override
  String get pageProfile => 'Page';

  @override
  String get privateTitle => 'This profile is private';

  @override
  String get privateBody => 'Follow it to see posts and friends.';

  @override
  String get noPostsTitle => 'No posts yet';

  @override
  String get noPostsBody => 'Photos and videos will show up here.';

  @override
  String get hiddenNote =>
      'A moderator has hidden this profile. Only you can see it.';

  @override
  String yearsOld(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count years old',
      one: '1 year old',
    );
    return '$_temp0';
  }

  @override
  String monthsOld(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count months old',
      one: '1 month old',
      zero: 'Newborn',
    );
    return '$_temp0';
  }

  @override
  String get requestsTitle => 'Requests';

  @override
  String get requestsFriends => 'Friends';

  @override
  String get requestsFollowers => 'Followers';

  @override
  String get requestsSent => 'Sent';

  @override
  String get requestsEmptyTitle => 'No requests';

  @override
  String get requestsEmptyBody => 'New requests will show up here.';

  @override
  String get accept => 'Accept';

  @override
  String get decline => 'Decline';

  @override
  String get switchProfile => 'Switch profile';

  @override
  String get addPet => 'Add a pet';

  @override
  String get createPage => 'Create a page';

  @override
  String get editProfile => 'Edit profile';

  @override
  String actingAs(String name) {
    return 'You are $name now';
  }

  @override
  String get save => 'Save';

  @override
  String get saved => 'Saved';

  @override
  String get create => 'Create';

  @override
  String get traits => 'Traits (optional)';

  @override
  String get traitsHint => 'Friendly with cats';

  @override
  String get traitsAdd => 'Add';

  @override
  String traitRemove(String trait) {
    return 'Remove $trait';
  }

  @override
  String get pageName => 'Page name';

  @override
  String get pageNameHint => 'Enter the name of your page';

  @override
  String get pageNameInvalid => 'Enter a name.';

  @override
  String get pagePhoto => 'Page picture';

  @override
  String get pageBio => 'About';

  @override
  String get pageBioHint => 'What do you offer? (optional)';

  @override
  String get category => 'Category';

  @override
  String get categoryHint => 'Select a category';

  @override
  String get categoryInvalid => 'Select a category.';

  @override
  String categoryName(String category) {
    String _temp0 = intl.Intl.selectLogic(category, {
      'PET_SHOP': 'Pet shop',
      'FOOD_SELLER': 'Food seller',
      'VET_CLINIC': 'Vet clinic',
      'SHELTER': 'Shelter',
      'GROOMER': 'Groomer',
      'TRAINER': 'Trainer',
      'other': 'Other',
    });
    return '$_temp0';
  }

  @override
  String get birthDateClear => 'Remove the birth date';

  @override
  String get settings => 'Settings';

  @override
  String get settingsOwner => 'Your details';

  @override
  String get settingsSessions => 'Logged-in phones';

  @override
  String get settingsPrivacy => 'Privacy';

  @override
  String get settingsBlocked => 'Blocked owners';

  @override
  String get settingsDelete => 'Delete account';

  @override
  String privacyFor(String name) {
    return 'For $name';
  }

  @override
  String get privateSwitch => 'Private profile';

  @override
  String get privateSwitchBody =>
      'New followers wait for your answer, and only followers see posts and friends.';

  @override
  String get blockedEmptyTitle => 'Nobody is blocked';

  @override
  String get blockedEmptyBody => 'Owners you block will show up here.';

  @override
  String get unblock => 'Unblock';

  @override
  String get unnamedOwner => 'Owner';

  @override
  String get sessionThis => 'This phone';

  @override
  String get sessionOther => 'Another phone';

  @override
  String sessionLast(String date) {
    return 'Last used $date';
  }

  @override
  String get deleteTitle => 'Delete your account';

  @override
  String get deleteBody =>
      'Your account and all your pets and pages are hidden at once. After 14 days everything is deleted for good. Log in before then to keep your account.';

  @override
  String get deleteButton => 'Delete my account';

  @override
  String get restoreTitle => 'Your account is being deleted';

  @override
  String restoreBody(String date) {
    return 'It will be gone for good after $date. Nobody can see your pets until then.';
  }

  @override
  String get restoreButton => 'Keep my account';
}
