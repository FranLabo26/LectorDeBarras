import 'dart:io'; // Importar para usar File
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:excel/excel.dart';

class ExcelUploadScreen extends StatefulWidget {
  @override
  _ExcelUploadScreenState createState() => _ExcelUploadScreenState();
}

class _ExcelUploadScreenState extends State<ExcelUploadScreen> {
  List<String> _columnNames = [];
  String? _selectedColumnName;

  void _pickExcelFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx', 'xls'],
    );

    if (result != null) {
      PlatformFile file = result.files.first;
      print('Archivo seleccionado: ${file.name}');
      print('Tamaño del archivo: ${file.size} bytes');

      // Llamar a la función de carga del archivo
      _loadExcelFile(file);
    } else {
      // El usuario canceló la selección del archivo
      print('Selección de archivo cancelada.');
    }
  }
void _loadExcelFile(PlatformFile file) async {
  try {
    // Verificar si los bytes están disponibles
    var bytes = file.bytes;
    if (bytes == null || bytes.isEmpty) {
      print('Error: Los bytes del archivo están vacíos.');
      return;
    }

    // Mostrar la longitud de los bytes
    print('Tamaño de los bytes del archivo: ${bytes.length}');
    
    // Guardar los bytes en un archivo temporal
    final tempFile = File('${Directory.systemTemp.path}/${file.name}');
    await tempFile.writeAsBytes(bytes);

    // Leer el archivo usando el paquete excel
    var excel = Excel.decodeBytes(await tempFile.readAsBytes());

    if (excel != null && excel.tables.isNotEmpty) {
      var sheet = excel.tables.values.first;

      List<String> columnNames = [];
      var rows = sheet.rows;
      if (rows.isNotEmpty) {
        var firstRow = rows.first;
        columnNames = firstRow.map((cell) => cell?.value.toString() ?? '').toList();
        print('Nombres de columnas: $columnNames');
      }

      setState(() {
        _columnNames = columnNames;
      });
    } else {
      print('Error: El archivo Excel no contiene hojas válidas.');
    }
  } catch (e) {
    print('Error al cargar el archivo: $e');
  }
}


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Cargar Lista de Productos'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ElevatedButton(
              onPressed: _pickExcelFile,
              child: Text('Seleccionar Archivo Excel'),
            ),
            if (_columnNames.isNotEmpty)
              DropdownButton<String>(
                value: _selectedColumnName,
                hint: Text('Seleccionar columna'),
                items: _columnNames.map((String columnName) {
                  return DropdownMenuItem<String>(
                    value: columnName,
                    child: Text(columnName),
                  );
                }).toList(),
                onChanged: (String? newValue) {
                  setState(() {
                    _selectedColumnName = newValue;
                  });
                },
              ),
            // Aquí puedes agregar más widgets para elegir la columna del precio y el proveedor
          ],
        ),
      ),
    );
  }
}
