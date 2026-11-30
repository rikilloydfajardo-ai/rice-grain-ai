// Tests for the image preprocessing pipeline:  flutter test

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rice_grain_app/core/constants.dart';
import 'package:rice_grain_app/core/errors.dart';
import 'package:rice_grain_app/services/image_preprocessor.dart';

void main() {
  late Directory tempDir;
  late String photoPath;

  setUpAll(() {
    tempDir = Directory.systemTemp.createTempSync('rice_test_');
    // A 400x300 photo: left half pure red, right half pure white, with alpha.
    final photo = img.Image(width: 400, height: 300, numChannels: 4);
    for (final pixel in photo) {
      if (pixel.x < 200) {
        pixel.setRgba(255, 0, 0, 255);
      } else {
        pixel.setRgba(255, 255, 255, 255);
      }
    }
    photoPath = '${tempDir.path}/photo.png';
    File(photoPath).writeAsBytesSync(img.encodePng(photo));
  });

  tearDownAll(() => tempDir.deleteSync(recursive: true));

  test('prepare gives the exact model size in 8-bit RGB', () {
    final image = ImagePreprocessor.prepare(
      ImagePreprocessor.decode(photoPath),
      width: 224,
      height: 224,
    );
    expect(image.width, 224);
    expect(image.height, 224);
    expect(image.numChannels, 3);
    expect(image.format, img.Format.uint8);
  });

  test('center crop keeps the middle of the photo', () {
    // The centered 300x300 square spans x = 50..350, so the red/white edge at
    // x = 200 lands exactly in the middle of the output.
    final image = ImagePreprocessor.prepare(
      ImagePreprocessor.decode(photoPath),
      width: 224,
      height: 224,
      centerCrop: true,
    );
    final left = image.getPixel(20, 112);
    final right = image.getPixel(200, 112);
    expect([left.r, left.g, left.b], [255, 0, 0]);
    expect([right.r, right.g, right.b], [255, 255, 255]);
  });

  test('float output is R,G,B per pixel in the chosen range', () {
    final image = ImagePreprocessor.prepare(
      ImagePreprocessor.decode(photoPath),
      width: 224,
      height: 224,
    );

    final zeroToOne = ImagePreprocessor.toFloat32(
      image,
      normalization: PixelNormalization.zeroToOne,
    );
    expect(zeroToOne.length, 224 * 224 * 3);
    // First pixel is red: R=1, G=0, B=0.
    expect(zeroToOne.sublist(0, 3), [1.0, 0.0, 0.0]);
    expect(zeroToOne.every((v) => v >= 0 && v <= 1), isTrue);

    final minusOneToOne = ImagePreprocessor.toFloat32(
      image,
      normalization: PixelNormalization.minusOneToOne,
    );
    expect(minusOneToOne.sublist(0, 3), [1.0, -1.0, -1.0]);

    final raw = ImagePreprocessor.toFloat32(
      image,
      normalization: PixelNormalization.raw0To255,
    );
    expect(raw.sublist(0, 3), [255.0, 0.0, 0.0]);

    expect(ImagePreprocessor.toUint8(image).sublist(0, 3), [255, 0, 0]);
  });

  test('demo pipeline produces defaultInputSize^2 * 3 values', () {
    const size = AppConfig.defaultInputSize;
    expect(preprocessForDemo(photoPath), size * size * 3);
  });

  test('corrupt, empty and missing files give ImageDecodeException', () {
    final corrupt = File('${tempDir.path}/corrupt.jpg')
      ..writeAsBytesSync([0xFF, 0xD8, 0xFF, 1, 2, 3, 4, 5]);
    final empty = File('${tempDir.path}/empty.jpg')..writeAsBytesSync([]);
    final text = File('${tempDir.path}/notes.jpg')
      ..writeAsStringSync('this is not an image');

    for (final path in [
      corrupt.path,
      empty.path,
      text.path,
      '${tempDir.path}/missing.jpg',
    ]) {
      expect(
        () => ImagePreprocessor.decode(path),
        throwsA(isA<ImageDecodeException>()),
        reason: path,
      );
    }
  });
}
