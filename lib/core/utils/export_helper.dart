import 'export_helper_stub.dart'
    if (dart.library.html) 'export_helper_web.dart'
    as helper;

/// Triggers a CSV file download with [csvContent] named [fileName].
void downloadCsv(String csvContent, String fileName) {
  helper.saveCsvFile(csvContent, fileName);
}
