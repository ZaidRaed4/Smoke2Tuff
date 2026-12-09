import 'pack_storage.dart';

Future<PackStorage> openPlatformStorage() async => MemoryPackStorage();
