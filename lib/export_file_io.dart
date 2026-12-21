import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

Future<String> saveAndShareTextFile(String name, String text) async {
  final bytes = Uint8List.fromList(utf8.encode(text));
  Directory folder;
  try {
    final downloads = Directory('/storage/emulated/0/Download/translator table');
    await downloads.create(recursive: true);
    final probe = File('${downloads.path}/.$name.probe');
    await probe.writeAsBytes(bytes, flush: true);
    await probe.delete();
    folder = downloads;
  } catch (_) {
    final docs = await getApplicationDocumentsDirectory();
    folder = Directory('${docs.path}/translator table');
    await folder.create(recursive: true);
  }
  final file = File('${folder.path}/$name');
  await file.writeAsBytes(bytes, flush: true);
  await Share.shareXFiles([XFile(file.path, mimeType: 'text/plain')], text: 'ဇာတ်ကားဘာသာပြန် စာရင်း (တစ်ပတ်စာ)');
  return 'ဖိုင်သိမ်းဆည်းပြီးပါပြီ။\n${file.path}';
}

Future<String> saveAndSharePngFile(String name, Uint8List bytes) async {
  Directory folder;
  try {
    final downloads = Directory('/storage/emulated/0/Download/translator table');
    await downloads.create(recursive: true);
    final probe = File('${downloads.path}/.$name.probe');
    await probe.writeAsBytes(bytes, flush: true);
    await probe.delete();
    folder = downloads;
  } catch (_) {
    final docs = await getApplicationDocumentsDirectory();
    folder = Directory('${docs.path}/translator table');
    await folder.create(recursive: true);
  }
  final file = File('${folder.path}/$name');
  await file.writeAsBytes(bytes, flush: true);
  await Share.shareXFiles([XFile(file.path, mimeType: 'image/png')], text: 'ဇာတ်ကားဘာသာပြန် စာရင်း');
  return 'PNG ပုံသိမ်းဆည်းပြီးပါပြီ။\\n${file.path}';
}
