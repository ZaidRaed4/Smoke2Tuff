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

  test('anything else is not taken for a photo', () {
    expect(jpegBytes(null), isNull);
    expect(jpegBytes(42), isNull);
    expect(jpegBytes('not a photo!'), isNull);
    expect(jpegBytes({'jpeg': jpeg}), isNull);
  });

  test('the error note says what came back instead of a photo', () {
    expect(describePhotoRecord(null, fromCache: false), 'no record (server)');
    expect(
      describePhotoRecord({'jpeg': 42, 'size': 'big'}, fromCache: true),
      'record (cache) with jpeg=int, size=String',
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
