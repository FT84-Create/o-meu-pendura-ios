import 'package:flutter/services.dart' as services;
import 'package:flutter_test/flutter_test.dart';
import 'package:pendura_calendario/pendura_calendario.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const canal = services.MethodChannel('pt.omeupendura/calendario');
  final mensagens =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => mensagens.setMockMethodCallHandler(canal, null));

  test(
    'Abre um dia civil sem transmitir instantes ou dados adicionais',
    () async {
      services.MethodCall? chamada;
      mensagens.setMockMethodCallHandler(canal, (call) async {
        chamada = call;
        return 'aberto';
      });
      final resultado = await PenduraCalendario.abrir(
        titulo: 'Inspeção',
        descricao: 'Prazo da moto',
        ano: 2030,
        mes: 3,
        dia: 31,
      );
      expect(resultado, 'aberto');
      expect(chamada!.method, 'abrir');
      expect(chamada!.arguments, {
        'titulo': 'Inspeção',
        'descricao': 'Prazo da moto',
        'ano': 2030,
        'mes': 3,
        'dia': 31,
      });
    },
  );
  test('Mantém distintos os resultados guardado e cancelado', () async {
    for (final resposta in ['guardado', 'cancelado', 'indisponivel']) {
      mensagens.setMockMethodCallHandler(canal, (_) async => resposta);
      expect(
        await PenduraCalendario.abrir(
          titulo: 'Seguro',
          descricao: '',
          ano: 2030,
          mes: 6,
          dia: 20,
        ),
        resposta,
      );
    }
  });
  test('Uma resposta nula não é anunciada como evento guardado', () async {
    mensagens.setMockMethodCallHandler(canal, (_) async => null);
    await expectLater(
      PenduraCalendario.abrir(
        titulo: 'Seguro',
        descricao: '',
        ano: 2030,
        mes: 6,
        dia: 20,
      ),
      throwsA(isA<services.PlatformException>()),
    );
  });
}
