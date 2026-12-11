import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const familiaFonteApp = 'Manrope';

void registarLicencaFonteApp() {
  LicenseRegistry.addLicense(() async* {
    final licenca = await rootBundle.loadString('assets/fonts/manrope/OFL.txt');
    yield LicenseEntryWithLineBreaks([familiaFonteApp], licenca);
  });
}
