import 'idiomas_app.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cenario_inicio.dart';
import 'fonte_app.dart';
import 'regiao_app.dart';

enum CorApp {
  jade('Jade', Color(0xFF007F6D)),
  azul('Azul', Color(0xFF3159CC)),
  violeta('Violeta', Color(0xFF7053B3)),
  coral('Coral', Color(0xFFB74E3C)),
  ambar('Âmbar', Color(0xFF9E6A06)),
  rosa('Rosa', Color(0xFFAD4676));

  const CorApp(this._rotulo, this.cor);
  final String _rotulo;
  String get rotulo => t(_rotulo);
  final Color cor;
}

@immutable
class PreferenciasVisuais {
  const PreferenciasVisuais({
    this.modo = ThemeMode.system,
    this.cor = CorApp.jade,
    this.textoMaior = false,
    this.nomeGaragem = nomeInicial,
    this.cenarioInicio = CenarioInicio.desportivo,
    this.mostrarInicio = true,
    this.idioma = IdiomaApp.portugues,
    this.unidades = SistemaUnidadesApp.metrico,
  });

  static const nomeInicial = 'A minha garagem';
  static const limiteNome = 40;
  final ThemeMode modo;
  final CorApp cor;
  final bool textoMaior;
  final String nomeGaragem;
  final CenarioInicio cenarioInicio;
  final bool mostrarInicio;
  final IdiomaApp idioma;
  final SistemaUnidadesApp unidades;
  RegiaoApp get regiao => RegiaoApp(idioma: idioma, unidades: unidades);

  factory PreferenciasVisuais.fromJson(Object? dados) {
    if (dados is! Map<String, dynamic>) {
      throw FormatException(t("Aspeto inválido."));
    }
    final nome = dados['nomeGaragem'];
    return PreferenciasVisuais(
      idioma: IdiomaApp.values.firstWhere(
        (v) => v.name == dados['idioma'],
        orElse: () => IdiomaApp.portugues,
      ),
      unidades: SistemaUnidadesApp.values.firstWhere(
        (v) => v.name == dados['unidades'],
        orElse: () => SistemaUnidadesApp.metrico,
      ),
      modo: ThemeMode.values.firstWhere(
        (modo) => modo.name == dados['modo'],
        orElse: () => ThemeMode.system,
      ),
      cor: CorApp.values.firstWhere(
        (cor) => cor.name == dados['cor'],
        orElse: () => CorApp.jade,
      ),
      textoMaior: dados['textoMaior'] == true,
      cenarioInicio: CenarioInicio.values.firstWhere(
        (cenario) => cenario.name == dados['cenarioInicio'],
        orElse: () => CenarioInicio.desportivo,
      ),
      mostrarInicio: dados['mostrarInicio'] is bool
          ? dados['mostrarInicio'] as bool
          : true,
      nomeGaragem: nome is String && nome.trim().isNotEmpty
          ? nome.trim()
          : nomeInicial,
    );
  }

  PreferenciasVisuais copyWith({
    ThemeMode? modo,
    CorApp? cor,
    bool? textoMaior,
    String? nomeGaragem,
    CenarioInicio? cenarioInicio,
    bool? mostrarInicio,
    IdiomaApp? idioma,
    SistemaUnidadesApp? unidades,
  }) => PreferenciasVisuais(
    modo: modo ?? this.modo,
    cor: cor ?? this.cor,
    textoMaior: textoMaior ?? this.textoMaior,
    nomeGaragem: nomeGaragem ?? this.nomeGaragem,
    cenarioInicio: cenarioInicio ?? this.cenarioInicio,
    mostrarInicio: mostrarInicio ?? this.mostrarInicio,
    idioma: idioma ?? this.idioma,
    unidades: unidades ?? this.unidades,
  );

  Map<String, Object> toJson() => {
    'modo': modo.name,
    'cor': cor.name,
    'textoMaior': textoMaior,
    'nomeGaragem': nomeGaragem,
    'cenarioInicio': cenarioInicio.name,
    'mostrarInicio': mostrarInicio,
    'idioma': idioma.name,
    'unidades': unidades.name,
  };
}

class AparenciaStorage {
  static const chave = 'o_meu_pendura.aparencia.v1';
  final _preferencias = SharedPreferencesAsync();

  Future<PreferenciasVisuais> carregar() async {
    final valor = await _preferencias.getString(chave);
    return valor == null
        ? const PreferenciasVisuais()
        : PreferenciasVisuais.fromJson(jsonDecode(valor));
  }

  Future<void> guardar(PreferenciasVisuais preferencias) {
    return _preferencias.setString(chave, jsonEncode(preferencias.toJson()));
  }
}

ThemeData criarTema(PreferenciasVisuais preferencias, Brightness brilho) {
  final cores = ColorScheme.fromSeed(
    seedColor: preferencias.cor.cor,
    brightness: brilho,
  );
  final baseMaterial = ThemeData(
    useMaterial3: true,
    colorScheme: cores,
    fontFamily: familiaFonteApp,
  );
  // Resolve os tamanhos de letra antes de aplicar o aumento. A geometria
  // englishLike é a utilizada pelo Flutter para a localização portuguesa.
  final base = ThemeData.localize(
    baseMaterial,
    baseMaterial.typography.englishLike,
  );
  final fatorTexto = preferencias.textoMaior ? 1.15 : 1.0;
  final texto = _tipografiaManrope(base.textTheme, fatorTexto);
  final forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));

  return base.copyWith(
    textTheme: texto,
    primaryTextTheme: _tipografiaManrope(base.primaryTextTheme, fatorTexto),
    scaffoldBackgroundColor: cores.surfaceContainerLow,
    appBarTheme: AppBarTheme(
      backgroundColor: cores.surfaceContainerLow,
      foregroundColor: cores.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: texto.titleLarge?.copyWith(fontWeight: FontWeight.w600),
    ),
    cardTheme: CardThemeData(
      color: cores.surfaceContainerLowest,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: cores.outlineVariant.withValues(alpha: 0.6)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: forma,
        textStyle: texto.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: forma,
        textStyle: texto.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        textStyle: texto.labelLarge,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: cores.surfaceContainerLowest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      errorMaxLines: 3,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: cores.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: cores.primary, width: 2),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: cores.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerTheme: DividerThemeData(
      color: cores.outlineVariant.withValues(alpha: 0.6),
      space: 24,
      thickness: 1,
    ),
  );
}

TextTheme _tipografiaManrope(TextTheme original, double fator) {
  final texto = original.apply(
    fontFamily: familiaFonteApp,
    fontSizeFactor: fator,
  );
  return texto.copyWith(
    displayLarge: texto.displayLarge?.copyWith(fontWeight: FontWeight.w700),
    displayMedium: texto.displayMedium?.copyWith(fontWeight: FontWeight.w700),
    displaySmall: texto.displaySmall?.copyWith(fontWeight: FontWeight.w700),
    headlineLarge: texto.headlineLarge?.copyWith(fontWeight: FontWeight.w600),
    headlineMedium: texto.headlineMedium?.copyWith(fontWeight: FontWeight.w600),
    headlineSmall: texto.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
    titleLarge: texto.titleLarge?.copyWith(fontWeight: FontWeight.w600),
    titleMedium: texto.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    titleSmall: texto.titleSmall?.copyWith(fontWeight: FontWeight.w600),
    bodyLarge: texto.bodyLarge?.copyWith(fontWeight: FontWeight.w400),
    bodyMedium: texto.bodyMedium?.copyWith(fontWeight: FontWeight.w400),
    bodySmall: texto.bodySmall?.copyWith(fontWeight: FontWeight.w400),
    labelLarge: texto.labelLarge?.copyWith(fontWeight: FontWeight.w600),
    labelMedium: texto.labelMedium?.copyWith(fontWeight: FontWeight.w600),
    labelSmall: texto.labelSmall?.copyWith(fontWeight: FontWeight.w600),
  );
}
