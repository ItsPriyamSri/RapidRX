import 'app_strings.dart';

/// The one-page welcome, the Today home and the settings sheet.
extension HomeStrings on AppStrings {
  // ── Welcome ────────────────────────────────────────────────────────────
  String get welcomeTitle =>
      pick('Welcome to RapidRX', 'RapidRX में स्वागत है');
  String get welcomeLine =>
      pick('Your medicines, on time.', 'आपकी दवाइयाँ, समय पर।');
  String get whoFor => pick('Who is this phone for?', 'यह फ़ोन किसके लिए है?');
  String get forMe => pick('Me', 'मेरे लिए');
  String get forSomeone => pick('Someone else', 'किसी और के लिए');
  String get youAreTheir =>
      pick('Who are you to them?', 'आप उनके क्या लगते हैं?');
  String get family => pick('Family', 'परिवार');
  String get paidCaretaker => pick('Paid caretaker', 'वेतन पर देखभाल');
  String get yourName => pick('Your name', 'आपका नाम');
  String get yourAge => pick('Your age', 'आपकी उम्र');
  String get yourPhone => pick('Your mobile number', 'आपका मोबाइल नंबर');
  String get phoneWhyCaretaker => pick(
    'If a dose is missed, the alert SMS comes here.',
    'दवाई छूटने पर, सूचना का SMS इसी नंबर पर आएगा।',
  );
  String get readAloud => pick('Read screens aloud', 'स्क्रीन पढ़कर सुनाएँ');
  String get readAloudWhy => pick(
    'The phone speaks each page. Change it any time in Settings.',
    'फ़ोन हर पेज बोलकर सुनाएगा। सेटिंग में कभी भी बदलें।',
  );
  String get start => pick('Start', 'शुरू करें');

  // ── Today ──────────────────────────────────────────────────────────────
  String greeting(int hour, String name) {
    final who = name.isEmpty ? '' : ', $name';
    if (hour < 12) return pick('Good morning$who', 'सुप्रभात$who');
    if (hour < 17) return pick('Good afternoon$who', 'नमस्ते$who');
    return pick('Good evening$who', 'शुभ संध्या$who');
  }

  String get navToday => pick('Today', 'आज');
  String get navPrescriptions => pick('Prescriptions', 'पर्चे');
  String get navFamily => pick('Family', 'परिवार');
  String get dueNow => pick('Due now', 'अभी लेनी है');
  String get upNext => pick('Up next', 'अगली');
  String get allDoneToday =>
      pick('All done for today', 'आज की सब दवाइयाँ हो गईं');
  String get allDoneWhy => pick(
    'Well done. Your next dose is tomorrow.',
    'बहुत अच्छे। अगली खुराक कल है।',
  );
  String get takeMedicines => pick('Take medicines', 'दवाई लें');
  String medicineCount(int n) => n == 1
      ? pick('1 medicine', '1 दवाई')
      : pick('$n medicines', '$n दवाइयाँ');
  String get emptyTitle =>
      pick('Add your first prescription', 'अपना पहला पर्चा जोड़ें');
  String get emptyWhy => pick(
    'Take a photo of the prescription, or record what the doctor said.',
    'पर्चे की फ़ोटो लें, या डॉक्टर की बात रिकॉर्ड करें।',
  );
  String get addPrescription => pick('Add prescription', 'पर्चा जोड़ें');
  String get todayTitle => pick('Today', 'आज');
  String get thisWeek => pick('This week', 'इस हफ़्ते');
  String get schedule => pick('Schedule', 'समय-सारणी');
  String get takenThisWeek => pick('Taken this week', 'इस हफ़्ते ली गईं');
  String get missedThisWeek => pick('Missed this week', 'इस हफ़्ते छूटीं');
  String get fabAdd => pick('Add', 'जोड़ें');
  String get fabClose => pick('Close', 'बंद करें');

  // ── Settings ───────────────────────────────────────────────────────────
  String get settings => pick('Settings', 'सेटिंग');
  String get languageLabel => pick('Language', 'भाषा');
  String get slotTimesSetting => pick('Dose times', 'खुराक का समय');
  String get caretakerSetting => pick('Caretaker', 'देखभाल करने वाला');
  String get demoTools => pick('Demo tools', 'डेमो');
}
