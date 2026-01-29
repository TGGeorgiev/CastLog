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
  String get unknownSpecies => 'Unknown';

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
  String get weightRangeError => '0.01 – 200 kg';

  @override
  String get lengthRangeError => '1 – 500 cm';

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
  String get anonymousUser => 'Anonymous angler';

  @override
  String get rigLabel => 'Rig';

  @override
  String get groundbaitLabel => 'Groundbait';

  @override
  String get baitLureLabel => 'Bait/Lure';
}
