import 'idiomas_app.dart';
import 'regiao_app.dart';

// © 2026 Fernando M. Trindade · TriniSat Solutions.
// Fonte única dos documentos apresentados na app e publicados em HTML/Markdown.
const edicaoBeta = 'BETATESTER_V1';
const versaoDocumentosLegais = 'betatester-v1-2026-12-01';
const dataAtualizacaoLegais = '01/12/2026';
const dataAtualizacaoLegaisExtenso = '1 de dezembro de 2026';
const diasConservacaoBeta = 90;
const contactoPrivacidade = 'o.meu.pendura@gmail.com';
const marcaProjeto = 'TriniSat Solutions';
const titularProjeto = marcaProjeto;
const responsavelTratamento = marcaProjeto;
const tituloVersaoBeta = 'BETA TESTER V1';

class SecaoLegal {
  const SecaoLegal(this._titulo, this._texto);
  final String _titulo, _texto;
  String get titulo => t(_titulo);
  String get texto => t(_texto);
}

class DocumentoLegal {
  const DocumentoLegal(this._titulo, this.secoes);
  final String _titulo;
  String get titulo => t(_titulo);
  final List<SecaoLegal> secoes;

  String markdown() => t(
    "# {p0}\n\nVersão: betatester-v1-2026-12-01\n\nAtualizado em 1 de dezembro de 2026.\n\n{p1}",
    [titulo, secoes.map((s) => '## ${s.titulo}\n\n${s.texto}\n').join('\n')],
  );
}

const termosBeta = DocumentoLegal('Termos da BETA TESTER V1', [
  SecaoLegal(
    '1. Projeto e contacto',
    'O Meu Pendura é uma aplicação da empresa TriniSat Solutions, '
        'entidade responsável pelo projeto. Contacto: $contactoPrivacidade.',
  ),
  SecaoLegal(
    '2. Finalidade e acesso ao teste',
    'Esta edição gratuita destina-se a experimentar a app e comunicar erros '
        'ou sugestões. Requer conta para alterar dados e confirmação online do '
        'acesso. Permite adicionar uma viatura por garagem. As garagens antigas '
        'com mais viaturas são preservadas, mas não podem aumentar. '
        'Os limites e preços dos planos da versão final serão comunicados '
        'separadamente; participar na BETA não constitui uma compra nem '
        'garante funcionalidades gratuitas permanentes.',
  ),
  SecaoLegal(
    '3. Duração, suspensão e dados no fecho',
    'O fecho está previsto para o fim de 31 de janeiro de 2027, hora de Lisboa. '
        'A configuração do serviço pode suspender ou prolongar o teste. Sem '
        'autorização online, a app mantém a consulta dos dados locais, os relatórios, '
        'a exportação de cópias e a gestão ou eliminação da conta. O fim do teste '
        'não apaga automaticamente a garagem. Uma atualização ou versão posterior '
        'poderá ser necessária para continuar a alterar dados.',
  ),
  SecaoLegal(
    '4. Licença e utilização permitida',
    'É concedida uma licença pessoal, não exclusiva, para utilizar a edição '
        'oficial durante o teste. A distribuição da app não transfere direitos '
        'sobre o código e os conteúdos originais do projeto. Não é autorizada a '
        'venda da BETA, a distribuição de versões alteradas como se fossem oficiais '
        'ou a utilização da identidade do projeto para se fazer passar pelo seu '
        'responsável. Para convidar outros testadores, utiliza o canal de '
        'distribuição oficial. Mantêm-se as permissões e exceções legais aplicáveis '
        'e as licenças dos componentes de terceiros.',
  ),
  SecaoLegal(
    '5. Lembretes, falhas e cópias de segurança',
    'A app é uma ferramenta de apoio à organização. Confirma os prazos '
        'oficiais de inspeção, seguro e manutenção e mantém os dados atualizados. '
        'As notificações dependem das permissões, plataforma e definições do '
        'aparelho; podem não ser entregues. A versão de teste pode conter falhas. '
        'Exporta regularmente uma cópia e conserva os documentos originais. '
        'Estas informações não excluem direitos nem responsabilidades que a lei '
        'não permita afastar.',
  ),
  SecaoLegal(
    '6. Conteúdos do utilizador',
    'Os veículos, fotografias, faturas e outros documentos introduzidos '
        'continuam a pertencer aos respetivos titulares. Introduz apenas dados '
        'que tenhas legitimidade para utilizar. Não envies palavras-passe, '
        'documentos de identificação ou dados de terceiros pelo formulário de apoio.',
  ),
  SecaoLegal(
    '7. Opiniões e sugestões',
    'As sugestões enviadas podem orientar melhorias da app. O envio não '
        'garante implementação, remuneração ou direitos sobre versões futuras, '
        'nem transfere a propriedade de conteúdos protegidos do remetente. '
        'Este teste público não é um acordo de confidencialidade.',
  ),
  SecaoLegal(
    '8. Aceitação e alterações',
    'Os termos são apresentados na primeira utilização e a aceitação fica '
        'registada localmente, com a versão e a data. Uma alteração material '
        'exige nova apresentação. A opção de contagem de ativações é separada '
        'e facultativa. Podes consultar e exportar dados anteriores ou gerir '
        'uma conta existente sem aceitar uma nova edição dos termos. '
        'Aplica-se a legislação portuguesa, sem prejuízo das normas imperativas '
        'e dos direitos que sejam aplicáveis ao utilizador.',
  ),
]);

const politicaPrivacidade = DocumentoLegal('Política de Privacidade', [
  SecaoLegal(
    '1. Responsável e contacto',
    'A entidade responsável pelo tratamento dos dados pessoais na aplicação '
        'O Meu Pendura é a empresa $responsavelTratamento. Para questões de '
        'privacidade ou exercício de direitos, contacta $contactoPrivacidade. '
        'A gestão operacional e o apoio são assegurados pela equipa da empresa.',
  ),
  SecaoLegal(
    '2. Garagem e ficheiros locais',
    'Os dados das viaturas, fotografias, documentos, revisões e despesas '
        'ficam neste aparelho ou navegador. Nesta edição não são enviados '
        'para uma garagem na nuvem nem sincronizados entre dispositivos. '
        'O mesmo email noutro aparelho não recupera estes ficheiros. As cópias '
        'exportadas contêm dados e anexos e podem não estar cifradas: guarda-as '
        'num local protegido. A remoção da app ou a limpeza do navegador pode '
        'eliminar os dados locais.',
  ),
  SecaoLegal(
    '3. Conta e confirmação de acesso',
    'A conta usa Firebase Authentication, fornecido pela Google, para tratar '
        'o nome indicado, email, identificador da conta e autenticação. A app '
        'não conserva a palavra-passe em texto simples. A confirmação da BETA '
        'envia o identificador da conta ao serviço e consulta a hora e configuração '
        'do servidor. Estes tratamentos são necessários para prestar o acesso '
        'solicitado e proteger o serviço.',
  ),
  SecaoLegal(
    '4. Mensagens de apoio e prevenção de abuso',
    'Ao enviar o formulário, são transmitidos o assunto, mensagem, email '
        'de resposta opcional, versão, compilação e plataforma, com a data '
        'do servidor e o identificador da conta que faz o envio. Estes dados '
        'servem para responder ao pedido e corrigir problemas. O envio requer '
        'autenticação e está sujeito a limites no servidor. Um registo técnico '
        'de frequência, associado ao identificador da conta, ajuda a impedir '
        'envios automáticos e pode ser conservado temporariamente após a '
        'eliminação da conta para esta finalidade de segurança. '
        'Se não conseguires entrar, podes copiar a mensagem e contactar por email.',
  ),
  SecaoLegal(
    '5. Contagem opcional de ativações Android',
    'A contagem está desligada por defeito e só é enviada se escolheres '
        'participar. Nas versões Android de distribuição, é criado um identificador '
        'aleatório de instalação e registados a versão, compilação, plataforma, '
        'data do servidor e identificador técnico da conta que autoriza o primeiro '
        'registo. Não recolhemos IMEI, número de telefone ou identificadores do '
        'hardware para esta contagem. O registo é pseudónimo, não é apresentado '
        'como completamente anónimo, e ajuda a estimar a adesão ao teste. '
        'Reinstalar, limpar dados ou recuperar uma cópia do sistema pode alterar '
        'o resultado. A Web e execuções Android em debug não entram nesta contagem. '
        'Podes retirar esta opção em Privacidade e preferências; isso impede '
        'novos envios. Os registos ligados à conta podem ser apagados ao eliminá-la '
        'ou mediante pedido ao contacto de privacidade. O total histórico '
        'agregado pode ser mantido sem os registos individuais.',
  ),
  SecaoLegal(
    '6. Segurança, serviços Google e comunicações',
    'São utilizados Firebase Authentication, Cloud Firestore e Firebase Hosting. '
        'Quando configurado para a edição distribuída, Firebase App Check e o '
        'respetivo fornecedor de verificação ajudam a validar pedidos legítimos. '
        'Estes serviços podem tratar endereços IP, identificadores técnicos e '
        'registos operacionais de acordo com a sua documentação de privacidade '
        'e condições de tratamento. Não utilizamos esta edição para publicidade '
        'personalizada nem acrescentámos Firebase Analytics. '
        'Os fornecedores podem tratar dados fora do Espaço Económico Europeu, '
        'ao abrigo dos mecanismos contratuais aplicáveis disponibilizados pela '
        'Google. Consulta firebase.google.com/support/privacy para informação '
        'sobre os serviços, subprocessadores e transferências.',
  ),
  SecaoLegal(
    '7. Fundamentos e permissões',
    'O acesso à conta e a resposta a pedidos apoiam-se na prestação solicitada '
        'pelo utilizador. A prevenção de abuso e a segurança apoiam-se no interesse '
        'legítimo de proteger a app e os seus utilizadores. A contagem facultativa '
        'depende da tua opção e pode ser retirada sem perder acesso às restantes '
        'funcionalidades. As permissões de fotografias, ficheiros e notificações '
        'são pedidas no contexto da funcionalidade escolhida. O registo local '
        'da aceitação dos termos não é uma autorização geral para finalidades futuras.',
  ),
  SecaoLegal(
    '8. Conservação e eliminação',
    'A garagem local mantém-se até a removeres ou eliminares os dados desse '
        'perfil neste aparelho. A conta mantém-se até pedires a sua eliminação. '
        'As mensagens de apoio, registos individuais de ativação e registos '
        'técnicos de frequência da BETA são revistos e eliminados até '
        '$diasConservacaoBeta dias após o encerramento efetivo desta BETA, salvo '
        'obrigação legal de conservação ou necessidade documentada de defesa '
        'de direitos num caso concreto. Esta revisão é efetuada pelo responsável, '
        'através de ferramentas privadas de manutenção. A eliminação da conta '
        'apaga os registos de apoio e ativação associados pelo identificador '
        'desta edição; os registos técnicos de frequência seguem o prazo '
        'de segurança indicado. Cópias exportadas, dados locais noutros '
        'aparelhos e mensagens enviadas diretamente por email têm de ser '
        'considerados separadamente. Os fornecedores podem conservar cópias técnicas '
        'pelos prazos de eliminação documentados por eles. Registos antigos não associados à conta '
        'podem exigir pedido ao contacto de privacidade.',
  ),
  SecaoLegal(
    '9. Direitos e reclamação',
    'Podes pedir acesso, retificação, apagamento, limitação, oposição e '
        'portabilidade, quando aplicáveis. Podes retirar a opção de contagem '
        'sem afetar o tratamento anterior legítimo. Envia o pedido para '
        'o.meu.pendura@gmail.com; poderemos pedir apenas a confirmação de identidade '
        'necessária para proteger os dados. Podes apresentar reclamação à '
        'Comissão Nacional de Proteção de Dados, em www.cnpd.pt.',
  ),
  SecaoLegal(
    '10. Alterações e informações complementares',
    'A política está disponível antes da criação da conta e em Ajuda e '
        'informações. Uma alteração material é apresentada novamente. '
        'Não introduzas dados reais de terceiros desnecessários para o teste. '
        'As sugestões relativas à app não são usadas para enviar publicidade.',
  ),
]);

String htmlDocumentoLegal(DocumentoLegal documento) {
  final prefixo = regiaoApp.idioma == IdiomaApp.portugues
      ? ''
      : '/${regiaoApp.idioma.lingua}';
  String escapar(String t) => t
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
  return '<!doctype html><html lang="${regiaoApp.idioma.lingua}-${regiaoApp.idioma.pais}"><head><meta charset="utf-8">'
      '<meta name="viewport" content="width=device-width,initial-scale=1">'
      '<title>${escapar(documento.titulo)} · O Meu Pendura</title>'
      '<style>body{font:17px/1.65 system-ui,sans-serif;max-width:780px;margin:auto;'
      'padding:24px;color:#17221f}h1,h2{line-height:1.25}a{color:#176752}'
      'footer{margin-top:32px}</style></head><body><main>'
      '<h1>${escapar(documento.titulo)}</h1>'
      '<p>O Meu Pendura · $tituloVersaoBeta · ${escapar(t('Atualizado em {p0}', [dataAtualizacaoLegais]))}</p>'
      '${documento.secoes.map((s) => '<section><h2>${escapar(s.titulo)}</h2><p>${escapar(s.texto)}</p></section>').join()}'
      '</main><footer><p>© 2026 $marcaProjeto · O Meu Pendura</p>'
      '<a href="mailto:$contactoPrivacidade">$contactoPrivacidade</a> · '
      '<a href="$prefixo/termos.html">${escapar(t('Termos'))}</a> · <a href="$prefixo/privacidade.html">${escapar(t('Privacidade'))}</a>'
      '</footer></body></html>';
}
