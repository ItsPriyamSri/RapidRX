import 'app_strings.dart';

/// The new-prescription hub, verify, slot times, strip photos and the
/// per-medicine dose walk.
extension FlowStrings on AppStrings {
  // ── Hub ────────────────────────────────────────────────────────────────
  String get hubTitle => pick('New prescription', 'नया पर्चा');
  String get hubIntro => pick(
    'Add any two, in any order. Each one helps check the others.',
    'कोई भी दो जोड़िए, किसी भी क्रम में। हर एक बाकी की जाँच करता है।',
  );
  String get tilePrescription => pick('Prescription', 'डॉक्टर का पर्चा');
  String get tileDoctor => pick("Doctor's explanation", 'डॉक्टर ने क्या बताया');
  String get tileBill => pick('Pharmacy bill', 'दवाई का बिल');
  String get tilePharmacist =>
      pick("Pharmacist's explanation", 'केमिस्ट ने क्या बताया');
  String get hintPrescription =>
      pick('Printed only · take a photo', 'सिर्फ़ छपा हुआ · फ़ोटो लें');
  String get hintDoctor => pick(
    'Point the phone at the doctor and record',
    'फ़ोन डॉक्टर की ओर करके रिकॉर्ड करें',
  );
  String get hintBill => pick('Take a photo of the bill', 'बिल की फ़ोटो लें');
  String get hintPharmacist => pick(
    'Point the phone at the pharmacist and record',
    'फ़ोन केमिस्ट की ओर करके रिकॉर्ड करें',
  );
  String tileFound(int n) => n == 1
      ? pick('Added · 1 medicine found', 'जोड़ा गया · 1 दवाई मिली')
      : pick('Added · $n medicines found', 'जोड़ा गया · $n दवाइयाँ मिलीं');
  String get tileHandwritten =>
      pick('Skipped · handwritten', 'छोड़ा गया · हाथ से लिखा');
  String hubNeedMore(int n) => n == 1
      ? pick('Add 1 more to continue', 'आगे बढ़ने के लिए 1 और जोड़ें')
      : pick('Add $n more to continue', 'आगे बढ़ने के लिए $n और जोड़ें');
  String get hubReady => pick(
    'Ready. Press Next to build the schedule.',
    'तैयार। समय-सारणी बनाने के लिए आगे दबाइए।',
  );

  // ── Printed or handwritten ────────────────────────────────────────────
  String get printedQuestion =>
      pick('Is the prescription printed?', 'क्या पर्चा छपा हुआ है?');
  String get printedYes => pick('Yes, printed', 'हाँ, छपा हुआ');
  String get printedNo => pick('No, handwritten', 'नहीं, हाथ से लिखा');
  String get handwrittenWhy => pick(
    "Handwriting can't be read reliably. A wrong reading would clash with "
        "the bill and the explanations later, so we'll leave it out. The "
        "doctor's or the pharmacist's explanation covers it.",
    'हाथ की लिखावट ठीक से पढ़ी नहीं जा सकती। गलत पढ़ाई बाद में बिल और '
        'बातों से टकराएगी, इसलिए इसे छोड़ देते हैं। डॉक्टर या केमिस्ट की '
        'बात से काम चल जाएगा।',
  );
  String get okSkipIt => pick('OK, skip it', 'ठीक है, छोड़ें');

  // ── Photo page ────────────────────────────────────────────────────────
  String get photoOfPrescription =>
      pick('Prescription photo', 'पर्चे की फ़ोटो');
  String get photoOfBill => pick('Bill photo', 'बिल की फ़ोटो');
  String get photoHow => pick(
    'Lay it flat in good light, with the whole page in the photo.',
    'अच्छी रोशनी में सीधा रखें, पूरा पन्ना फ़ोटो में आए।',
  );
  String get readingPhoto => pick('Reading the photo…', 'फ़ोटो पढ़ रहे हैं…');
  String get rejectHandwritten => pick(
    "This looks handwritten, so it can't be read reliably. Use a printed "
        'prescription, or go back and skip it.',
    'यह हाथ से लिखा लगता है, इसलिए ठीक से पढ़ा नहीं जा सकता। छपा हुआ '
        'पर्चा लें, या वापस जाकर छोड़ दें।',
  );
  String get rejectNotMedical => pick(
    "This doesn't look like a prescription or a bill. Please try again.",
    'यह पर्चा या बिल नहीं लगता। कृपया फिर से कोशिश करें।',
  );
  String get rejectWrongKind => pick(
    'This looks like a bill. Add it on the bill tile instead.',
    'यह बिल लगता है। इसे बिल वाले खाने में जोड़ें।',
  );
  String get rejectNoMedicines => pick(
    "No medicines could be read on this photo. Try a clearer one.",
    'इस फ़ोटो में कोई दवाई नहीं पढ़ी जा सकी। साफ़ फ़ोटो लें।',
  );
  String get rejectCannotRead => pick(
    'Photos can only be read in the Android app.',
    'फ़ोटो सिर्फ़ Android ऐप में पढ़ी जाती है।',
  );

  // ── Verify ────────────────────────────────────────────────────────────
  String get verifyTitle => pick('Check the medicines', 'दवाइयाँ जाँचें');
  String get verifierPharmacist => pick('Pharmacist', 'केमिस्ट');
  String get verifierMe => pick('Me', 'मैं');
  String checkedOf(int done, int total) =>
      pick('$done of $total checked', '$total में से $done जाँची गईं');
  String get checklistWhy => pick(
    'Tick each point as they confirm it, or mark it "Not provided".',
    'हर बात पर टिक करें जब वे पक्का करें, या "नहीं बताया" चुनें।',
  );
  String inMedicineList(String brand, String salts) => brand == salts
      ? pick('In the medicine list: $brand', 'दवाई सूची में: $brand')
      : pick(
          'In the medicine list: $brand ($salts)',
          'दवाई सूची में: $brand ($salts)',
        );
  String get notInListPick => pick(
    'Not in the medicine list. Did you mean:',
    'दवाई सूची में नहीं। क्या यह है:',
  );
  String get notInList =>
      pick('Not in the medicine list.', 'दवाई सूची में नहीं।');
  String get keepAsWritten => pick('Keep as written', 'जैसा है वैसा रखें');
  String get keptAsWritten => pick(
    'Kept as written · not in the medicine list',
    'जैसा था वैसा रखा · दवाई सूची में नहीं',
  );

  // ── Slot times ────────────────────────────────────────────────────────
  String get yourTimes => pick('Your medicine times', 'आपकी दवाई का समय');
  String get yourTimesWhy => pick(
    'Reminders ring at these times. Tap one to change it.',
    'इन समयों पर याद दिलाएँगे। बदलने के लिए दबाइए।',
  );

  // ── Strip photos ──────────────────────────────────────────────────────
  String get stripsTitle => pick('Strip photos', 'पत्तों की फ़ोटो');
  String get stripsOffer => pick(
    'Add a photo of each strip, front and back? Reminders will show them, '
        'so the right one is easy to find.',
    'हर पत्ते की आगे और पीछे की फ़ोटो जोड़ें? याद दिलाते समय ये दिखेंगी, '
        'ताकि सही पत्ता आसानी से मिले।',
  );
  String get stripsAdd => pick('Add strip photos', 'पत्तों की फ़ोटो जोड़ें');
  String get notNow => pick('Not now', 'अभी नहीं');
  String get stripFront => pick('Front', 'आगे');
  String get stripBack => pick('Back', 'पीछे');
  String medicineOf(int i, int n) => pick('Medicine $i of $n', 'दवाई $i / $n');
  String get skipThisOne => pick('Skip this one', 'इसे छोड़ें');
  String get finish => pick('Finish', 'पूरा करें');

  // ── The dose walk ─────────────────────────────────────────────────────
  String get takeMedicine => pick('Take medicine', 'दवाई लें');
  String get takenAll => pick('Taken all', 'सब ले ली');
  String get yesTaken => pick('Yes, taken', 'हाँ, ले ली');
  String get alreadyTaken => pick('Already taken', 'पहले ही ले ली');
  String get notNowTitle => pick('Close for now?', 'अभी बंद करें?');
  String get notNowBody => pick(
    "The app will close. We'll remind you again in 30 minutes.",
    'ऐप बंद हो जाएगा। 30 मिनट बाद फिर याद दिलाएँगे।',
  );
  String get notNowLastBody => pick(
    "The app will close. If it's still not taken, your caretaker will be "
        'told.',
    'ऐप बंद हो जाएगा। दवाई नहीं ली तो आपके देखभाल करने वाले को बताया '
        'जाएगा।',
  );
  String get closeApp => pick('Close the app', 'ऐप बंद करें');
  String get goBack => pick('Go back', 'वापस जाएँ');
}
