import Flutter
import UIKit
import EventKit
import EventKitUI

public final class PenduraCalendarioPlugin: NSObject, FlutterPlugin, EKEventEditViewDelegate {
    private var pendente: FlutterResult?
    private var store: EKEventStore?

    public static func register(with registrar: FlutterPluginRegistrar) {
        let canal = FlutterMethodChannel(name: "pt.omeupendura/calendario", binaryMessenger: registrar.messenger())
        let instancia = PenduraCalendarioPlugin()
        registrar.addMethodCallDelegate(instancia, channel: canal)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard call.method == "abrir" else { result(FlutterMethodNotImplemented); return }
        guard pendente == nil else {
            result(FlutterError(code: "OCUPADO", message: "O calendário já está aberto.", details: nil)); return
        }
        guard let dados = call.arguments as? [String: Any],
              let titulo = dados["titulo"] as? String, !titulo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              let ano = dados["ano"] as? Int, (1...9999).contains(ano),
              let mes = dados["mes"] as? Int, let dia = dados["dia"] as? Int else {
            result(FlutterError(code: "DADOS_INVALIDOS", message: "Faltam os dados do evento.", details: nil)); return
        }
        var calendario = Calendar(identifier: .gregorian)
        calendario.timeZone = .autoupdatingCurrent
        let componentes = DateComponents(year: ano, month: mes, day: dia)
        guard let inicio = calendario.date(from: componentes),
              calendario.component(.year, from: inicio) == ano,
              calendario.component(.month, from: inicio) == mes,
              calendario.component(.day, from: inicio) == dia,
              let fim = calendario.date(byAdding: .day, value: 1, to: inicio) else {
            result(FlutterError(code: "DADOS_INVALIDOS", message: "A data do evento é inválida.", details: nil)); return
        }
        pendente = result
        let eventos = EKEventStore()
        store = eventos
        let evento = EKEvent(eventStore: eventos)
        evento.title = titulo
        evento.notes = dados["descricao"] as? String
        evento.startDate = inicio
        evento.endDate = fim
        evento.isAllDay = true
        evento.timeZone = .autoupdatingCurrent

        if #available(iOS 17.0, *) {
            // O editor do sistema guarda apenas o evento confirmado pela pessoa.
            apresentar(evento, eventos)
        } else {
            switch EKEventStore.authorizationStatus(for: .event) {
            case .authorized:
                apresentar(evento, eventos)
            case .notDetermined:
                eventos.requestAccess(to: .event) { [weak self] permitido, _ in
                    DispatchQueue.main.async {
                        if permitido { self?.apresentar(evento, eventos) }
                        else { self?.semPermissao() }
                    }
                }
            default: semPermissao()
            }
        }
    }

    private func semPermissao() {
        terminar(FlutterError(code: "SEM_PERMISSAO", message: "Permite o acesso ao calendário nas definições do iPhone.", details: nil))
    }

    private func apresentar(_ evento: EKEvent, _ eventos: EKEventStore) {
        DispatchQueue.main.async {
            let janelas = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
                .filter { $0.activationState == .foregroundActive }.flatMap { $0.windows }
            // Projetos antigos sem UIScene ainda usam a janela da aplicação.
            let janela = janelas.first(where: { $0.isKeyWindow })
                ?? UIApplication.shared.windows.first(where: { $0.isKeyWindow })
            guard var topo = janela?.rootViewController else {
                self.terminar("indisponivel"); return
            }
            while let apresentado = topo.presentedViewController { topo = apresentado }
            guard !topo.isBeingDismissed else { self.terminar("indisponivel"); return }
            let editor = EKEventEditViewController()
            editor.eventStore = eventos
            editor.event = evento
            editor.editViewDelegate = self
            editor.modalPresentationStyle = .fullScreen
            topo.present(editor, animated: true)
        }
    }

    public func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction) {
        controller.dismiss(animated: true) {
            self.terminar(action == .saved ? "guardado" : "cancelado")
        }
    }

    private func terminar(_ valor: Any) {
        let resposta = pendente
        pendente = nil
        store = nil
        resposta?(valor)
    }
}
