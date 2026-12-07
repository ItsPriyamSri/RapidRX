import 'dart:convert';

import 'name_matcher.dart';

/// One known medicine: a brand, or a generic salt indexed under its own name.
class MedicineRef {
  const MedicineRef({
    required this.brand,
    required this.salts,
    required this.form,
    this.generic = false,
  });

  final String brand;
  final List<String> salts;
  final String form;

  /// Indexed under its salt name, so "telmisartan" said aloud still matches.
  final bool generic;

  String get id => brand.toLowerCase();
  String get saltLine => salts.join(' + ');

  factory MedicineRef.fromJson(Map<String, dynamic> j) => MedicineRef(
    brand: j['b'] as String,
    salts: (j['s'] as List).cast<String>(),
    form: j['f'] as String,
    generic: j['g'] == true,
  );
}

class MedicineMatch {
  const MedicineMatch(this.ref, this.score);

  final MedicineRef ref;
  final double score;

  bool get exact => score >= 1;
}

/// The bundled list of medicines that every name heard or read is checked
/// against. Speech-to-text and OCR only *propose* a name; this list says
/// whether that name is a real medicine, and a person confirms it.
///
/// Same rules as [NameMatcher] (variants must agree, a shared prefix is not
/// a shared medicine), so GLYCOMET never quietly becomes GLYCOMET GP.
class MedicineDb {
  MedicineDb(this.entries);

  factory MedicineDb.fromJson(String json) {
    final d = jsonDecode(json) as Map<String, dynamic>;
    return MedicineDb([
      for (final e in d['entries'] as List)
        MedicineRef.fromJson(e as Map<String, dynamic>),
    ]);
  }

  final List<MedicineRef> entries;

  static const _release = {'sr', 'xr', 'er', 'mr', 'cr', 'od'};

  /// Below this, a name is not offered as a candidate at all.
  static const floor = 0.80;

  // ponytail: linear scan over ~450 rows; index by first letter if the list
  // grows past a few thousand.
  /// Best candidates first. Only a score of 1 counts as an exact match.
  List<MedicineMatch> lookup(String raw, {int max = 3}) {
    // GLYCOMET 500 SR is GLYCOMET released slowly: same salt. GP is not.
    final plain = raw
        .split(RegExp(r'\s+'))
        .where((w) => !_release.contains(w.toLowerCase()))
        .join(' ');
    final out = <MedicineMatch>[];
    for (final e in entries) {
      var score = NameMatcher.similarity(raw, e.brand);
      if (score == 0 && plain != raw) {
        score = NameMatcher.similarity(plain, e.brand);
      }
      if (score >= floor) out.add(MedicineMatch(e, score));
    }
    out.sort((a, b) => b.score.compareTo(a.score));
    return out.take(max).toList();
  }

  /// The one entry this name is, or null if a person has to pick.
  MedicineRef? exact(String raw) {
    final hits = lookup(raw, max: 1);
    return hits.isNotEmpty && hits.first.exact ? hits.first.ref : null;
  }
}
