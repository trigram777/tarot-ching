/// Android's file picker, asked for by MainActivity.kt.
library;

import 'package:flutter/services.dart';

import 'files.dart' show maxFile;

const _channel = MethodChannel('tarot_ching/files');

Future<bool> save(String name, Uint8List bytes) async =>
    await _channel.invokeMethod<bool>('save', {'name': name, 'bytes': bytes}) ?? false;

Future<Uint8List?> open() => _channel.invokeMethod<Uint8List>('open', {'max': maxFile});
