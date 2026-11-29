import 'dart:convert';
import 'dart:io';

String readFixture(String name) =>
    File('test/fixtures/$name').readAsStringSync();

Map<String, Object?> readJsonFixture(String name) =>
    jsonDecode(readFixture(name)) as Map<String, Object?>;
