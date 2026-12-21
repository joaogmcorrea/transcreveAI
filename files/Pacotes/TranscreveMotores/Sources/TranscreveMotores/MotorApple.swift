import AVFoundation
import Speech

/// Apple Speech (`SpeechAnalyzer` + `SpeechTranscriber`): já vem no macOS, sem download para o pt-BR, e entrega o
/// texto aos poucos (a prévia ao vivo). É o motor de reserva enquanto o Parakeet baixa e compila.
public enum MotorApple {
    /// `idioma`: código BCP 47 ("pt-BR", "en"…) ou `nil` para pt-BR. O Apple Speech não detecta o idioma sozinho,
    /// e usar o idioma do sistema erra feio num Mac em inglês com áudio em português (visto no teste da v0.4).
    public static func transcrever(
        _ audio: AudioPronto, idioma: String?, progresso: @escaping @Sendable (Progresso) -> Void
    ) async throws -> [Segmento] {
        let pedido = Locale(identifier: idioma ?? "pt-BR")
        guard let locale = await SpeechTranscriber.supportedLocale(equivalentTo: pedido) else {
            throw ErroDeTranscricao.idiomaIndisponivel(pedido.identifier)
        }

        // O preset de transcrição, mais o tempo de cada trecho do texto (as palavras das legendas .srt).
        let base = SpeechTranscriber.Preset.transcription
        let transcritor = SpeechTranscriber(
            locale: locale, transcriptionOptions: base.transcriptionOptions, reportingOptions: base.reportingOptions,
            attributeOptions: base.attributeOptions.union([.audioTimeRange]))
        if let instalacao = try await AssetInventory.assetInstallationRequest(supporting: [transcritor]) {
            progresso(Progresso(etapa: .preparandoModelo))
            try await instalacao.downloadAndInstall()
        }
        let analisador = SpeechAnalyzer(modules: [transcritor])
        let arquivo = try AVAudioFile(forReading: audio.url)
        progresso(Progresso(etapa: .transcrevendo(0)))

        async let frases = coletar(transcritor, duracao: audio.duracao, progresso: progresso)
        try await withTaskCancellationHandler {
            if let ultimo = try await analisador.analyzeSequence(from: arquivo) {
                try await analisador.finalizeAndFinish(through: ultimo)
            } else {
                await analisador.cancelAndFinishNow()
            }
        } onCancel: {
            Task { await analisador.cancelAndFinishNow() }
        }
        return try await frases
    }

    private static func coletar(
        _ transcritor: SpeechTranscriber, duracao: TimeInterval, progresso: @escaping @Sendable (Progresso) -> Void
    ) async throws -> [Segmento] {
        var frases: [Segmento] = []
        for try await resultado in transcritor.results {
            var texto = String(resultado.text.characters).trimmingCharacters(in: .whitespacesAndNewlines)
            // Às vezes o resultado começa com o ponto final do anterior (". Parte dois…"): devolve o sinal à frase anterior.
            if let primeiro = texto.first, primeiro.isPunctuation, var anterior = frases.last {
                let sinais = texto.prefix { $0.isPunctuation || $0 == " " }.filter { $0 != " " }
                if let ultimo = anterior.texto.last, !ultimo.isPunctuation { anterior.texto += String(sinais.prefix(1)) }
                frases[frases.count - 1] = anterior
                texto = String(texto.drop { $0.isPunctuation || $0 == " " })
            }
            guard !texto.isEmpty else { continue }
            let frase = Segmento(
                inicio: resultado.range.start.seconds, fim: resultado.range.end.seconds, texto: texto,
                palavras: palavras(de: resultado.text))
            frases.append(frase)
            progresso(Progresso(etapa: .transcrevendo(min(1, frase.fim / max(duracao, 0.1))), previa: frases))
        }
        return frases
    }

    /// As palavras do resultado: cada trecho com tempo (`audioTimeRange`) é uma palavra ou um pedaço dela; um trecho
    /// sem espaço na frente gruda na palavra anterior. Pontuação solta no começo fica de fora (foi para a frase de antes).
    private static func palavras(de texto: AttributedString) -> [Segmento]? {
        var palavras: [Segmento] = []
        for trecho in texto.runs {
            guard let tempo = trecho.audioTimeRange else { continue }
            let pedaco = String(texto[trecho.range].characters)
            let limpo = pedaco.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !limpo.isEmpty else { continue }
            let abre = pedaco.first?.isWhitespace == true || palavras.isEmpty
            if abre {
                if palavras.isEmpty, limpo.allSatisfy(\.isPunctuation) { continue }
                palavras.append(Segmento(inicio: tempo.start.seconds, fim: tempo.end.seconds, texto: limpo))
            } else {
                palavras[palavras.count - 1].texto += limpo
                palavras[palavras.count - 1].fim = tempo.end.seconds
            }
        }
        return palavras.isEmpty ? nil : palavras
    }
}
