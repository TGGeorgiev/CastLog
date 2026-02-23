// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Bulgarian (`bg`).
class AppLocalizationsBg extends AppLocalizations {
  AppLocalizationsBg([String locale = 'bg']) : super(locale);

  @override
  String get appTitle => 'CastLog';

  @override
  String get feedTitle => 'Общност';

  @override
  String get myCatchesTitle => 'Моите улови';

  @override
  String get addCatchTitle => 'Добави улов';

  @override
  String get editCatchTitle => 'Редакция на улов';

  @override
  String get continueWithGoogle => 'Продължи с Google';

  @override
  String get loginTitle => 'Вход';

  @override
  String get googleSignInFailed => 'Неуспешен вход с Google. Опитай отново.';

  @override
  String get retryUploads => 'Повтори качванията';

  @override
  String get retryFinished => 'Повторението приключи';

  @override
  String get offlineWillRetryLater => 'Изглежда си офлайн — ще опита по-късно';

  @override
  String get deleteCatchTitle => 'Да изтрия ли улова?';

  @override
  String get deleteCatchBody => 'Действието не може да се върне назад.';

  @override
  String get cancel => 'Отказ';

  @override
  String get delete => 'Изтрий';

  @override
  String get edit => 'Редакция';

  @override
  String get noCatchesYetTitle => 'Няма улови';

  @override
  String get noCatchesYetSubtitle => 'Натисни +, за да снимаш и запазиш улов.';

  @override
  String get noPublicCatchesTitle => 'Няма публични улови';

  @override
  String get noPublicCatchesSubtitle =>
      'Когато някой отбележи улов като публичен, ще се показва тук.';

  @override
  String get caughtOn => 'Уловен на';

  @override
  String get shareToFeed => 'Сподели в общността';

  @override
  String get sharing => 'Споделяне…';

  @override
  String get shared => 'Споделено';

  @override
  String get sharedToFeedSuccess => 'Споделено в общността ✅';

  @override
  String get offlineWillSyncLater =>
      'Офлайн си — ще се синхронизира при връзка';

  @override
  String get unknownSpecies => 'Улов';

  @override
  String get catchTitleFallback => 'Улов';

  @override
  String get errorGeneric => 'Възникна проблем. Опитай отново.';

  @override
  String get refresh => 'Обнови';

  @override
  String get tryAgain => 'Опитай пак';

  @override
  String get photoUnavailable => 'Снимката не е налична';

  @override
  String get downloadPhoto => 'Свали снимката';

  @override
  String get savingToGallery => 'Запазване в Галерия…';

  @override
  String get savedToGallery => 'Запазено в Галерия ✅';

  @override
  String get galleryPermissionDenied =>
      'Нужно е разрешение за запазване в Галерия';

  @override
  String get photoUnavailableOffline => 'Снимката още не е налична офлайн';

  @override
  String get saveToGalleryFailed => 'Неуспешно запазване в Галерия';

  @override
  String saveToGalleryFailedWithError(Object error) {
    return 'Неуспешно запазване в Галерия: $error';
  }

  @override
  String errorPrefix(Object error) {
    return 'Грешка: $error';
  }

  @override
  String retryFailed(Object error) {
    return 'Неуспешно повторение: $error';
  }

  @override
  String shareFailed(Object error) {
    return 'Неуспешно споделяне: $error';
  }

  @override
  String get selectDate => 'Избери дата';

  @override
  String get selectCatchDate => 'Избери дата на улова';

  @override
  String get pleaseAddPhoto => 'Моля, добави снимка';

  @override
  String get retake => 'Снимай пак';

  @override
  String get saving => 'Запазване…';

  @override
  String get savingAndSharing => 'Запазване и споделяне…';

  @override
  String get savingPhotoOffline => 'Запазване на снимката офлайн…';

  @override
  String get notSignedIn => 'Не си влязъл в профила';

  @override
  String saveFailed(Object error) {
    return 'Неуспешно запазване: $error';
  }

  @override
  String get saveCatch => 'Запази улова';

  @override
  String get saveChanges => 'Запази промените';

  @override
  String get saveAndShare => 'Запази и сподели';

  @override
  String get speciesLabel => 'Вид риба';

  @override
  String get speciesHint => 'напр. шаран, костур, щука…';

  @override
  String get weightLabel => 'Тегло';

  @override
  String get lengthLabel => 'Дължина';

  @override
  String get locationLabel => 'Място';

  @override
  String get locationHint => 'По избор (напр. под моста)';

  @override
  String get optional => 'По избор';

  @override
  String get kgUnit => 'кг';

  @override
  String get cmUnit => 'см';

  @override
  String get weightRangeError => '0,01 – 400 кг';

  @override
  String get lengthRangeError => '1 – 300 см';

  @override
  String get catchSavedUploadMayRetry => 'Уловът е запазен ✅';

  @override
  String get catchSavedUploadWillRetry =>
      'Уловът е запазен ✅. Снимката ще се качи, когато има интернет връзка.';

  @override
  String get catchSavedAndSharedUploadMayRetry =>
      'Уловът е запазен и споделен ✅';

  @override
  String get catchSavedAndSharedUploadWillRetry =>
      'Уловът е запазен и споделен ✅. Снимката ще се качи, когато има интернет връзка.';

  @override
  String get requiredField => 'Задължително поле';

  @override
  String get enterValidWeight => 'Въведи валидно тегло';

  @override
  String get waterLabel => 'Езеро / Река';

  @override
  String updateFailed(Object error) {
    return 'Неуспешно обновяване: $error';
  }

  @override
  String get catchDetailsTitle => 'Детайли за улова';

  @override
  String get catchNoLongerExists => 'Този улов вече не съществува.';

  @override
  String get catchDeleted => 'Уловът е изтрит';

  @override
  String deleteFailed(Object error) {
    return 'Неуспешно изтриване: $error';
  }

  @override
  String get createdLabel => 'Създаден';

  @override
  String get updatedLabel => 'Обновен';

  @override
  String get unknownValue => '...';

  @override
  String get addCatchTooltip => 'Добави улов';

  @override
  String get navFeed => 'Общност';

  @override
  String get navMyCatches => 'Моите улови';

  @override
  String get navSettings => 'Настройки';

  @override
  String get settingsTitle => 'Настройки';

  @override
  String get signedInAs => 'Вписан като';

  @override
  String get logout => 'Изход';

  @override
  String get shareShort => 'Сподели';

  @override
  String get sharedShort => 'Споделено';

  @override
  String get cameraTitle => 'Камера';

  @override
  String get cameraNotAvailable => 'Камерата не е налична';

  @override
  String get cameraTakePhotoFailed => 'Неуспешно заснемане';

  @override
  String get galleryOpenFailed => 'Неуспешно отваряне на галерията';

  @override
  String get moreActions => 'Още действия';

  @override
  String get sortByDate => 'Дата';

  @override
  String get sortByKg => 'Тегло (кг)';

  @override
  String get sortByCm => 'Дължина (см)';

  @override
  String sortByLabel(Object value) {
    return 'Сортиране по: $value';
  }

  @override
  String get unshare => 'Спри споделянето';

  @override
  String get unshareCatchTitle => 'Спиране на споделянето?';

  @override
  String get unshareCatchBody => 'Този улов ще бъде премахнат от Общността.';

  @override
  String get unsharedFromFeedSuccess => 'Уловът вече не е споделен.';

  @override
  String unshareFailed(Object error) {
    return 'Неуспешно спиране на споделянето: $error';
  }

  @override
  String get confirmDownloadPhotoBody =>
      'Искаш ли да запазиш снимката в галерията?';

  @override
  String get confirmShareToFeedBody =>
      'Искаш ли да споделиш този улов в Общността?';

  @override
  String get login => 'Вход';

  @override
  String get register => 'Регистрация';

  @override
  String get createAccount => 'Създай профил';

  @override
  String get alreadyHaveAccount => 'Вече имаш профил?';

  @override
  String get forgotPassword => 'Забравена парола?';

  @override
  String get email => 'Имейл';

  @override
  String get password => 'Парола';

  @override
  String get enterValidEmail => 'Въведи валиден имейл';

  @override
  String get invalidEmailOrPassword => 'Невалиден имейл или парола';

  @override
  String get emailAlreadyInUse => 'Този имейл вече се използва';

  @override
  String get weakPassword => 'Паролата трябва да е поне 6 символа';

  @override
  String get passwordResetEmailSent =>
      'Изпратихме имейл за възстановяване на паролата.';

  @override
  String get useEmailInstead => 'Вход с имейл';

  @override
  String get hideEmail => 'Скрий имейл входа';

  @override
  String get googleTab => 'Google';

  @override
  String get emailTab => 'Имейл';

  @override
  String get googleLoginHint => 'Бърз вход с Google профил.';

  @override
  String get confirmPassword => 'Повтори паролата';

  @override
  String get passwordsDoNotMatch => 'Паролите не съвпадат';

  @override
  String get emailNotVerified =>
      'Имейлът не е потвърден. Потвърди го преди да влезеш.';

  @override
  String get verificationEmailSent =>
      'Изпратихме имейл за потвърждение. Отвори пощата си и натисни линка за потвърждение, след това опитай отново.';

  @override
  String get resetPasswordTitle => 'Смяна на парола';

  @override
  String get send => 'Изпрати';

  @override
  String get authOffline =>
      'Нямаш интернет връзка. Проверете връзката и опитайте отново.';

  @override
  String get showHidePassword => 'Покажи/скрий паролата';

  @override
  String get verifyEmailTitle => 'Потвърди имейл';

  @override
  String verifyEmailBody(Object email) {
    return 'Изпратихме имейл за потвърждение на: $email\n\nПотвърди го, преди да влезеш.';
  }

  @override
  String get iVerifiedCheckAgain => 'Потвърдих — провери отново';

  @override
  String get resendVerificationEmail => 'Изпрати отново имейл';

  @override
  String get verifyEmailSpamHint => 'Съвет: Провери Спам/Промоции.';

  @override
  String get emailVerifiedSuccess => 'Имейлът е потвърден ✅';

  @override
  String get verificationEmailTooSoon =>
      'Вече изпратихме имейл. Моля, изчакай малко и опитай отново.';

  @override
  String get sendingEmail => 'Изпращаме имейл…';

  @override
  String get checkingVerification => 'Проверяваме потвърждението…';

  @override
  String get rigLabel => 'Монтаж';

  @override
  String get groundbaitLabel => 'Захранка';

  @override
  String get baitLureLabel => 'Стръв/примамка';

  @override
  String get commonOk => 'ОК';

  @override
  String get commonCancel => 'Отказ';

  @override
  String get commonSave => 'Запази';

  @override
  String get commonConfirm => 'Потвърди';

  @override
  String get commonApply => 'Приложи';

  @override
  String get commonSaved => 'Запазено.';

  @override
  String get commonGenericError => 'Нещо се обърка. Опитай отново.';

  @override
  String get settingsSectionAccount => 'Акаунт';

  @override
  String get settingsSectionInfo => 'Информация';

  @override
  String get settingsDefaultUserName => 'Потребител';

  @override
  String get settingsDisplayNameNotSet =>
      'Не е зададено (ще се показва име по подразбиране в Общността)';

  @override
  String get settingsDisplayNameTitle => 'Име в Общността';

  @override
  String get settingsDisplayNameHint => 'напр. Георги';

  @override
  String get settingsDisplayNameHelper =>
      'Това име се вижда от другите в Общността.';

  @override
  String get settingsDisplayNameTooShort => 'Името трябва да е поне 2 символа.';

  @override
  String get settingsDisplayNameTooLong => 'Името може да е до 30 символа.';

  @override
  String get settingsDisplayNameSaved => 'Името е обновено.';

  @override
  String get settingsLogoutTitle => 'Изход';

  @override
  String get settingsLogoutConfirm => 'Сигурен ли си, че искаш да излезеш?';

  @override
  String get settingsLanguageTitle => 'Език';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguageBulgarian => 'Български';

  @override
  String get settingsAboutTitle => 'За CastLog';

  @override
  String get settingsAboutBody =>
      'CastLog ти помага да записваш улови и да споделяш избрани в Общността.\n\n• Добавяй улови със снимка и детайли\n• Споделяй/спирай споделяне по всяко време\n• Името ти в Общността се сменя от Настройки\n';

  @override
  String get settingsPrivacyTitle => 'Поверителност';

  @override
  String get settingsPrivacySubtitle => 'Какво означава „Споделен“?';

  @override
  String get settingsPrivacyBody =>
      'Когато уловът е „Споделен“:\n\n• Появява се в екрана „Общност“.\n• Другите виждат снимката и полетата, които се показват в Общността.\n• Името ти в Общността се вижда публично.\n• Ако спреш споделянето, уловът изчезва от Общността.\n• Внимание с локация: може да разкрие любими места.\n';

  @override
  String get settingsCommunityVisibilityTitle => 'Показване в Общността';

  @override
  String get settingsFeedGroupCoreTitle => 'Основни';

  @override
  String get settingsFeedGroupCoreSubtitle => 'Вид, кг, см';

  @override
  String get settingsFeedGroupTackleTitle => 'Такъм и стръв';

  @override
  String get settingsFeedGroupTackleSubtitle =>
      'Монтаж, стръв/примамка, захранка';

  @override
  String get settingsFeedGroupMetaTitle => 'Време и място';

  @override
  String get settingsFeedGroupMetaSubtitle => 'Дата и локация (ако има)';

  @override
  String get settingsDeleteAccountMenu => 'Изтрий акаунта';

  @override
  String get settingsDeleteAccountMenuHint =>
      'Изтрива акаунта + всички улови/снимки';

  @override
  String get settingsDeleteAccountTitle => 'Изтриване на акаунт';

  @override
  String get settingsDeleteAccountBody =>
      'Това ще изтрие завинаги акаунта ти и всички твои улови (включително снимки). Не може да се върне.';

  @override
  String get settingsDeleteAccountConfirmWord => 'ИЗТРИЙ';

  @override
  String settingsDeleteAccountTypeToConfirm(Object word) {
    return 'За потвърждение напиши: $word';
  }

  @override
  String get settingsDeleteAccountAction => 'Изтрий';

  @override
  String get settingsDeleteAccountNotConfirmed =>
      'Изтриването е отказано/непотвърдено.';

  @override
  String get settingsReauthPasswordTitle => 'Потвърди с парола';

  @override
  String get settingsReauthPasswordLabel => 'Парола';

  @override
  String settingsReauthFailed(Object message) {
    return 'Неуспешно потвърждение. $message';
  }

  @override
  String get settingsDeleteRequiresRecentLogin =>
      'Нужно е да се впишеш отново и да опиташ пак.';

  @override
  String settingsDeleteFailed(Object message) {
    return 'Неуспешно изтриване. $message';
  }

  @override
  String get defaultDisplayNamePrefix => 'Рибар';

  @override
  String get photoLabel => 'Снимка';

  @override
  String get commonContinue => 'Продължи';

  @override
  String get addCatchPhotoHint => 'Нужна е само снимка. Детайлите са по избор.';

  @override
  String get commonBack => 'Назад';

  @override
  String get commonChoose => 'Избери';

  @override
  String get settingsThemeTitle => 'Тема';

  @override
  String get settingsThemeLight => 'Светла';

  @override
  String get settingsThemeDark => 'Тъмна';

  @override
  String get settingsThemeSystem => 'Системна';

  @override
  String get viewGrid => 'Мрежа';

  @override
  String get viewList => 'Списък';

  @override
  String get emptyStateTip => 'Натисни + за да добавиш първия си улов!';

  @override
  String get quickFillTitle => 'Бързо попълване';

  @override
  String get quickFillSubtitle => 'Последно използвани стойности';

  @override
  String get recentlyUsed => 'Последно използвани';

  @override
  String get tapToFill => 'Натисни за попълване';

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
