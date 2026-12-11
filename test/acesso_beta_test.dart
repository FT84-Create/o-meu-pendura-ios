import 'package:flutter_test/flutter_test.dart';

import '../tool/validar_politica_beta.dart';

void main() {
  for (final caso in casosPoliticaBeta().entries) {
    test(caso.key, caso.value);
  }
}
