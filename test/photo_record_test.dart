import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smoke2tuff/data/storage/face_files.dart';
import 'package:smoke2tuff/data/storage/firestore_pack_storage.dart';

void main() {
  final jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 1, 2]);

  test('photo bytes are read in any form the plugin hands over', () {
    expect(jpegBytes(Blob(jpeg)), jpeg);
    expect(jpegBytes(jpeg), jpeg);
    expect(jpegBytes(<int>[...jpeg]), jpeg);
    expect(jpegBytes(base64Encode(jpeg)), jpeg);
  });

  test('photo bytes that arrive as a plain list of numbers are read', () {
    // This is how the photos reach the app on iPhone.
    expect(jpegBytes(<dynamic>[...jpeg]), jpeg);
    expect(
      jpegBytes(<dynamic>[for (final byte in jpeg) byte.toDouble()]),
      jpeg,
    );
    expect(jpegBytes(<dynamic>[jpeg]), jpeg);
    expect(jpegBytes(<dynamic>[Blob(jpeg)]), jpeg);
  });

  test('anything else is not taken for a photo', () {
    expect(jpegBytes(null), isNull);
    expect(jpegBytes(42), isNull);
    expect(jpegBytes('not a photo!'), isNull);
    expect(jpegBytes({'jpeg': jpeg}), isNull);
    expect(jpegBytes(<dynamic>[]), isNull);
    expect(jpegBytes(<dynamic>[0xFF, 0xD8, 0xFF, 300]), isNull);
    expect(jpegBytes(<dynamic>[0xFF, 0xD8, 0xFF, -1]), isNull);
    expect(jpegBytes(<dynamic>[0xFF, 0xD8, 0xFF, 1.5]), isNull);
    expect(jpegBytes(<dynamic>[0xFF, 0xD8, 0xFF, 'a']), isNull);
    expect(jpegBytes(<dynamic>[double.nan, 0xD8, 0xFF]), isNull);
  });

  test('bytes that are not a JPEG are not taken for a photo', () {
    expect(jpegBytes(Uint8List.fromList([1, 2, 3, 4])), isNull);
    expect(jpegBytes(Blob(Uint8List.fromList([0xFF, 0xD8]))), isNull);
    expect(jpegBytes(<dynamic>[0x89, 0x50, 0x4E, 0x47]), isNull);
  });

  test('the error note says what came back instead of a photo', () {
    expect(describePhotoRecord(null, fromCache: false), 'no record (server)');
    expect(
      describePhotoRecord({'jpeg': 42, 'size': 'big'}, fromCache: true),
      'record (cache) with jpeg=int, size=String',
    );
    expect(
      describePhotoRecord({
        'jpeg': <dynamic>[...jpeg],
      }, fromCache: false),
      'record (server) with jpeg=List<dynamic>(5 x int, starts 255 216 255)',
    );
    expect(
      describePhotoRecord({'jpeg': <dynamic>[]}, fromCache: false),
      'record (server) with jpeg=List<dynamic>(empty)',
    );
    expect(
      const MissingPhoto('p1/back', 'no record (server)').toString(),
      'photo p1/back came back unusable: no record (server)',
    );
    expect(
      const MissingPhoto('p1/back').toString(),
      'photo p1/back is not in the cloud',
    );
  });
}
