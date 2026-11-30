import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../core/constants.dart';
import '../core/errors.dart';

/// Turns a photo file into the numbers the model expects.
///
/// Steps: decode -> fix rotation -> center-crop (optional, with zoom fraction)
/// -> resize -> RGB -> normalize.
class ImagePreprocessor {
  ImagePreprocessor._();

  static img.Image decode(String path) {
    final file = File(path);
    if (!file.existsSync()) throw const ImageDecodeException();

    final Uint8List bytes = file.readAsBytesSync();
    if (bytes.isEmpty) throw const ImageDecodeException();

    img.Image? decoded;
    try {
      decoded = img.decodeImage(bytes);
    } catch (_) {
      decoded = null;
    }
    if (decoded == null || decoded.width == 0 || decoded.height == 0) {
      throw const ImageDecodeException();
    }

    return img.bakeOrientation(decoded);
  }

  /// Crops and resizes [source] to exactly [width] x [height], 8-bit RGB.
  /// [cropFraction] (0.25..1.0) lets multi-scale inference zoom into the
  /// central grain focus zone to eliminate surrounding table/background noise.
  static img.Image prepare(
    img.Image source, {
    required int width,
    required int height,
    bool centerCrop = AppConfig.centerCrop,
    double cropFraction = 1.0,
  }) {
    var image = source;

    if (centerCrop) {
      final maxSide =
          image.width < image.height ? image.width : image.height;
      final side = (maxSide * cropFraction.clamp(0.25, 1.0))
          .round()
          .clamp(1, maxSide);
      image = img.copyCrop(
        image,
        x: (image.width - side) ~/ 2,
        y: (image.height - side) ~/ 2,
        width: side,
        height: side,
      );
    }

    // Area averaging when shrinking (matches the box/area resize used in
    // train_rice_model.py). Plain linear point-samples the photo, which
    // aliases fine grain texture when going from ~720 px down to 224 px.
    image = img.copyResize(
      image,
      width: width,
      height: height,
      interpolation: image.width > width
          ? img.Interpolation.average
          : img.Interpolation.linear,
    );

    if (image.format != img.Format.uint8 || image.numChannels != 3) {
      image = image.convert(format: img.Format.uint8, numChannels: 3);
    }
    return image;
  }

  static Float32List toFloat32(
    img.Image image, {
    PixelNormalization normalization = AppConfig.normalization,
  }) {
    final out = Float32List(image.width * image.height * 3);
    var i = 0;
    for (final pixel in image) {
      out[i++] = _normalize(pixel.r, normalization);
      out[i++] = _normalize(pixel.g, normalization);
      out[i++] = _normalize(pixel.b, normalization);
    }
    return out;
  }

  static Uint8List toUint8(img.Image image) {
    final out = Uint8List(image.width * image.height * 3);
    var i = 0;
    for (final pixel in image) {
      out[i++] = pixel.r.toInt();
      out[i++] = pixel.g.toInt();
      out[i++] = pixel.b.toInt();
    }
    return out;
  }

  static double _normalize(num value, PixelNormalization mode) {
    switch (mode) {
      case PixelNormalization.zeroToOne:
        return value / 255.0;
      case PixelNormalization.minusOneToOne:
        return value / 127.5 - 1.0;
      case PixelNormalization.raw0To255:
        return value.toDouble();
    }
  }
}

int preprocessForDemo(String path) {
  final image = ImagePreprocessor.prepare(
    ImagePreprocessor.decode(path),
    width: AppConfig.defaultInputSize,
    height: AppConfig.defaultInputSize,
  );
  return ImagePreprocessor.toFloat32(image).length;
}
