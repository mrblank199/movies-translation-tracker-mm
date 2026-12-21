import 'dart:typed_data';
import 'dart:convert';
import 'package:share_plus/share_plus.dart';

Future<String> saveAndShareTextFile(String name, String text) async {
  final bytes = Uint8List.fromList(utf8.encode(text));
  await Share.shareXFiles(
    [XFile.fromData(bytes, name: name, mimeType: 'text/plain')],
    text: 'ဇာတ်ကားဘာသာပြန် စာရင်း (တစ်ပတ်စာ)',
  );
  return 'Web မှ ဖိုင်မျှဝေရန် ပြင်ဆင်ပြီးပါပြီ။ Share သို့မဟုတ် Download ကို ရွေးပါ။';
}

Future<String> saveAndSharePngFile(String name, Uint8List bytes) async {
  await Share.shareXFiles(
    [XFile.fromData(bytes, name: name, mimeType: 'image/png')],
    text: 'ဇာတ်ကားဘာသာပြန် စာရင်း',
  );
  return 'PNG ပုံကို Share သို့မဟုတ် Download လုပ်နိုင်ပါပြီ။';
}
