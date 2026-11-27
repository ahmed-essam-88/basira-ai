import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_tesseract_ocr/flutter_tesseract_ocr.dart';
import 'package:read_pdf_text/read_pdf_text.dart';
import 'settings.dart';

class Files {
  /// Arabic OCR with Tesseract (ara model bundled in the app, runs offline).
  static Future<String> arabicOcr(String imagePath) async {
    try {
      final t = await FlutterTesseractOcr.extractText(imagePath, language: 'ara', args: {'psm': '6', 'preserve_interword_spaces': '1'});
      return t.replaceAll(RegExp(r'[ \t]+'), ' ').trim();
    } catch (_) {
      return '';
    }
  }

  static String _stripTags(String html) {
    var t = html.replaceAll(RegExp(r'<(script|style)[\s\S]*?</\1>', caseSensitive: false), ' ');
    t = t.replaceAll(RegExp(r'</(p|div|h[1-6]|li|br)>', caseSensitive: false), '\n');
    t = t.replaceAll(RegExp(r'<[^>]+>'), ' ');
    t = t.replaceAll('&nbsp;', ' ').replaceAll('&amp;', '&').replaceAll('&lt;', '<').replaceAll('&gt;', '>').replaceAll('&quot;', '"');
    t = t.replaceAll(RegExp(r'[ \t]+'), ' ').replaceAll(RegExp(r'\n\s*\n+'), '\n');
    return t.trim();
  }

  /// Lets the user pick a TXT, EPUB or PDF file and returns (title, text). Null when cancelled.
  /// Text is empty and the title carries a reason when the file cannot be read.
  static Future<(String, String)?> pickAndRead() async {
    final f = await FilePicker.pickFile();
    if (f == null) return null;
    final name = f.name;
    final lower = name.toLowerCase();
    try {
      final bytes = await f.readAsBytes();
      if (lower.endsWith('.txt')) {
        return (name, utf8.decode(bytes, allowMalformed: true));
      }
      if (lower.endsWith('.epub')) {
        final z = ZipDecoder().decodeBytes(bytes);
        final parts = <ArchiveFile>[];
        for (final e in z) {
          final n = e.name.toLowerCase();
          if (e.isFile && (n.endsWith('.xhtml') || n.endsWith('.html') || n.endsWith('.htm'))) parts.add(e);
        }
        parts.sort((a, b) => a.name.compareTo(b.name));
        final sb = StringBuffer();
        for (final p in parts) {
          sb.writeln(_stripTags(utf8.decode(p.content, allowMalformed: true)));
        }
        return (name, sb.toString());
      }
      if (lower.endsWith('.docx')) {
        final z = ZipDecoder().decodeBytes(bytes);
        for (final e in z) {
          if (e.isFile && e.name == 'word/document.xml') {
            final xml = utf8.decode(e.content, allowMalformed: true).replaceAll('</w:p>', '\n');
            return (name, _stripTags(xml));
          }
        }
        return (tr('ملف Word غير صالح.', 'Invalid Word file.'), '');
      }
      if (lower.endsWith('.pdf')) {
        final tmp = File('${Directory.systemTemp.path}/basira_read.pdf');
        await tmp.writeAsBytes(bytes);
        final t = await ReadPdfText.getPDFtext(tmp.path);
        if (t.trim().isEmpty) {
          return (tr('هذا الملف صور فقط بدون نص. صوّره واقرأه بالكاميرا.', 'This PDF has no text, only images. Photograph it and read it with the camera.'), '');
        }
        return (name, t);
      }
      return (tr('نوع الملف غير مدعوم. المدعوم: TXT وEPUB وPDF وDOCX.', 'Unsupported file type. Supported: TXT, EPUB, PDF, DOCX.'), '');
    } catch (_) {
      return (tr('تعذرت قراءة الملف.', 'Could not read the file.'), '');
    }
  }
}
