/// The browser's: a download, and a file input. The file stays on the reader's device: the page
/// reads it itself, and nothing is sent.
library;

import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'files.dart' show maxFile;

extension type _Element(JSObject _) implements JSObject {
  external set href(String value);
  external set download(String value);
  external set type(String value);
  external set accept(String value);
  external _FileList? get files;
  external void click();
  external void remove();
  external void addEventListener(String type, JSFunction listener);
}

extension type _FileList(JSObject _) implements JSObject {
  external int get length;
  external _File? item(int index);
}

extension type _File(JSObject _) implements JSObject {
  external int get size;
  external JSPromise<JSArrayBuffer> arrayBuffer();
}

extension type _Body(JSObject _) implements JSObject {
  external void append(JSObject node);
}

@JS('document.createElement')
external _Element _createElement(String tag);

@JS('document.body')
external _Body get _body;

@JS('Blob')
extension type _Blob._(JSObject _) implements JSObject {
  external factory _Blob(JSArray<JSAny> parts, _BlobOptions options);
}

extension type _BlobOptions._(JSObject _) implements JSObject {
  external factory _BlobOptions({String type});
}

@JS('URL.createObjectURL')
external String _createObjectURL(_Blob blob);

@JS('URL.revokeObjectURL')
external void _revokeObjectURL(String url);

/// Handed to the browser, which saves it to its downloads, or asks where.
Future<bool> save(String name, Uint8List bytes) async {
  final url = _createObjectURL(_Blob([bytes.toJS].toJS, _BlobOptions(type: 'application/json')));
  final link = _createElement('a')
    ..href = url
    ..download = name;
  _body.append(link);
  link.click();
  link.remove();
  // The browser reads the blob after the click returns.
  Timer(const Duration(minutes: 1), () => _revokeObjectURL(url));
  return true;
}

Future<Uint8List?> open() async {
  final picked = Completer<_File?>();
  final input = _createElement('input')
    ..type = 'file'
    ..accept = '.json,application/json';
  void done(_File? file) {
    if (!picked.isCompleted) picked.complete(file);
  }

  input.addEventListener('change', ((JSAny _) => done(input.files?.item(0))).toJS);
  input.addEventListener('cancel', ((JSAny _) => done(null)).toJS);
  input.click();
  final file = await picked.future;
  if (file == null) return null;
  if (file.size > maxFile) throw const FormatException('too large');
  return (await file.arrayBuffer().toDart).toDart.asUint8List();
}
