// Unit tests that run on the computer (no phone needed):  flutter test
//
// They check that the data files agree with each other and that the small
// pieces of logic (scaling, softmax, top-k, mock results) behave correctly.

import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:rice_grain_app/core/utils.dart';
import 'package:rice_grain_app/models/nutrition_profile.dart';
import 'package:rice_grain_app/models/prediction.dart';
import 'package:rice_grain_app/models/scan_result.dart';
import 'package:rice_grain_app/services/asset_data_service.dart';
import 'package:rice_grain_app/services/mock_classifier.dart';
import 'package:rice_grain_app/services/tflite_classifier.dart';

void main() {
  final labels = AssetDataService.parseLabels(
    File('assets/models/labels.txt').readAsStringSync(),
  );
  final varieties = AssetDataService.parseVarieties(
    File('assets/data/varieties.json').readAsStringSync(),
    labels,
  );
  final nutrition = AssetDataService.parseNutrition(
    File('assets/data/nutrition.json').readAsStringSync(),
  );
  final profileById = {for (final p in nutrition.profiles) p.id: p};

  group('data files', () {
    test('labels.txt has the 8 classes in model order', () {
      expect(labels.length, 8);
      expect(labels.first, 'bea_red');
      expect(labels.last, 'yellow_corn');
      expect(labels.toSet().length, labels.length, reason: 'no duplicates');
    });

    test('every label has real metadata in varieties.json', () {
      for (final variety in varieties) {
        expect(variety.evidenceNote, isNot('No details added yet'),
            reason: '${variety.id} is missing from varieties.json');
      }
    });

    test('every variety links to an existing nutrition profile', () {
      for (final variety in varieties) {
        expect(profileById.containsKey(variety.nutritionProfileId), isTrue,
            reason: '${variety.id} -> ${variety.nutritionProfileId}');
      }
    });

    test('every profile has a source and a valid data_status', () {
      for (final profile in nutrition.profiles) {
        expect(profile.source.trim(), isNotEmpty);
        expect(
          profile.dataStatus,
          anyOf(NutritionProfile.statusVerified, NutritionProfile.statusPending),
        );
      }
    });

    test('mapping follows the project specification', () {
      String? profileOf(String id) =>
          varieties.firstWhere((v) => v.id == id).nutritionProfileId;
      expect(profileOf('japonica'), 'FNRI_A019');
      expect(profileOf('pure_pilit'), 'FNRI_A012');
      expect(profileOf('tapol_pilit'), 'FNRI_A012');
      expect(profileOf('red_rice'), 'FNRI_A014');
      expect(profileOf('bea_red'), 'FNRI_A014');
      expect(profileOf('black_rice'), 'FNRI_A021');
      expect(profileOf('rice_corn_white'), 'FNRI_B004');
      expect(profileOf('yellow_corn'), 'FNRI_B006');
    });

    test('FNRI_A019 values match the source table', () {
      final a019 = {
        for (final n in profileById['FNRI_A019']!.nutrients) n.key: n.amount,
      };
      expect(a019['energy'], 356);
      expect(a019['protein'], 7.4);
      expect(a019['carbohydrate'], 80.4);
      expect(a019.containsKey('potassium'), isFalse,
          reason: 'not reported for A019, so it must not appear');
    });
  });

  group('logic', () {
    test('serving calculator scales per-100 g values', () {
      const protein =
          NutrientValue(key: 'protein', label: 'Protein', unit: 'g', amount: 7.4);
      expect(protein.amountFor(100), closeTo(7.4, 1e-9));
      expect(protein.amountFor(50), closeTo(3.7, 1e-9));
      expect(protein.amountFor(250), closeTo(18.5, 1e-9));
    });

    test('formatters', () {
      expect(formatAmount(80.40), '80.4');
      expect(formatAmount(356), '356');
      expect(formatAmount(0.05), '0.05');
      expect(formatPercent(0.8731), '87.3%');
    });

    test('softmax is applied only to raw scores', () {
      final already = [0.7, 0.2, 0.1];
      expect(toProbabilities(already), already);

      final fromLogits = toProbabilities([2.0, 1.0, 0.1]);
      expect(fromLogits.reduce((a, b) => a + b), closeTo(1.0, 1e-9));
      expect(fromLogits[0], greaterThan(fromLogits[1]));
    });

    test('topPredictions returns the k best, highest first', () {
      final top = topPredictions([0.1, 0.6, 0.05, 0.25], ['a', 'b', 'c', 'd'], 3);
      expect(top.map((p) => p.label), ['b', 'd', 'a']);
      expect(top.first.index, 1);
    });

    test('mock classifier gives sorted, plausible top-3 results', () {
      for (var seed = 0; seed < 200; seed++) {
        final result = MockClassifier.generate(Random(seed), labels, 3);
        expect(result.length, 3);
        expect(result.map((p) => p.label).toSet().length, 3);
        expect(result[0].confidence, greaterThanOrEqualTo(result[1].confidence));
        expect(result[1].confidence, greaterThanOrEqualTo(result[2].confidence));
        final sum = result.fold<double>(0, (a, p) => a + p.confidence);
        expect(sum, lessThanOrEqualTo(1.0 + 1e-9));
      }
    });

    test('ScanResult survives a round trip through its database row', () {
      final scan = ScanResult(
        id: 5,
        imagePath: '/scans/a.jpg',
        predictions: const [
          Prediction(index: 0, label: 'bea_red', confidence: 0.91),
          Prediction(index: 4, label: 'red_rice', confidence: 0.06),
        ],
        isConfident: true,
        isDemo: true,
        createdAt: DateTime.fromMillisecondsSinceEpoch(1760000000000),
      );
      final restored = ScanResult.fromMap(scan.toMap());
      expect(restored.top.label, 'bea_red');
      expect(restored.predictions.length, 2);
      expect(restored.isDemo, isTrue);
      expect(restored.createdAt, scan.createdAt);
    });
  });
}
