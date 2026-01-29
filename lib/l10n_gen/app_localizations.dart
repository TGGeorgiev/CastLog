import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_bg.dart';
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
/// import 'l10n_gen/app_localizations.dart';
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
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('bg'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'CastLog'**
  String get appTitle;

  /// No description provided for @feedTitle.
  ///
  /// In en, this message translates to:
  /// **'Feed'**
  String get feedTitle;

  /// No description provided for @myCatchesTitle.
  ///
  /// In en, this message translates to:
  /// **'My Catches'**
  String get myCatchesTitle;

  /// No description provided for @addCatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Catch'**
  String get addCatchTitle;

  /// No description provided for @editCatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Catch'**
  String get editCatchTitle;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get loginTitle;

  /// No description provided for @googleSignInFailed.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in failed. Please try again.'**
  String get googleSignInFailed;

  /// No description provided for @retryUploads.
  ///
  /// In en, this message translates to:
  /// **'Retry uploads'**
  String get retryUploads;

  /// No description provided for @retryFinished.
  ///
  /// In en, this message translates to:
  /// **'Retry finished'**
  String get retryFinished;

  /// No description provided for @offlineWillRetryLater.
  ///
  /// In en, this message translates to:
  /// **'You look offline — will retry later'**
  String get offlineWillRetryLater;

  /// No description provided for @deleteCatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete catch?'**
  String get deleteCatchTitle;

  /// No description provided for @deleteCatchBody.
  ///
  /// In en, this message translates to:
  /// **'This action cannot be undone.'**
  String get deleteCatchBody;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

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

  /// No description provided for @noCatchesYetTitle.
  ///
  /// In en, this message translates to:
  /// **'No catches yet'**
  String get noCatchesYetTitle;

  /// No description provided for @noCatchesYetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap the + button to take a photo and save your catch.'**
  String get noCatchesYetSubtitle;

  /// No description provided for @noPublicCatchesTitle.
  ///
  /// In en, this message translates to:
  /// **'No public catches yet'**
  String get noPublicCatchesTitle;

  /// No description provided for @noPublicCatchesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'When someone marks a catch as Public, it will show up here.'**
  String get noPublicCatchesSubtitle;

  /// No description provided for @caughtOn.
  ///
  /// In en, this message translates to:
  /// **'Caught on'**
  String get caughtOn;

  /// No description provided for @shareToFeed.
  ///
  /// In en, this message translates to:
  /// **'Share to Feed'**
  String get shareToFeed;

  /// No description provided for @sharing.
  ///
  /// In en, this message translates to:
  /// **'Sharing…'**
  String get sharing;

  /// No description provided for @shared.
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get shared;

  /// No description provided for @sharedToFeedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Shared to Feed ✅'**
  String get sharedToFeedSuccess;

  /// No description provided for @offlineWillSyncLater.
  ///
  /// In en, this message translates to:
  /// **'Looks offline — will sync when connection returns'**
  String get offlineWillSyncLater;

  /// No description provided for @unknownSpecies.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknownSpecies;

  /// No description provided for @catchTitleFallback.
  ///
  /// In en, this message translates to:
  /// **'Catch'**
  String get catchTitleFallback;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @photoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Photo unavailable'**
  String get photoUnavailable;

  /// No description provided for @downloadPhoto.
  ///
  /// In en, this message translates to:
  /// **'Download photo'**
  String get downloadPhoto;

  /// No description provided for @savingToGallery.
  ///
  /// In en, this message translates to:
  /// **'Saving to Gallery…'**
  String get savingToGallery;

  /// No description provided for @savedToGallery.
  ///
  /// In en, this message translates to:
  /// **'Saved to Gallery ✅'**
  String get savedToGallery;

  /// No description provided for @galleryPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Permission required to save to Gallery'**
  String get galleryPermissionDenied;

  /// No description provided for @photoUnavailableOffline.
  ///
  /// In en, this message translates to:
  /// **'Photo isn’t available offline yet'**
  String get photoUnavailableOffline;

  /// No description provided for @saveToGalleryFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save to Gallery'**
  String get saveToGalleryFailed;

  /// No description provided for @saveToGalleryFailedWithError.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save to Gallery: {error}'**
  String saveToGalleryFailedWithError(Object error);

  /// No description provided for @errorPrefix.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String errorPrefix(Object error);

  /// No description provided for @retryFailed.
  ///
  /// In en, this message translates to:
  /// **'Retry failed: {error}'**
  String retryFailed(Object error);

  /// No description provided for @shareFailed.
  ///
  /// In en, this message translates to:
  /// **'Share failed: {error}'**
  String shareFailed(Object error);

  /// No description provided for @selectDate.
  ///
  /// In en, this message translates to:
  /// **'Select date'**
  String get selectDate;

  /// No description provided for @selectCatchDate.
  ///
  /// In en, this message translates to:
  /// **'Select catch date'**
  String get selectCatchDate;

  /// No description provided for @pleaseAddPhoto.
  ///
  /// In en, this message translates to:
  /// **'Please add a photo'**
  String get pleaseAddPhoto;

  /// No description provided for @retake.
  ///
  /// In en, this message translates to:
  /// **'Retake'**
  String get retake;

  /// No description provided for @saving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get saving;

  /// No description provided for @savingAndSharing.
  ///
  /// In en, this message translates to:
  /// **'Saving & sharing…'**
  String get savingAndSharing;

  /// No description provided for @savingPhotoOffline.
  ///
  /// In en, this message translates to:
  /// **'Saving photo offline…'**
  String get savingPhotoOffline;

  /// No description provided for @notSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Not signed in'**
  String get notSignedIn;

  /// No description provided for @saveFailed.
  ///
  /// In en, this message translates to:
  /// **'Save failed: {error}'**
  String saveFailed(Object error);

  /// No description provided for @saveCatch.
  ///
  /// In en, this message translates to:
  /// **'Save Catch'**
  String get saveCatch;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChanges;

  /// No description provided for @saveAndShare.
  ///
  /// In en, this message translates to:
  /// **'Save & Share'**
  String get saveAndShare;

  /// No description provided for @speciesLabel.
  ///
  /// In en, this message translates to:
  /// **'Species'**
  String get speciesLabel;

  /// No description provided for @speciesHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. carp, perch, pike…'**
  String get speciesHint;

  /// No description provided for @weightLabel.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get weightLabel;

  /// No description provided for @lengthLabel.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get lengthLabel;

  /// No description provided for @locationLabel.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get locationLabel;

  /// No description provided for @locationHint.
  ///
  /// In en, this message translates to:
  /// **'Optional (e.g. under the bridge)'**
  String get locationHint;

  /// No description provided for @optional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get optional;

  /// No description provided for @kgUnit.
  ///
  /// In en, this message translates to:
  /// **'kg'**
  String get kgUnit;

  /// No description provided for @cmUnit.
  ///
  /// In en, this message translates to:
  /// **'cm'**
  String get cmUnit;

  /// No description provided for @weightRangeError.
  ///
  /// In en, this message translates to:
  /// **'0.01 – 200 kg'**
  String get weightRangeError;

  /// No description provided for @lengthRangeError.
  ///
  /// In en, this message translates to:
  /// **'1 – 500 cm'**
  String get lengthRangeError;

  /// No description provided for @catchSavedUploadMayRetry.
  ///
  /// In en, this message translates to:
  /// **'Catch saved ✅'**
  String get catchSavedUploadMayRetry;

  /// No description provided for @catchSavedUploadWillRetry.
  ///
  /// In en, this message translates to:
  /// **'Catch saved ✅. The photo will upload when connection is available.'**
  String get catchSavedUploadWillRetry;

  /// No description provided for @catchSavedAndSharedUploadMayRetry.
  ///
  /// In en, this message translates to:
  /// **'Catch saved & shared ✅'**
  String get catchSavedAndSharedUploadMayRetry;

  /// No description provided for @catchSavedAndSharedUploadWillRetry.
  ///
  /// In en, this message translates to:
  /// **'Catch saved & shared ✅. The photo will upload when connection is available.'**
  String get catchSavedAndSharedUploadWillRetry;

  /// No description provided for @requiredField.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get requiredField;

  /// No description provided for @enterValidWeight.
  ///
  /// In en, this message translates to:
  /// **'Enter valid weight'**
  String get enterValidWeight;

  /// No description provided for @waterLabel.
  ///
  /// In en, this message translates to:
  /// **'Lake / River'**
  String get waterLabel;

  /// No description provided for @updateFailed.
  ///
  /// In en, this message translates to:
  /// **'Update failed: {error}'**
  String updateFailed(Object error);

  /// No description provided for @catchDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Catch Details'**
  String get catchDetailsTitle;

  /// No description provided for @catchNoLongerExists.
  ///
  /// In en, this message translates to:
  /// **'This catch no longer exists.'**
  String get catchNoLongerExists;

  /// No description provided for @catchDeleted.
  ///
  /// In en, this message translates to:
  /// **'Catch deleted'**
  String get catchDeleted;

  /// No description provided for @deleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Delete failed: {error}'**
  String deleteFailed(Object error);

  /// No description provided for @createdLabel.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get createdLabel;

  /// No description provided for @updatedLabel.
  ///
  /// In en, this message translates to:
  /// **'Updated'**
  String get updatedLabel;

  /// No description provided for @unknownValue.
  ///
  /// In en, this message translates to:
  /// **'...'**
  String get unknownValue;

  /// No description provided for @addCatchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add catch'**
  String get addCatchTooltip;

  /// No description provided for @navFeed.
  ///
  /// In en, this message translates to:
  /// **'Feed'**
  String get navFeed;

  /// No description provided for @navMyCatches.
  ///
  /// In en, this message translates to:
  /// **'My Catches'**
  String get navMyCatches;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @signedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in as'**
  String get signedInAs;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// No description provided for @shareShort.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get shareShort;

  /// No description provided for @sharedShort.
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get sharedShort;

  /// No description provided for @cameraTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get cameraTitle;

  /// No description provided for @cameraNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Camera not available'**
  String get cameraNotAvailable;

  /// No description provided for @cameraTakePhotoFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to take photo'**
  String get cameraTakePhotoFailed;

  /// No description provided for @galleryOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to open gallery'**
  String get galleryOpenFailed;

  /// No description provided for @moreActions.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get moreActions;

  /// No description provided for @sortByDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get sortByDate;

  /// No description provided for @sortByKg.
  ///
  /// In en, this message translates to:
  /// **'Weight (kg)'**
  String get sortByKg;

  /// No description provided for @sortByCm.
  ///
  /// In en, this message translates to:
  /// **'Length (cm)'**
  String get sortByCm;

  /// No description provided for @sortByLabel.
  ///
  /// In en, this message translates to:
  /// **'Sort by: {value}'**
  String sortByLabel(Object value);

  /// No description provided for @unshare.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing'**
  String get unshare;

  /// No description provided for @unshareCatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing?'**
  String get unshareCatchTitle;

  /// No description provided for @unshareCatchBody.
  ///
  /// In en, this message translates to:
  /// **'This catch will be removed from the Feed.'**
  String get unshareCatchBody;

  /// No description provided for @unsharedFromFeedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Catch is no longer shared.'**
  String get unsharedFromFeedSuccess;

  /// No description provided for @unshareFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to stop sharing: {error}'**
  String unshareFailed(Object error);

  /// No description provided for @confirmDownloadPhotoBody.
  ///
  /// In en, this message translates to:
  /// **'Do you want to save this photo to your Gallery?'**
  String get confirmDownloadPhotoBody;

  /// No description provided for @confirmShareToFeedBody.
  ///
  /// In en, this message translates to:
  /// **'Do you want to share this catch to the Feed?'**
  String get confirmShareToFeedBody;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// No description provided for @register.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get register;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get alreadyHaveAccount;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @enterValidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get enterValidEmail;

  /// No description provided for @invalidEmailOrPassword.
  ///
  /// In en, this message translates to:
  /// **'Invalid email or password'**
  String get invalidEmailOrPassword;

  /// No description provided for @emailAlreadyInUse.
  ///
  /// In en, this message translates to:
  /// **'This email is already in use'**
  String get emailAlreadyInUse;

  /// No description provided for @weakPassword.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get weakPassword;

  /// No description provided for @passwordResetEmailSent.
  ///
  /// In en, this message translates to:
  /// **'Password reset email sent. Check your inbox.'**
  String get passwordResetEmailSent;

  /// No description provided for @useEmailInstead.
  ///
  /// In en, this message translates to:
  /// **'Use email instead'**
  String get useEmailInstead;

  /// No description provided for @hideEmail.
  ///
  /// In en, this message translates to:
  /// **'Hide email login'**
  String get hideEmail;

  /// No description provided for @googleTab.
  ///
  /// In en, this message translates to:
  /// **'Google'**
  String get googleTab;

  /// No description provided for @emailTab.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailTab;

  /// No description provided for @googleLoginHint.
  ///
  /// In en, this message translates to:
  /// **'Fast sign-in with your Google account.'**
  String get googleLoginHint;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordsDoNotMatch;

  /// No description provided for @emailNotVerified.
  ///
  /// In en, this message translates to:
  /// **'Email not verified. Open your inbox, confirm your email, then try again.'**
  String get emailNotVerified;

  /// No description provided for @verificationEmailSent.
  ///
  /// In en, this message translates to:
  /// **'Verification email sent. Please check your inbox.'**
  String get verificationEmailSent;

  /// No description provided for @resetPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetPasswordTitle;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @authOffline.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Please try again.'**
  String get authOffline;

  /// No description provided for @showHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Show/hide password'**
  String get showHidePassword;

  /// No description provided for @verifyEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify email'**
  String get verifyEmailTitle;

  /// No description provided for @verifyEmailBody.
  ///
  /// In en, this message translates to:
  /// **'We sent a verification email to: {email}\n\nPlease verify it before logging in.'**
  String verifyEmailBody(Object email);

  /// No description provided for @iVerifiedCheckAgain.
  ///
  /// In en, this message translates to:
  /// **'I verified — check again'**
  String get iVerifiedCheckAgain;

  /// No description provided for @resendVerificationEmail.
  ///
  /// In en, this message translates to:
  /// **'Resend verification email'**
  String get resendVerificationEmail;

  /// No description provided for @verifyEmailSpamHint.
  ///
  /// In en, this message translates to:
  /// **'Tip: Check Spam/Promotions folders.'**
  String get verifyEmailSpamHint;

  /// No description provided for @emailVerifiedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Email verified ✅ You can continue.'**
  String get emailVerifiedSuccess;

  /// No description provided for @verificationEmailTooSoon.
  ///
  /// In en, this message translates to:
  /// **'A verification email was already sent. Please wait a bit and try again.'**
  String get verificationEmailTooSoon;

  /// No description provided for @sendingEmail.
  ///
  /// In en, this message translates to:
  /// **'Sending email…'**
  String get sendingEmail;

  /// No description provided for @checkingVerification.
  ///
  /// In en, this message translates to:
  /// **'Checking verification…'**
  String get checkingVerification;

  /// No description provided for @anonymousUser.
  ///
  /// In en, this message translates to:
  /// **'Anonymous angler'**
  String get anonymousUser;

  /// No description provided for @rigLabel.
  ///
  /// In en, this message translates to:
  /// **'Rig'**
  String get rigLabel;

  /// No description provided for @groundbaitLabel.
  ///
  /// In en, this message translates to:
  /// **'Groundbait'**
  String get groundbaitLabel;

  /// No description provided for @baitLureLabel.
  ///
  /// In en, this message translates to:
  /// **'Bait/Lure'**
  String get baitLureLabel;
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
      <String>['bg', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'bg':
      return AppLocalizationsBg();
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
