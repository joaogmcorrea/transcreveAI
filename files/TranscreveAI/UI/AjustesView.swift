import AppKit
import Combine
import Sparkle
import SwiftUI
import TranscreveMotores

/// Ajustes (… › Ajustes…), no desenho dos Ajustes do Cutline *(pedido do owner, 21/12/2026)*: abas com ícone
/// no topo e, em cada aba, rótulos com dois-pontos à direita, caixas de seleção, menus e uma nota curta
/// embaixo do que precisa de explicação. O "…" do painel continua com os atalhos rápidos.
///
/// Abas do AppKit (`NSTabViewController` no estilo barra de ferramentas), porque o app não tem cena `Settings`
/// do SwiftUI. Cada aba é medida uma vez e a janela toma esse tamanho: deixar o tamanho seguir o conteúdo
/// sozinho (`preferredContentSize`) com o Form agrupado de antes criava um ciclo de layout que derrubava o app.
enum JanelaDeAjustes {
    static func criar(historico: Historico) -> NSWindow {
        let abas = AbasDosAjustes()
        abas.adicionar(.geral, AjustesGerais())
        abas.adicionar(.transcricao, AjustesDeTranscricao())
        abas.adicionar(.historico, AjustesDoHistorico(historico: historico))

        let janela = NSWindow(contentViewController: abas)
        janela.styleMask = [.titled, .closable]
        janela.toolbarStyle = .preference
        janela.isReleasedWhenClosed = false
        abas.escolherAbaGuardada()
        janela.center()
        return janela
    }
}

enum AbaDosAjustes: String, CaseIterable {
    case geral, transcricao, historico

    static let chave = "abaDosAjustes"

    var titulo: String {
        switch self {
        case .geral: String(localized: "Geral")
        case .transcricao: String(localized: "Transcrição")
        case .historico: String(localized: "Histórico")
        }
    }

    var simbolo: String {
        switch self {
        case .geral: "gearshape"
        case .transcricao: "waveform"
        case .historico: "clock"
        }
    }
}

/// As abas: ao trocar, a janela toma o tamanho da aba (com o topo parado) e guarda a escolha.
final class AbasDosAjustes: NSTabViewController {
    /// Largura de todas as abas, como no Cutline: a janela não pula de lado ao trocar.
    static let largura: CGFloat = 600
    /// A altura que cada aba pede, medida pelo SwiftUI (com o tamanho automático desligado, a vista mede zero).
    private var medidas: [String: () -> CGFloat] = [:]

    override func viewDidLoad() {
        super.viewDidLoad()
        tabStyle = .toolbar
    }

    func adicionar<Conteudo: View>(_ aba: AbaDosAjustes, _ conteudo: Conteudo) {
        let controlador = NSHostingController(rootView: conteudo)
        controlador.sizingOptions = []
        controlador.title = aba.titulo
        let item = NSTabViewItem(viewController: controlador)
        item.identifier = aba.rawValue
        item.label = aba.titulo
        item.image = NSImage(systemSymbolName: aba.simbolo, accessibilityDescription: aba.titulo)
        medidas[aba.rawValue] = { [unowned controlador] in
            controlador.sizeThatFits(in: NSSize(width: Self.largura, height: 10_000)).height
        }
        addTabViewItem(item)
    }

    func escolherAbaGuardada() {
        let guardada = UserDefaults.standard.string(forKey: AbaDosAjustes.chave)
        let indice = tabViewItems.firstIndex { $0.identifier as? String == guardada } ?? 0
        selectedTabViewItemIndex = indice
        ajustarJanela(para: tabViewItems[indice], animar: false)
    }

    override func tabView(_ tabView: NSTabView, didSelect item: NSTabViewItem?) {
        super.tabView(tabView, didSelect: item)
        guard let item else { return }
        UserDefaults.standard.set(item.identifier as? String, forKey: AbaDosAjustes.chave)
        ajustarJanela(para: item, animar: view.window?.isVisible == true)
    }

    private func ajustarJanela(para item: NSTabViewItem, animar: Bool) {
        guard let id = item.identifier as? String, let medir = medidas[id], let janela = view.window else { return }
        let altura = ceil(medir())
        let quadro = janela.frameRect(forContentRect: NSRect(x: 0, y: 0, width: Self.largura, height: altura))
        var novo = janela.frame
        novo.origin.y += novo.height - quadro.height
        novo.size = quadro.size
        janela.setFrame(novo, display: true, animate: animar)
    }
}

// MARK: - Peças do formulário (as mesmas do Cutline)

/// Uma aba: grade própria (o estilo de colunas do Form empurrava algumas linhas), no alto e no meio.
private struct PainelDeAjustes<Conteudo: View>: View {
    @ViewBuilder let conteudo: Conteudo

    var body: some View {
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 10, verticalSpacing: 14) { conteudo }
            .toggleStyle(.checkbox)
            .padding(.horizontal, 40)
            .padding(.vertical, 24)
            .fixedSize()
            .frame(width: AbasDosAjustes.largura)
    }
}

/// Uma linha: o rótulo com dois-pontos à esquerda (alinhado à direita), os controles à direita.
/// Sem rótulo, os controles ficam embaixo dos de cima.
private struct LinhaDeAjuste<Conteudo: View>: View {
    let titulo: LocalizedStringKey?
    @ViewBuilder let conteudo: Conteudo

    init(_ titulo: LocalizedStringKey? = nil, @ViewBuilder conteudo: () -> Conteudo) {
        self.titulo = titulo
        self.conteudo = conteudo()
    }

    var body: some View {
        GridRow {
            if let titulo {
                Text(titulo).gridColumnAlignment(.trailing)
            } else {
                Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
            }
            conteudo
        }
    }
}

/// O texto pequeno embaixo de um controle, que diz o que ele faz.
private struct NotaDeAjuste: View {
    let texto: Text

    init(_ texto: LocalizedStringKey) { self.texto = Text(texto) }
    init(verbatim texto: String) { self.texto = Text(verbatim: texto) }

    var body: some View {
        texto
            .font(.caption)
            .foregroundStyle(.secondary)
            .frame(width: 360, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}

private struct Divisoria: View {
    var body: some View {
        Divider().gridCellUnsizedAxes(.horizontal)
    }
}

// MARK: - Geral

private struct AjustesGerais: View {
    @AppStorage(Preferencia.copiarAoTerminar) private var copiarAoTerminar = true
    @AppStorage(Preferencia.somAoTerminar) private var somAoTerminar = true
    @AppStorage(Preferencia.abrirAoArrastar) private var abrirAoArrastar = true
    @State private var abrirAoIniciar = InicioAutomatico.ativo
    @State private var finderAtivo = MenuDoFinder.ativo
    @State private var automatico = Atualizacoes.atualizador.automaticallyChecksForUpdates
    @State private var podeProcurar = false

    var body: some View {
        PainelDeAjustes {
            LinhaDeAjuste("Início:") {
                Toggle("Abrir ao iniciar o Mac", isOn: Binding(
                    get: { abrirAoIniciar },
                    set: { InicioAutomatico.definir($0); abrirAoIniciar = InicioAutomatico.ativo }))
            }
            LinhaDeAjuste("Arrastar:") {
                VStack(alignment: .leading, spacing: 4) {
                    Toggle("Abrir o painel quando um áudio chega perto da barra de menus", isOn: $abrirAoArrastar)
                    NotaDeAjuste("Solte no painel ou direto no ícone da barra. Se soltar em outro lugar, o painel fecha sozinho.")
                }
            }
            LinhaDeAjuste("Ao terminar:") {
                VStack(alignment: .leading, spacing: 6) {
                    Toggle("Copiar o texto", isOn: $copiarAoTerminar)
                    Toggle("Tocar um som", isOn: $somAoTerminar)
                }
            }
            // A extensão liga e desliga nos Ajustes do Sistema; o estado é relido quando o app volta à frente.
            LinhaDeAjuste("Finder:") {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(finderAtivo ? "Ligado" : "Desligado").foregroundStyle(.secondary)
                        Button(finderAtivo ? "Ajustes do Sistema…" : "Ligar…") { MenuDoFinder.abrirAjustesDoSistema() }
                    }
                    NotaDeAjuste("“Transcrever com o TranscreveAI” no botão direito de áudios e vídeos: copia o texto ou exporta um .txt ou legendas .srt, sem abrir o painel.")
                }
            }
            Divisoria()
            LinhaDeAjuste("Atualizações:") {
                VStack(alignment: .leading, spacing: 8) {
                    Toggle("Procurar atualizações automaticamente", isOn: Binding(
                        get: { automatico },
                        set: { automatico = $0; Atualizacoes.atualizador.automaticallyChecksForUpdates = $0 }))
                        .disabled(!Atualizacoes.ativo)
                    HStack(spacing: 8) {
                        Button("Procurar agora") { Atualizacoes.atualizador.checkForUpdates() }
                            .disabled(!podeProcurar)
                        Text("Versão \(versao)").foregroundStyle(.secondary)
                    }
                    if !Atualizacoes.ativo {
                        NotaDeAjuste("Desligado nos builds de teste (debug).")
                    }
                }
            }
        }
        .onReceive(Atualizacoes.atualizador.publisher(for: \.canCheckForUpdates)) { podeProcurar = $0 }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            finderAtivo = MenuDoFinder.ativo
            abrirAoIniciar = InicioAutomatico.ativo
        }
    }

    private var versao: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
    }
}

// MARK: - Transcrição

private struct AjustesDeTranscricao: View {
    @AppStorage(Preferencia.modelo) private var modelo: ModeloTranscricao = .automatico
    @AppStorage(Preferencia.idioma) private var idioma: IdiomaAudio = .auto
    @State private var parakeet: String = "…"

    var body: some View {
        PainelDeAjustes {
            LinhaDeAjuste("Modelo:") {
                VStack(alignment: .leading, spacing: 4) {
                    Picker("Modelo:", selection: $modelo) {
                        ForEach(ModeloTranscricao.allCases.filter(\.disponivel)) { Text($0.nome).tag($0) }
                    }
                    .labelsHidden()
                    .fixedSize()
                    NotaDeAjuste(verbatim: modelo.descricao + " " + String(localized: "Tudo é transcrito neste Mac; nada sai da máquina."))
                }
            }
            LinhaDeAjuste("Idioma do áudio:") {
                Picker("Idioma do áudio:", selection: $idioma) {
                    ForEach(IdiomaAudio.allCases) { Text($0.nome).tag($0) }
                }
                .labelsHidden()
                .fixedSize()
            }
            Divisoria()
            LinhaDeAjuste("Parakeet v3:") {
                Text(parakeet).foregroundStyle(.secondary)
            }
            LinhaDeAjuste("Apple Speech:") {
                Text("Já vem no macOS").foregroundStyle(.secondary)
            }
        }
        .task {
            let motor = MotorParakeet.compartilhado
            let pronto = await motor.pronto
            let baixado = await motor.baixado
            parakeet = pronto ? String(localized: "Carregado e pronto")
                : baixado ? String(localized: "Baixado (~470 MB)")
                : String(localized: "Baixa sozinho na primeira transcrição")
        }
    }
}

// MARK: - Histórico

private struct AjustesDoHistorico: View {
    let historico: Historico

    @AppStorage(Preferencia.guardarHistorico) private var guardarHistorico = true
    @AppStorage(Preferencia.historicoSoNaSessao) private var soNaSessao = true
    @State private var confirmarLimpeza = false

    var body: some View {
        PainelDeAjustes {
            LinhaDeAjuste("Histórico:") {
                VStack(alignment: .leading, spacing: 6) {
                    Toggle("Guardar as transcrições neste Mac", isOn: $guardarHistorico)
                    Toggle("Apagar ao desligar ou reiniciar o Mac", isOn: $soNaSessao)
                        .disabled(!guardarHistorico)
                    NotaDeAjuste("Guarda as \(Historico.limite) mais recentes. Os áudios originais nunca são tocados.")
                        .padding(.top, -2)
                }
            }
            LinhaDeAjuste("Guardadas:") {
                Text(contagem).foregroundStyle(.secondary)
            }
            LinhaDeAjuste {
                HStack(spacing: 8) {
                    Button("Mostrar no Finder") {
                        NSWorkspace.shared.activateFileViewerSelecting([historico.pasta])
                    }
                    Button("Limpar histórico…", role: .destructive) { confirmarLimpeza = true }
                        .disabled(historico.itens.isEmpty)
                }
            }
        }
        .confirmationDialog("Apagar todo o histórico?", isPresented: $confirmarLimpeza) {
            Button(historico.itens.count == 1 ? "Apagar 1 transcrição" : "Apagar \(historico.itens.count) transcrições",
                   role: .destructive) { historico.limpar() }
        } message: {
            Text("As transcrições somem deste Mac. Os áudios originais não são tocados.")
        }
    }

    private var contagem: String {
        switch historico.itens.count {
        case 0: String(localized: "Nenhuma transcrição guardada")
        case 1: String(localized: "1 transcrição guardada")
        default: String(localized: "\(historico.itens.count) transcrições guardadas")
        }
    }
}
