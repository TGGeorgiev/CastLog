// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'CastLog';

  @override
  String get feedTitle => 'Feed';

  @override
  String get myCatchesTitle => 'My Catches';

  @override
  String get addCatchTitle => 'Add Catch';

  @override
  String get editCatchTitle => 'Edit Catch';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get loginTitle => 'Login';

  @override
  String get googleSignInFailed => 'Google sign-in failed. Please try again.';

  @override
  String get retryUploads => 'Retry uploads';

  @override
  String get retryFinished => 'Retry finished';

  @override
  String get offlineWillRetryLater => 'You look offline — will retry later';

  @override
  String get deleteCatchTitle => 'Delete catch?';

  @override
  String get deleteCatchBody => 'This action cannot be undone.';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get noCatchesYetTitle => 'No catches yet';

  @override
  String get noCatchesYetSubtitle =>
      'Tap the + button to take a photo and save your catch.';

  @override
  String get noPublicCatchesTitle => 'No public catches yet';

  @override
  String get noPublicCatchesSubtitle =>
      'When someone marks a catch as Public, it will show up here.';

  @override
  String get caughtOn => 'Caught on';

  @override
  String get shareToFeed => 'Share to Feed';

  @override
  String get sharing => 'Sharing…';

  @override
  String get shared => 'Shared';

  @override
  String get sharedToFeedSuccess => 'Shared to Feed ✅';

  @override
  String get offlineWillSyncLater =>
      'Looks offline — will sync when connection returns';

  @override
  String get unknownSpecies => 'Catch';

  @override
  String get catchTitleFallback => 'Catch';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get refresh => 'Refresh';

  @override
  String get tryAgain => 'Try again';

  @override
  String get photoUnavailable => 'Photo unavailable';

  @override
  String get downloadPhoto => 'Download photo';

  @override
  String get savingToGallery => 'Saving to Gallery…';

  @override
  String get savedToGallery => 'Saved to Gallery ✅';

  @override
  String get galleryPermissionDenied =>
      'Permission required to save to Gallery';

  @override
  String get photoUnavailableOffline => 'Photo isn’t available offline yet';

  @override
  String get saveToGalleryFailed => 'Couldn’t save to Gallery';

  @override
  String saveToGalleryFailedWithError(Object error) {
    return 'Couldn’t save to Gallery: $error';
  }

  @override
  String errorPrefix(Object error) {
    return 'Error: $error';
  }

  @override
  String retryFailed(Object error) {
    return 'Retry failed: $error';
  }

  @override
  String shareFailed(Object error) {
    return 'Share failed: $error';
  }

  @override
  String get selectDate => 'Select date';

  @override
  String get selectCatchDate => 'Select catch date';

  @override
  String get pleaseAddPhoto => 'Please add a photo';

  @override
  String get retake => 'Retake';

  @override
  String get saving => 'Saving…';

  @override
  String get savingAndSharing => 'Saving & sharing…';

  @override
  String get savingPhotoOffline => 'Saving photo offline…';

  @override
  String get notSignedIn => 'Not signed in';

  @override
  String saveFailed(Object error) {
    return 'Save failed: $error';
  }

  @override
  String get saveCatch => 'Save Catch';

  @override
  String get saveChanges => 'Save changes';

  @override
  String get saveAndShare => 'Save & Share';

  @override
  String get speciesLabel => 'Species';

  @override
  String get speciesHint => 'e.g. carp, perch, pike…';

  @override
  String get weightLabel => 'Weight';

  @override
  String get lengthLabel => 'Length';

  @override
  String get locationLabel => 'Location';

  @override
  String get locationHint => 'Optional (e.g. under the bridge)';

  @override
  String get optional => 'Optional';

  @override
  String get kgUnit => 'kg';

  @override
  String get cmUnit => 'cm';

  @override
  String get weightRangeError => '0.01 – 400 kg';

  @override
  String get lengthRangeError => '1 – 300 cm';

  @override
  String get catchSavedUploadMayRetry => 'Catch saved ✅';

  @override
  String get catchSavedUploadWillRetry =>
      'Catch saved ✅. The photo will upload when connection is available.';

  @override
  String get catchSavedAndSharedUploadMayRetry => 'Catch saved & shared ✅';

  @override
  String get catchSavedAndSharedUploadWillRetry =>
      'Catch saved & shared ✅. The photo will upload when connection is available.';

  @override
  String get requiredField => 'Required';

  @override
  String get enterValidWeight => 'Enter valid weight';

  @override
  String get waterLabel => 'Lake / River';

  @override
  String updateFailed(Object error) {
    return 'Update failed: $error';
  }

  @override
  String get catchDetailsTitle => 'Catch Details';

  @override
  String get catchNoLongerExists => 'This catch no longer exists.';

  @override
  String get catchDeleted => 'Catch deleted';

  @override
  String deleteFailed(Object error) {
    return 'Delete failed: $error';
  }

  @override
  String get createdLabel => 'Created';

  @override
  String get updatedLabel => 'Updated';

  @override
  String get unknownValue => '...';

  @override
  String get addCatchTooltip => 'Add catch';

  @override
  String get navFeed => 'Feed';

  @override
  String get navMyCatches => 'My Catches';

  @override
  String get navSettings => 'Settings';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get signedInAs => 'Signed in as';

  @override
  String get logout => 'Logout';

  @override
  String get shareShort => 'Share';

  @override
  String get sharedShort => 'Shared';

  @override
  String get cameraTitle => 'Camera';

  @override
  String get cameraNotAvailable => 'Camera not available';

  @override
  String get cameraTakePhotoFailed => 'Failed to take photo';

  @override
  String get galleryOpenFailed => 'Failed to open gallery';

  @override
  String get moreActions => 'More actions';

  @override
  String get sortByDate => 'Date';

  @override
  String get sortByKg => 'Weight (kg)';

  @override
  String get sortByCm => 'Length (cm)';

  @override
  String sortByLabel(Object value) {
    return 'Sort by: $value';
  }

  @override
  String get unshare => 'Stop sharing';

  @override
  String get unshareCatchTitle => 'Stop sharing?';

  @override
  String get unshareCatchBody => 'This catch will be removed from the Feed.';

  @override
  String get unsharedFromFeedSuccess => 'Catch is no longer shared.';

  @override
  String unshareFailed(Object error) {
    return 'Failed to stop sharing: $error';
  }

  @override
  String get confirmDownloadPhotoBody =>
      'Do you want to save this photo to your Gallery?';

  @override
  String get confirmShareToFeedBody =>
      'Do you want to share this catch to the Feed?';

  @override
  String get login => 'Login';

  @override
  String get register => 'Register';

  @override
  String get createAccount => 'Create account';

  @override
  String get alreadyHaveAccount => 'Already have an account?';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get enterValidEmail => 'Enter a valid email';

  @override
  String get invalidEmailOrPassword => 'Invalid email or password';

  @override
  String get emailAlreadyInUse => 'This email is already in use';

  @override
  String get weakPassword => 'Password must be at least 6 characters';

  @override
  String get passwordResetEmailSent =>
      'Password reset email sent. Check your inbox.';

  @override
  String get useEmailInstead => 'Use email instead';

  @override
  String get hideEmail => 'Hide email login';

  @override
  String get googleTab => 'Google';

  @override
  String get emailTab => 'Email';

  @override
  String get googleLoginHint => 'Fast sign-in with your Google account.';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match';

  @override
  String get emailNotVerified =>
      'Email not verified. Open your inbox, confirm your email, then try again.';

  @override
  String get verificationEmailSent =>
      'Verification email sent. Please check your inbox.';

  @override
  String get resetPasswordTitle => 'Reset password';

  @override
  String get send => 'Send';

  @override
  String get authOffline => 'No internet connection. Please try again.';

  @override
  String get showHidePassword => 'Show/hide password';

  @override
  String get verifyEmailTitle => 'Verify email';

  @override
  String verifyEmailBody(Object email) {
    return 'We sent a verification email to: $email\n\nPlease verify it before logging in.';
  }

  @override
  String get iVerifiedCheckAgain => 'I verified — check again';

  @override
  String get resendVerificationEmail => 'Resend verification email';

  @override
  String get verifyEmailSpamHint => 'Tip: Check Spam/Promotions folders.';

  @override
  String get emailVerifiedSuccess => 'Email verified ✅ You can continue.';

  @override
  String get verificationEmailTooSoon =>
      'A verification email was already sent. Please wait a bit and try again.';

  @override
  String get sendingEmail => 'Sending email…';

  @override
  String get checkingVerification => 'Checking verification…';

  @override
  String get rigLabel => 'Rig';

  @override
  String get groundbaitLabel => 'Groundbait';

  @override
  String get baitLureLabel => 'Bait/Lure';

  @override
  String get commonOk => 'OK';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonSave => 'Save';

  @override
  String get commonConfirm => 'Confirm';

  @override
  String get commonApply => 'Apply';

  @override
  String get commonSaved => 'Saved.';

  @override
  String get commonGenericError => 'Something went wrong. Please try again.';

  @override
  String get settingsSectionAccount => 'Account';

  @override
  String get settingsSectionInfo => 'Info';

  @override
  String get settingsDefaultUserName => 'User';

  @override
  String get settingsDisplayNameNotSet =>
      'Not set (will show a default name in the community)';

  @override
  String get settingsDisplayNameTitle => 'Name in Community';

  @override
  String get settingsDisplayNameHint => 'e.g. George';

  @override
  String get settingsDisplayNameHelper =>
      'This name is visible to others in the Community.';

  @override
  String get settingsDisplayNameTooShort =>
      'Name must be at least 2 characters.';

  @override
  String get settingsDisplayNameTooLong => 'Name can be up to 30 characters.';

  @override
  String get settingsDisplayNameSaved => 'Name updated.';

  @override
  String get settingsLogoutTitle => 'Log out';

  @override
  String get settingsLogoutConfirm => 'Are you sure you want to log out?';

  @override
  String get settingsLanguageTitle => 'Language';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguageBulgarian => 'Bulgarian';

  @override
  String get settingsAboutTitle => 'About CastLog';

  @override
  String get settingsAboutBody =>
      'CastLog helps you log your catches and share selected ones in the Community.\n\n• Add catches with a photo and details\n• Share (or unshare) catches anytime\n• Your Community name is editable in Settings\n';

  @override
  String get settingsPrivacyTitle => 'Privacy';

  @override
  String get settingsPrivacySubtitle => 'What does “Shared” mean?';

  @override
  String get settingsPrivacyBody =>
      'When a catch is marked as Shared:\n\n• It appears in the Community screen.\n• Others can see the photo and the fields shown in the Community.\n• Your Community name is visible.\n• If you unshare the catch, it disappears from the Community.\n• Be careful with location: it can reveal favorite spots.\n';

  @override
  String get settingsCommunityVisibilityTitle => 'Community visibility';

  @override
  String get settingsFeedGroupCoreTitle => 'Core details';

  @override
  String get settingsFeedGroupCoreSubtitle => 'Species, weight, length';

  @override
  String get settingsFeedGroupTackleTitle => 'Tackle & bait';

  @override
  String get settingsFeedGroupTackleSubtitle => 'Rig, bait/lure, groundbait';

  @override
  String get settingsFeedGroupMetaTitle => 'Time & place';

  @override
  String get settingsFeedGroupMetaSubtitle =>
      'Date and location (if available)';

  @override
  String get settingsDeleteAccountMenu => 'Delete account';

  @override
  String get settingsDeleteAccountMenuHint =>
      'Deletes your account and all your catches/photos';

  @override
  String get settingsDeleteAccountTitle => 'Delete account';

  @override
  String get settingsDeleteAccountBody =>
      'This will permanently delete your account and all your catches (including photos). This cannot be undone.';

  @override
  String get settingsDeleteAccountConfirmWord => 'DELETE';

  @override
  String settingsDeleteAccountTypeToConfirm(Object word) {
    return 'To confirm, type: $word';
  }

  @override
  String get settingsDeleteAccountAction => 'Delete';

  @override
  String get settingsDeleteAccountNotConfirmed =>
      'Delete cancelled / not confirmed.';

  @override
  String get settingsReauthPasswordTitle => 'Confirm with password';

  @override
  String get settingsReauthPasswordLabel => 'Password';

  @override
  String settingsReauthFailed(Object message) {
    return 'Confirmation failed. $message';
  }

  @override
  String get settingsDeleteRequiresRecentLogin =>
      'Please sign in again and try deleting your account.';

  @override
  String settingsDeleteFailed(Object message) {
    return 'Delete failed. $message';
  }

  @override
  String get defaultDisplayNamePrefix => 'Angler';

  @override
  String get photoLabel => 'Photo';

  @override
  String get commonContinue => 'Continue';

  @override
  String get addCatchPhotoHint =>
      'Only the photo is required. Details are optional.';

  @override
  String get commonBack => 'Back';

  @override
  String get commonChoose => 'Choose';

  @override
  String get settingsThemeTitle => 'Theme';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get viewGrid => 'Grid';

  @override
  String get viewList => 'List';

  @override
  String get emptyStateTip => 'Tap + to add your first catch!';

  @override
  String get quickFillTitle => 'Quick Fill';

  @override
  String get quickFillSubtitle => 'Recently used values';

  @override
  String get recentlyUsed => 'Recently used';

  @override
  String get tapToFill => 'Tap to fill';

  @override
  String get saveToGallery => 'Save to Gallery';

  @override
  String get permissionDenied => 'Permission required to save to Gallery';

  @override
  String get dateSelected => 'Date selected';

  @override
  String get save => 'Save';

  @override
  String get download => 'Download';
}
