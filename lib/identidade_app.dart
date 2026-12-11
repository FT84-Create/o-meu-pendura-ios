import 'idiomas_app.dart';

import 'package:material_ui/material_ui.dart';

import 'limites_beta.dart';
import 'acesso_beta.dart';
import 'documentos_legais.dart';
import 'legais_page.dart';

class AvisoTestePublico extends StatelessWidget {
  const AvisoTestePublico({
    super.key,
    this.fundoEscuro = false,
    this.tamanhoTexto,
  });
  final bool fundoEscuro;
  final double? tamanhoTexto;

  @override
  Widget build(BuildContext context) => Text(
    t(avisoTestePublico),
    key: const ValueKey('avisoTestePublico'),
    style: Theme.of(context).textTheme.bodySmall?.copyWith(
      color: fundoEscuro ? Colors.white : null,
      fontSize: tamanhoTexto,
    ),
  );
}

const marcaApp = marcaProjeto;
const logoMarcaApp = 'assets/inicio/trinisat_solutions.png';
const simboloMarcaApp = 'assets/inicio/trinisat_simbolo_mono.png';
const titularApp = marcaApp;
const versaoBetaApp = tituloVersaoBeta;
const direitosApp = '© 2026 $marcaApp · O Meu Pendura';
const avisoDireitosApp =
    'Todos os direitos reservados sobre os conteúdos '
    'originais do projeto. Os componentes de terceiros mantêm as respetivas licenças.';

/// A identidade da marca é independente do símbolo da garagem.
class MarcaTrinisat extends StatelessWidget {
  const MarcaTrinisat({
    super.key,
    this.simbolo = false,
    this.tamanhoSimbolo = 80,
  });

  final bool simbolo;
  final double tamanhoSimbolo;

  @override
  Widget build(BuildContext context) => Center(
    child: Semantics(
      key: const ValueKey('marcaTrinisat'),
      label: marcaApp,
      image: true,
      child: ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.asset(
            simbolo ? simboloMarcaApp : logoMarcaApp,
            width: simbolo ? tamanhoSimbolo : 240,
            height: simbolo ? tamanhoSimbolo : 90,
            color: simbolo ? const Color(0xFF80D5C2) : null,
            colorBlendMode: simbolo ? BlendMode.srcIn : null,
            fit: simbolo ? BoxFit.contain : BoxFit.cover,
            alignment: Alignment.center,
            errorBuilder: (context, _, _) => SizedBox(
              key: const ValueKey('fallbackMarcaTrinisat'),
              width: simbolo ? tamanhoSimbolo : 240,
              height: simbolo ? tamanhoSimbolo : 90,
              child: Center(
                child: simbolo
                    ? const Icon(
                        Icons.satellite_alt_outlined,
                        size: 48,
                        color: Color(0xFF80D5C2),
                      )
                    : Text(
                        marcaApp,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class RodapeMarca extends StatelessWidget {
  const RodapeMarca({
    super.key,
    this.fundoEscuro = false,
    this.compacto = false,
  });

  final bool fundoEscuro;
  final bool compacto;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      MarcaTrinisat(simbolo: compacto),
      const SizedBox(height: 8),
      Text(
        versaoBetaApp,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: fundoEscuro ? const Color(0xFF80D5C2) : null),
      ),
      if (!compacto) ...[
        const SizedBox(height: 6),
        Text(
          direitosApp,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: fundoEscuro ? Colors.white70 : null),
        ),
      ],
    ],
  );
}

class DireitosAutorPage extends StatelessWidget {
  const DireitosAutorPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(t("Direitos de autor"))),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const RodapeMarca(),
          const SizedBox(height: 24),
          Text(
            t("O Meu Pendura é uma aplicação da empresa TriniSat Solutions."),
          ),
          const SizedBox(height: 16),
          Text(t(avisoDireitosApp)),
          const SizedBox(height: 16),
          Text(t(avisoPrazoBeta)),
          const SizedBox(height: 16),
          Text(t(avisoContagemBeta)),
          const SizedBox(height: 16),
          Text(
            t(
              "Esta versão é disponibilizada para testes. A utilização da app não transfere a titularidade do código, da marca ou dos conteúdos originais do projeto.",
            ),
          ),
          const SizedBox(height: 16),
          Text(
            t(
              "Os veículos, fotografias e documentos adicionados pelos utilizadores continuam a ser dos respetivos titulares.",
            ),
          ),
          const SizedBox(height: 24),
          const BotoesDocumentosLegais(),
          TextButton(
            key: const ValueKey('licencasDireitosAutor'),
            onPressed: () => showLicensePage(
              context: context,
              applicationName: 'O Meu Pendura',
              applicationLegalese: direitosApp,
            ),
            child: Text(t("Consultar licenças dos componentes")),
          ),
        ],
      ),
    ),
  );
}
