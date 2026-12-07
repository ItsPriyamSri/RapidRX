import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rapidrx/domain/medicine_db.dart';

void main() {
  final db = MedicineDb.fromJson(
    File('assets/medicines/medicines.json').readAsStringSync(),
  );

  test('a printed bill line is an exact brand hit, with its salt', () {
    final ref = db.exact('TELMA 40 TAB')!;
    expect(ref.brand, 'Telma');
    expect(ref.saltLine, 'Telmisartan');
  });

  test('a salt said aloud matches its generic entry', () {
    expect(db.exact('telmisartan 40')!.generic, isTrue);
    expect(db.exact('Metformin 500')!.brand, 'Metformin');
  });

  test('a misheard name is offered, never accepted', () {
    expect(db.exact('Telna 40'), isNull);
    expect(db.lookup('Telna 40').first.ref.brand, 'Telma');
  });

  test('a variant never folds into its plain brand', () {
    expect(db.exact('Glycomet GP 2')!.brand, 'Glycomet GP');
    expect(db.exact('Glycomet 500')!.brand, 'Glycomet');
    expect(db.exact('Pan D')!.brand, 'Pan D');
    // A release suffix is the same medicine; a listed XL brand still wins.
    expect(db.exact('GLYCOMET 500 SR')!.brand, 'Glycomet');
    expect(db.exact('Met XL 25')!.brand, 'Met XL');
  });

  test('a word that is no medicine finds nothing', () {
    expect(db.lookup('tomorrow'), isEmpty);
  });

  test('the everyday essentials are all in the list', () {
    for (final salt in [
      'Paracetamol',
      'Amlodipine',
      'Metformin',
      'Atorvastatin',
      'Aspirin',
      'Levothyroxine',
      'Pantoprazole',
      'Amoxicillin',
      'Azithromycin',
      'Salbutamol',
      'Insulin',
      'Furosemide',
      'Losartan',
      'Omeprazole',
      'Cetirizine',
      'Ondansetron',
      'Prednisolone',
      'Folic Acid',
    ]) {
      expect(db.exact(salt), isNotNull, reason: salt);
    }
  });
}
