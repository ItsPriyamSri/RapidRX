import '../../domain/mention.dart';
import '../../domain/sig.dart';

enum WizardStep { hub, verify, placement }

/// The four inputs on the hub. Any two are enough.
enum InputKind { prescription, doctor, bill, pharmacist }

enum InputState { empty, done, skippedHandwritten }

/// Why a photo was turned away on the prescription or bill tile.
enum PhotoRejection {
  handwritten,
  notMedical,
  wrongKind,
  noMedicines,
  cannotRead,
}

/// The points a doctor confirms for one medicine, in seconds.
enum CheckPoint { name, dose, timing, food, duration, purpose }

enum CheckState { unchecked, confirmed, notProvided }

/// One row a person validates on the takeaways steps.
class Takeaway {
  Takeaway({
    required this.name,
    required this.sig,
    required this.sourceText,
    required this.ticked,
    required this.clear,
    this.isNote = false,
    this.purpose,
  });

  factory Takeaway.note(String text) => Takeaway(
    name: text,
    sig: Sig.empty,
    sourceText: '',
    ticked: false,
    clear: true,
    isNote: true,
  );

  /// As it was said — "Telma 40".
  String name;
  Sig sig;

  /// What goes to the analyser. The original words until a person edits the
  /// row; after that, the name and the edited instruction.
  String sourceText;
  bool ticked;

  /// Parsed with nothing left over, and with a time.
  bool clear;

  /// Advice, not a medicine. Kept visible; never becomes a dose.
  final bool isNote;

  /// The raw instruction when the parser could not make sense of it, so the
  /// row shows the words themselves rather than a confident guess.
  String? rawInstruction;

  /// Quoted from the doctor, never inferred.
  String? purpose;
}

/// What a person decided about one medicine card.
class MedicineDecision {
  /// A point with nothing extracted starts as "not provided" — that is what
  /// was heard or read, not a guess. The amount is always asked: one tablet
  /// is the parser's default, not anyone's instruction.
  MedicineDecision({Sig sig = Sig.empty, String? purpose})
    : checks = {
        CheckPoint.name: CheckState.unchecked,
        CheckPoint.dose: CheckState.unchecked,
        CheckPoint.timing: sig.hasTiming
            ? CheckState.unchecked
            : CheckState.notProvided,
        CheckPoint.food: sig.food != FoodTiming.unspecified
            ? CheckState.unchecked
            : CheckState.notProvided,
        CheckPoint.duration: sig.durationDays != null || sig.everyNDays != null
            ? CheckState.unchecked
            : CheckState.notProvided,
        CheckPoint.purpose: purpose != null
            ? CheckState.unchecked
            : CheckState.notProvided,
      };

  bool confirmed = false;
  bool leftOut = false;

  /// On a red card, the side the person picked for *when* to take it.
  Mention? chosen;

  /// The reading a person picked for *what* the medicine is — its name and
  /// strength. Set by a pick on the card or an answer to a pharmacy question;
  /// the timing still comes from the doctor and the prescription.
  Mention? identity;

  /// A person said the bill's count is right, so the course is as many days
  /// as the tablets sold last.
  int? courseDays;

  /// This bill row is the same medicine as another card — the stand-in a
  /// person accepted — and is counted there, not twice.
  String? foldedInto;

  /// Set by an answer rather than a tap, so a later answer can undo it.
  bool identityByAnswer = false;
  bool outByAnswer = false;

  /// A person's own fix, which beats every source.
  String? editedName;
  Sig? editedSig;

  /// The doctor's or pharmacist's answer per point, when they verify.
  final Map<CheckPoint, CheckState> checks;

  /// Every point answered — confirmed or "not provided" — and the name itself
  /// confirmed.
  bool get checklistDone =>
      checks[CheckPoint.name] == CheckState.confirmed &&
      !checks.values.contains(CheckState.unchecked);

  /// The medicine-list entry a person picked for this card.
  String? refId;

  /// A person said: this is right, though it is not in the list.
  bool keepAsWritten = false;

  bool get decided => confirmed || leftOut;
}
