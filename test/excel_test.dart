import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:excel/excel.dart';

void main() {
  test('Test Excel library write API', () {
    try {
      var excel = Excel.createExcel();
      Sheet sheetObject = excel['Sheet1'];
      
      // Let's test if appendRow accepts simple strings or needs CellValue
      // We will try appending dynamic values first
      sheetObject.appendRow([
        TextCellValue('Test Sütun A'),
        TextCellValue('Test Sütun B'),
      ]);
      
      sheetObject.appendRow([
        TextCellValue('Değer 1'),
        TextCellValue('Değer 2'),
      ]);

      final bytes = excel.encode();
      expect(bytes, isNotNull);
      print('Excel write check passed successfully!');
    } catch (e) {
      print('Hata oluştu: $e');
      fail('Excel check failed');
    }
  });
}
