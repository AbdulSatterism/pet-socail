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
  String get homeEmptyBody => 'Follow other pets or share your first post.';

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
  String get reelNew => 'New reel';

  @override
  String get reelFromGallery => 'Gallery';

  @override
  String get reelRecord => 'Record';

  @override
  String get reelCover => 'Cover';

  @override
  String get reelShare => 'Share reel';

  @override
  String get reelMute => 'Mute';

  @override
  String get reelUnmute => 'Unmute';

  @override
  String get reelProcessing => 'Processing your reel…';

  @override
  String get reelProcessingShort => 'Processing';

  @override
  String get reelStillProcessing => 'This reel is still processing.';

  @override
  String get reelUploadFailed => 'Your reel could not be uploaded.';

  @override
  String get reelKeepUploading => 'Keep uploading in the background';

  @override
  String reelTooLong(int count) {
    return 'Reels can be at most $count seconds.';
  }

  @override
  String reelUploading(int percent) {
    return 'Uploading… $percent%';
  }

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

  @override
  String get errorCommentsLocked => 'Comments are closed on this post.';

  @override
  String get errorPicture =>
      'This picture could not be used. Choose another one.';

  @override
  String get shareHint => 'Share a bark or meow...';

  @override
  String get postNew => 'Create post';

  @override
  String get postEdit => 'Edit post';

  @override
  String get postHint => 'What has your pet been up to?';

  @override
  String get postPublish => 'Publish';

  @override
  String get postDelete => 'Delete post';

  @override
  String get postDeleteQuestion => 'Delete this post?';

  @override
  String get postDeleted => 'The post is deleted.';

  @override
  String get postOne => 'Post';

  @override
  String get postGone => 'This post is not available.';

  @override
  String get postEdited => 'edited';

  @override
  String get picturesAdd => 'Add photos';

  @override
  String pictureRemove(int number) {
    return 'Remove photo $number';
  }

  @override
  String pictureOf(int number, int count) {
    return 'Photo $number of $count';
  }

  @override
  String picturesMax(int count) {
    return '$count of 10 photos';
  }

  @override
  String get audience => 'Who can see it';

  @override
  String audienceName(String audience) {
    String _temp0 = intl.Intl.selectLogic(audience, {
      'PUBLIC': 'Everyone',
      'FOLLOWERS': 'Followers',
      'other': 'Friends',
    });
    return '$_temp0';
  }

  @override
  String get commentsAllowed => 'Allow comments';

  @override
  String get discardTitle => 'Discard this post?';

  @override
  String get discard => 'Discard';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get more => 'more';

  @override
  String get less => 'less';

  @override
  String get share => 'Share';

  @override
  String get uploadPost => 'Publishing your post';

  @override
  String get uploadStory => 'Publishing your story';

  @override
  String uploadStep(int number, int count) {
    return 'Photo $number of $count';
  }

  @override
  String get uploadWaiting => 'No connection. Trying again…';

  @override
  String get uploadFailed => 'This was not published.';

  @override
  String get paw => 'Give a paw';

  @override
  String get pawUndo => 'Take the paw back';

  @override
  String pawCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count paws',
      one: '1 paw',
    );
    return '$_temp0';
  }

  @override
  String commentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comments',
      one: '1 comment',
    );
    return '$_temp0';
  }

  @override
  String get save_post => 'Save post';

  @override
  String get unsave_post => 'Remove from saved';

  @override
  String get reactions => 'Reactions';

  @override
  String get likedBy => 'Liked by';

  @override
  String get reactionsEmpty => 'No paws yet';

  @override
  String get comments => 'Comments';

  @override
  String get commentsEmptyTitle => 'No comments yet';

  @override
  String get commentsEmptyBody => 'Be the first to say something.';

  @override
  String commentAs(String name) {
    return 'Comment as $name...';
  }

  @override
  String replyAs(String name) {
    return 'Reply as $name...';
  }

  @override
  String replyingTo(String name) {
    return 'Replying to $name';
  }

  @override
  String get reply => 'Reply';

  @override
  String get send => 'Send';

  @override
  String repliesView(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'View $count replies',
      one: 'View 1 reply',
    );
    return '$_temp0';
  }

  @override
  String get repliesMore => 'View more replies';

  @override
  String get repliesHide => 'Hide replies';

  @override
  String get commentDelete => 'Delete comment';

  @override
  String get timeNow => 'now';

  @override
  String timeMinutes(int count) {
    return '${count}m';
  }

  @override
  String timeHours(int count) {
    return '${count}h';
  }

  @override
  String timeDays(int count) {
    return '${count}d';
  }

  @override
  String get saved_title => 'Saved posts';

  @override
  String get savedEmptyBody => 'Posts you save will show up here.';

  @override
  String get searchPosts => 'Posts';

  @override
  String get storyYours => 'Your story';

  @override
  String get storyAdd => 'Add to your story';

  @override
  String get storyNew => 'New story';

  @override
  String get storyCaption => 'Text on the story (optional)';

  @override
  String get storyShare => 'Share for 24 hours';

  @override
  String storyOf(String name) {
    return 'Story of $name';
  }

  @override
  String storySeenBy(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Seen by $count',
      one: 'Seen by 1',
      zero: 'Nobody has seen it yet',
    );
    return '$_temp0';
  }

  @override
  String get storyViewers => 'Seen by';

  @override
  String get storyDelete => 'Delete story';

  @override
  String get storyNext => 'Next story';

  @override
  String get storyPrevious => 'Previous story';

  @override
  String get close => 'Close';

  @override
  String aboutProfile(String name) {
    return 'More about $name';
  }

  @override
  String get errorCannotMessage => 'You cannot write to this profile.';

  @override
  String get errorRequestPending => 'Wait for an answer before you write more.';

  @override
  String get messages => 'Messages';

  @override
  String get messagesSearch => 'Search chats, pets or owners';

  @override
  String get messagesEmptyTitle => 'No chats yet';

  @override
  String get messagesEmptyBody =>
      'Open a profile and tap Message to start one.';

  @override
  String get messageRequests => 'Message requests';

  @override
  String requestsWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count are waiting',
      one: '1 is waiting',
    );
    return '$_temp0';
  }

  @override
  String get messageRequestsHint =>
      'From profiles that are not your friends. They do not see that you have read them.';

  @override
  String get message => 'Message';

  @override
  String get messageHint => 'Message...';

  @override
  String get online => 'Online';

  @override
  String get typing => 'typing...';

  @override
  String requestQuestion(String name) {
    return '$name is not your friend. Do you want to chat?';
  }

  @override
  String requestWaits(String name) {
    return '$name has to accept your message first.';
  }

  @override
  String get chatClosed => 'You cannot write to this profile.';

  @override
  String chatStart(String name) {
    return 'Say hello to $name.';
  }

  @override
  String get chatDelete => 'Delete chat';

  @override
  String chatDeleteQuestion(String name) {
    return 'Delete this chat for you? $name keeps it.';
  }

  @override
  String get chatMute => 'Mute notifications';

  @override
  String get chatUnmute => 'Turn notifications on';

  @override
  String get chatPhoto => 'Photo';

  @override
  String get chatPost => 'Shared a post';

  @override
  String get chatStory => 'Replied to a story';

  @override
  String get chatPostGone => 'This post is not available to you.';

  @override
  String get chatStoryGone => 'The story has ended.';

  @override
  String get messageRemoved => 'Removed by a moderator';

  @override
  String messageYou(String text) {
    return 'You: $text';
  }

  @override
  String get messageCopy => 'Copy';

  @override
  String get messageDeleteForMe => 'Delete for me';

  @override
  String get messageCopied => 'Copied';

  @override
  String get messageSending => 'Sending';

  @override
  String get messageWaiting => 'Waiting for a connection';

  @override
  String get messageFailed => 'Not sent. Tap to try again.';

  @override
  String get messageSent => 'Sent';

  @override
  String get messageSeen => 'Seen';

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get shareWith => 'Send to';

  @override
  String get shareOutside => 'Share a link';

  @override
  String shareSent(String name) {
    return 'Sent to $name';
  }

  @override
  String get storyReplyHint => 'Message...';

  @override
  String get storyReplied => 'Your answer is on its way.';

  @override
  String get notifications => 'Notifications';

  @override
  String get notificationsEmptyTitle => 'Nothing new';

  @override
  String get notificationsEmptyBody =>
      'Paws, comments and new friends will show up here.';

  @override
  String get notificationsAllRead => 'Mark all as read';

  @override
  String whoOne(String name) {
    return '$name';
  }

  @override
  String whoMany(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$name and $count others',
      one: '$name and 1 other',
    );
    return '$_temp0';
  }

  @override
  String nFollow(String who, String pet) {
    return '$who started following $pet';
  }

  @override
  String nFollowRequest(String who, String pet) {
    return '$who wants to follow $pet';
  }

  @override
  String nFriendRequest(String who, String pet) {
    return '$who sent $pet a friend request';
  }

  @override
  String nFriendAccepted(String who, String pet) {
    return '$who and $pet are friends now';
  }

  @override
  String nReaction(String who, String pet) {
    return '$who gave $pet\'s post a paw';
  }

  @override
  String nComment(String who, String pet) {
    return '$who commented on $pet\'s post';
  }

  @override
  String nReply(String who, String pet) {
    return '$who replied to $pet';
  }

  @override
  String nMention(String who, String pet) {
    return '$who mentioned $pet';
  }

  @override
  String get settingsPush => 'Push notifications';

  @override
  String get pushMessages => 'Messages';

  @override
  String get pushFriends => 'Followers and friends';

  @override
  String get pushReactions => 'Paws';

  @override
  String get pushComments => 'Comments, replies and mentions';

  @override
  String get pushAnnouncements => 'News from BarkSocial';

  @override
  String get pushHint =>
      'These arrive while the app is closed. Everything still shows up in the app.';

  @override
  String whoMayMessage(String name) {
    return 'Who may write to $name';
  }

  @override
  String policyName(String policy) {
    String _temp0 = intl.Intl.selectLogic(policy, {
      'EVERYONE': 'Everyone',
      'FRIENDS': 'Friends only',
      'other': 'Nobody',
    });
    return '$_temp0';
  }

  @override
  String unread(int count) {
    return '$count unread';
  }

  @override
  String get open => 'Open';
}
