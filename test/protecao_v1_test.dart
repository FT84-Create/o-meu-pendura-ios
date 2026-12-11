import 'package:flutter_test/flutter_test.dart';

import '../tool/validar_protecao_v1.dart';

void main() {
  for (final caso in casosProtecaoV1().entries) {
    test(caso.key, caso.value);
  }
}
