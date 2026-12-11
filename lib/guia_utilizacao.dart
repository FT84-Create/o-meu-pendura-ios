// Public named constructor parameters intentionally initialise private translation sources.
// ignore_for_file: prefer_initializing_formals
import 'idiomas_app.dart';

class PassoGuia {
  const PassoGuia({
    required this.id,
    required String grupo,
    required String titulo,
    required String utilidade,
    required List<String> instrucoes,
    required String nota,
  }) : _grupo = grupo,
       _titulo = titulo,
       _utilidade = utilidade,
       _instrucoes = instrucoes,
       _nota = nota;
  final String id;
  final String _grupo, _titulo, _utilidade, _nota;
  final List<String> _instrucoes;
  String get grupo => t(_grupo);
  String get titulo => t(_titulo);
  String get utilidade => t(_utilidade);
  List<String> get instrucoes =>
      _instrucoes.map((s) => t(s)).toList(growable: false);
  String get nota => t(_nota);
}

const passosGuia = <PassoGuia>[
  PassoGuia(
    id: 'perfis',
    grupo: 'Primeiros passos',
    titulo: 'Escolhe como queres entrar',
    utilidade: 'Esta BETA pública permite uma viatura e requer conta e confirmação online até ao fecho previsto em 31 de janeiro de 2027.',
    instrucoes: [
      'Na primeira abertura, lê os Termos da BETA e a Política de Privacidade. A contagem Android é facultativa.',
      'No ecrã de entrada, abre «Entrar ou criar conta». Os dados anteriores de convidado podem ser consultados e exportados em «Consultar dados anteriores».',
      'Cria a conta ou entra com o teu email e palavra-passe. Depois da confirmação online, entra na garagem.',
      'Se criares conta, confirma o email através da ligação recebida. Na área da conta podes pedir uma nova ligação.',
    ],
    nota: 'Nesta BETA, os veículos e anexos ficam no aparelho ou navegador. Ter conta ainda não sincroniza a garagem entre dispositivos; cada perfil tem a sua garagem local. Para eliminar a conta, abre «A minha conta» → «Eliminar conta». Essa ação apaga também a garagem desse perfil neste aparelho.',
  ),
  PassoGuia(
    id: 'viatura',
    grupo: 'Primeiros passos',
    titulo: 'Adiciona a primeira viatura',
    utilidade: 'Cria uma ficha para reunir os dados, prazos e registos de cada veículo.',
    instrucoes: [
      'Entra na garagem e toca em «Adicionar veículo».',
      'Preenche «Marca e modelo», escolhe o tipo e indica a matrícula ou registo, se existir. O VIN/número de identificação é opcional.',
      'Indica os prazos de seguro e inspeção que já conheces. Podes escolher uma fotografia, ajustar o recorte e guardar o veículo.',
    ],
    nota: 'Podes completar ou corrigir os dados mais tarde. Usa uma descrição que reconheças facilmente, como «BMW 318d».',
  ),
  PassoGuia(
    id: 'ficha',
    grupo: 'Primeiros passos',
    titulo: 'Conhece a ficha e os prazos',
    utilidade: 'Vê rapidamente os próximos prazos e encontra as funções de cada veículo.',
    instrucoes: [
      'Na garagem, toca no cartão do veículo para abrir a «Ficha do veículo».',
      'Consulta os próximos prazos e usa «Editar veículo», no lápis, para corrigir dados, seguro ou inspeção.',
      'Em «Tudo sobre o veículo», escolhe a função que queres usar. O menu de opções do cartão também dá acesso a várias funções.',
    ],
    nota: 'O símbolo da garagem com telhado, no topo da garagem, volta ao ecrã de entrada. Uma data registada serve para acompanhamento; confirma sempre os prazos nos documentos do veículo.',
  ),
  PassoGuia(
    id: 'manutencao',
    grupo: 'No dia a dia',
    titulo: 'Planeia a manutenção',
    utilidade: 'Acompanha tarefas futuras por data, quilómetros ou horas de utilização.',
    instrucoes: [
      'Na ficha, atualiza a leitura de quilómetros ou horas através de «Atualizar leitura».',
      'Abre «Plano de manutenção», escolhe «Planear manutenção» e indica a tarefa e os limites aplicáveis.',
      'Depois do trabalho realizado, escolhe «Concluir» e confirma. A tarefa entra no histórico com a data de hoje e a última leitura; abre esse registo para completar trabalhos, materiais, valor e comprovativos.',
    ],
    nota: 'Atualiza a leitura antes de concluir uma tarefa. Os avisos por utilização dependem dos quilómetros ou horas que registares.',
  ),
  PassoGuia(
    id: 'historico',
    grupo: 'No dia a dia',
    titulo: 'Guarda o histórico de intervenções',
    utilidade: 'Conserva um registo do que foi feito, quando, a que leitura e com que custo.',
    instrucoes: [
      'Na ficha, abre «Histórico de intervenções» e escolhe «Nova intervenção».',
      'Preenche data, descrição, leitura, materiais e valor, conforme os dados disponíveis. Podes anexar uma fotografia ou PDF.',
      'Se usares «Ler documento», revê e corrige os dados sugeridos antes de escolheres «Guardar intervenção».',
    ],
    nota: 'O reconhecimento de texto pode falhar ou interpretar dados incorretamente. Podes guardar o anexo e preencher os campos manualmente; o suporte de leitura depende da plataforma e do documento.',
  ),
  PassoGuia(
    id: 'despesas',
    grupo: 'No dia a dia',
    titulo: 'Acompanha as despesas',
    utilidade: 'Percebe quanto estás a gastar com os veículos e consulta os valores registados.',
    instrucoes: [
      'Abre as despesas na ficha do veículo ou «Resumo de despesas» na garagem para a vista geral.',
      'Usa «Registar despesa» para acrescentar um gasto com data, categoria, descrição e valor.',
      'Revê o período e os totais apresentados. As intervenções com valor e os registos de energia também entram nos resumos aplicáveis.',
    ],
    nota: 'Se um gasto já estiver numa intervenção ou abastecimento, evita registá-lo novamente como outra despesa. Os totais refletem apenas os valores que introduzires.',
  ),
  PassoGuia(
    id: 'energia',
    grupo: 'No dia a dia',
    titulo: 'Regista abastecimentos e carregamentos',
    utilidade: 'Acompanha combustível ou energia, custos e consumos por quilómetros ou horas.',
    instrucoes: [
      'Na ficha, abre «Abastecimentos e carregamentos» e toca no botão de acrescentar um registo.',
      'Indica a data, leitura, litros ou kWh e o valor pago. Confirma as opções de depósito e de atualização da leitura que se apliquem.',
      'Regista as operações seguintes para acompanhar o consumo. Se faltarem registos, usa a opção que inicia uma nova sequência.',
    ],
    nota: 'Um consumo fiável precisa de leituras e quantidades coerentes. Pode ainda não haver dados suficientes para calcular a primeira média.',
  ),
  PassoGuia(
    id: 'documentos',
    grupo: 'No dia a dia',
    titulo: 'Organiza os documentos',
    utilidade: 'Mantém apólices, comprovativos e outros ficheiros associados ao veículo.',
    instrucoes: [
      'Na ficha, abre «Pasta de documentos» e escolhe «Adicionar documento».',
      'Seleciona o ficheiro, identifica-o e indica os dados ou validade que fizerem sentido.',
      'Guarda e usa «Abrir» para consultar o anexo. Podes editar os dados ou eliminar um documento quando necessário.',
    ],
    nota: 'Os ficheiros são locais. Inclui-os numa cópia de segurança antes de mudar de aparelho, limpar o navegador ou reinstalar a app.',
  ),
  PassoGuia(
    id: 'avisos',
    grupo: 'No dia a dia',
    titulo: 'Ativa avisos e usa o calendário',
    utilidade: 'Recebe lembretes dos prazos que acompanhas na app e prepara eventos no teu calendário.',
    instrucoes: [
      'Na garagem, abre «Notificações», no sino, e revê os avisos, a hora e as preferências disponíveis.',
      'Ativa as notificações e concede a permissão do aparelho quando for pedida. Usa a opção de teste se estiver disponível.',
      'Na ficha, abre «Calendário», escolhe o prazo e confirma a criação do evento no calendário ou a abertura no Google Calendário.',
    ],
    nota: 'As notificações locais não estão disponíveis na versão Web atual. No telemóvel, dependem do suporte, permissões e funcionamento em segundo plano do sistema. Os eventos no calendário são uma ação separada.',
  ),
  PassoGuia(
    id: 'servicos',
    grupo: 'No dia a dia',
    titulo: 'Encontra serviços úteis',
    utilidade: 'Acede à pesquisa de centros de inspeção e à consulta externa de recalls.',
    instrucoes: [
      'Na ficha de um veículo compatível com a pesquisa, abre «Centros de inspeção».',
      'Indica o código postal e consulta as opções apresentadas e os contactos ou ligações disponíveis.',
      'Se tiveres o VIN/número de identificação, guarda-o na ficha e usa «Consultar recalls» para aceder ao serviço externo.',
    ],
    nota: 'Estas pesquisas precisam de Internet. A app facilita o acesso aos serviços; uma marcação só fica confirmada pelo centro e as informações externas devem ser verificadas na respetiva origem.',
  ),
  PassoGuia(
    id: 'relatorio',
    grupo: 'Guardar e partilhar',
    titulo: 'Cria um relatório PDF',
    utilidade:
        'Prepara um resumo do veículo para consultar, guardar ou partilhar.',
    instrucoes: [
      'Na ficha, toca em «Relatório PDF».',
      'Escolhe o período e revê as opções de inclusão de despesas, documentos, observações e fotografia que aparecerem.',
      'Toca em «Gerar PDF», confere em «Ver PDF» e usa «Guardar» ou «Partilhar», conforme o suporte do dispositivo.',
    ],
    nota: 'O relatório apresenta um resumo. Para transferir e recuperar a garagem completa com os seus anexos, usa a cópia de segurança.',
  ),
  PassoGuia(
    id: 'copia',
    grupo: 'Guardar e partilhar',
    titulo: 'Faz uma cópia de segurança',
    utilidade: 'Protege a garagem e transfere os teus dados entre o navegador e a app instalada.',
    instrucoes: [
      'Na garagem, abre «Cópia de segurança» e escolhe «Exportar cópia de segurança». Guarda o ficheiro num local que consigas voltar a encontrar.',
      'No destino, escolhe primeiro o perfil pretendido. Abre «Cópia de segurança» e toca em «Escolher cópia».',
      'Confere o resumo antes de «Restaurar esta cópia». A restauração substitui a garagem do perfil ativo; a app pede confirmação.',
    ],
    nota: 'Exporta a garagem atual antes de a substituíres. Entrar na mesma conta noutro aparelho não transfere automaticamente os veículos, fotografias ou PDFs.',
  ),
  PassoGuia(
    id: 'personalizar',
    grupo: 'À tua medida',
    titulo: 'Personaliza e organiza a garagem',
    utilidade: 'Adapta a apresentação ao teu gosto e encontra os veículos mais facilmente.',
    instrucoes: [
      'Na garagem, abre «Personalizar aspeto», na paleta, para mudar cores, tema, tamanho do texto, nome da garagem e imagem de entrada.',
      'Confirma em «Aplicar» para guardar as preferências. Podes escolher se o ecrã de entrada aparece ao abrir a app.',
      'Com três ou mais veículos, usa os controlos de pesquisa, tipo e ordenação da garagem. Com um ou dois, esses controlos ficam ocultos para simplificar o ecrã.',
    ],
    nota: 'O enquadramento no PC adapta-se à janela. O nome e o aspeto da garagem são preferências visuais; não alteram os registos dos veículos.',
  ),
  PassoGuia(
    id: 'apoio',
    grupo: 'À tua medida',
    titulo: 'Pede ajuda e partilha a tua opinião',
    utilidade:
        'Encontra respostas rápidas e ajuda a melhorar a app durante a BETA.',
    instrucoes: [
      'Abre o balão de ajuda no ecrã de entrada ou na garagem. Também podes voltar a este guia em «Como usar a app».',
      'Escolhe «Enviar opinião ou sugestão» ou «Comunicar um problema», seleciona o assunto e descreve o que aconteceu.',
      'Deixa um email se quiseres uma resposta e envia. Só «Mensagem enviada» confirma a receção; se falhar, conserva o formulário aberto para tentar novamente ou copia o texto.',
    ],
    nota: 'O envio de mensagens precisa de Internet. Contacto de suporte: o.meu.pendura@gmail.com. Não incluas palavras-passe na mensagem.',
  ),
];
