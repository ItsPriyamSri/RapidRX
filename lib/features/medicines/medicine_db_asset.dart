import 'package:flutter/services.dart';

import '../../domain/medicine_db.dart';

/// Loaded once from the APK; never from the network.
Future<MedicineDb> loadMedicineDb([AssetBundle? bundle]) async =>
    _db ??= MedicineDb.fromJson(
      await (bundle ?? rootBundle).loadString(
        'assets/medicines/medicines.json',
      ),
    );

MedicineDb? _db;
