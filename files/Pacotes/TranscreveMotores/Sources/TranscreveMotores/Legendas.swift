import Foundation

/// Os formatos com tempo *(pedido do owner, 21/12/2026)*: o .txt com o tempo de cada parágrafo e as legendas .srt
/// montadas pelo tempo de cada palavra.
public enum Legendas {
    /// Até 2 linhas de 42 caracteres, como pedem os guias de legenda (Netflix, BBC).
    static let porLinha = 42
    static let porLegenda = 84
    /// Uma legenda fica na tela de 1 a 6 s (até 7 s para não cortar uma palavra solta).
    static let duracaoMaxima: TimeInterval = 6
    static let duracaoMinima: TimeInterval = 1
    /// Uma pausa maior que isto entre duas palavras fecha a legenda.
    static let pausa: TimeInterval = 0.7

    /// O texto com o tempo de cada parágrafo: "[00:01:23] texto", um parágrafo por bloco.
    public static func textoComTempo(_ paragrafos: [Segmento]) -> String {
        paragrafos.map { "[\(relogio($0.inicio))] \($0.texto)" }.joined(separator: "\n\n")
    }

    /// O arquivo .srt: legendas numeradas, "00:00:01,200 --> 00:00:04,000" e o texto em uma ou duas linhas.
    public static func srt(_ paragrafos: [Segmento]) -> String {
        legendas(paragrafos).enumerated().map { indice, legenda in
            "\(indice + 1)\n\(relogio(legenda.inicio, milesimos: true)) --> \(relogio(legenda.fim, milesimos: true))\n"
                + linhas(legenda.texto).joined(separator: "\n")
        }.joined(separator: "\n\n") + "\n"
    }

    /// As legendas, cada uma com o tempo e o texto (ainda numa linha só).
    static func legendas(_ paragrafos: [Segmento]) -> [Segmento] {
        var grupos: [[Segmento]] = []
        for paragrafo in paragrafos {
            // Sem tempos por palavra (histórico antigo, motor sem tempos), o parágrafo inteiro é repartido em `separar`.
            let palavras = separar(paragrafo.palavras ?? [paragrafo])
            var atual: [Segmento] = []
            var doParagrafo: [[Segmento]] = []

            func fechar() {
                if !atual.isEmpty { doParagrafo.append(atual) }
                atual = []
            }

            for palavra in palavras {
                if let primeira = atual.first, let ultima = atual.last {
                    let duracao = palavra.fim - primeira.inicio
                    if !cabe(atual + [palavra]) || duracao > duracaoMaxima + 1 || palavra.inicio - ultima.fim > pausa {
                        fechar()
                    } else if duracao > duracaoMaxima || texto(atual + [palavra]).count > porLegenda - 12,
                              terminaPausa(ultima.texto) {
                        // Perto do limite: melhor quebrar numa vírgula ou ponto do que no meio da frase.
                        fechar()
                    }
                }
                atual.append(palavra)
                if terminaFrase(palavra.texto) { fechar() }
            }
            fechar()
            grupos += semSobras(doParagrafo)
        }
        var legendas = grupos.compactMap { grupo -> Segmento? in
            guard let primeira = grupo.first, let ultima = grupo.last else { return nil }
            return Segmento(inicio: primeira.inicio, fim: ultima.fim, texto: texto(grupo))
        }
        // Cada legenda fica pelo menos 1 s, sem passar do começo da seguinte.
        for i in legendas.indices {
            let limite = i + 1 < legendas.count ? legendas[i + 1].inicio : .infinity
            if legendas[i].fim - legendas[i].inicio < duracaoMinima {
                legendas[i].fim = min(legendas[i].inicio + duracaoMinima, limite)
            }
        }
        return legendas
    }

    /// Uma sobra no fim de uma frase ("direitinho.", sozinha na tela por um instante) puxa as últimas palavras da
    /// legenda de antes, quando as duas são da mesma frase e colam no tempo, até ficar com uns 25 caracteres.
    private static func semSobras(_ grupos: [[Segmento]]) -> [[Segmento]] {
        var grupos = grupos
        for i in grupos.indices.dropFirst() {
            guard texto(grupos[i]).count < 20, let anterior = grupos[i - 1].last, !terminaFrase(anterior.texto),
                  let primeira = grupos[i].first, primeira.inicio - anterior.fim <= pausa else { continue }
            while texto(grupos[i]).count < 25, grupos[i - 1].count > 3, let ultima = grupos[i - 1].last,
                  !terminaPausa(ultima.texto), cabe([ultima] + grupos[i]),
                  grupos[i].last!.fim - ultima.inicio <= duracaoMaxima {
                grupos[i].insert(grupos[i - 1].removeLast(), at: 0)
            }
        }
        return grupos
    }

    /// O texto da legenda cabe em duas linhas de até 42 caracteres.
    private static func cabe(_ palavras: [Segmento]) -> Bool {
        linhas(texto(palavras)).allSatisfy { $0.count <= porLinha }
    }

    private static func texto(_ palavras: [Segmento]) -> String {
        palavras.map(\.texto).joined(separator: " ")
    }

    /// O texto de uma legenda em até duas linhas: quebra num espaço em que as duas cabem em 42 caracteres, o mais
    /// perto do meio; se nenhum serve, no espaço mais perto do meio.
    static func linhas(_ texto: String) -> [String] {
        guard texto.count > porLinha else { return [texto] }
        let meio = texto.count / 2
        let cortes = texto.indices.filter { texto[$0] == " " }.map { texto.distance(from: texto.startIndex, to: $0) }
        let bons = cortes.filter { $0 <= porLinha && texto.count - $0 - 1 <= porLinha }
        guard let corte = (bons.isEmpty ? cortes : bons).min(by: { abs($0 - meio) < abs($1 - meio) }) else {
            return [texto]
        }
        let indice = texto.index(texto.startIndex, offsetBy: corte)
        return [String(texto[..<indice]), String(texto[texto.index(after: indice)...])]
    }

    /// "00:01:23" ou, nas legendas, "00:01:23,450".
    static func relogio(_ segundos: TimeInterval, milesimos: Bool = false) -> String {
        let total = Int((max(0, segundos) * 1000).rounded())
        let h = total / 3_600_000, m = total / 60_000 % 60, s = total / 1000 % 60, ms = total % 1000
        let base = String(format: "%02d:%02d:%02d", h, m, s)
        return milesimos ? base + String(format: ",%03d", ms) : base
    }

    // MARK: Utilidades

    /// Uma "palavra" com espaços dentro (o pedaço inteiro quando o motor não deu os tempos) é dividida, e o tempo
    /// dela é repartido pelo tamanho de cada parte.
    private static func separar(_ palavras: [Segmento]) -> [Segmento] {
        palavras.flatMap { palavra -> [Segmento] in
            let partes = palavra.texto.split(whereSeparator: \.isWhitespace).map(String.init)
            guard partes.count > 1 else { return partes.isEmpty ? [] : [palavra] }
            let letras = Double(partes.map(\.count).reduce(0, +))
            let duracao = palavra.fim - palavra.inicio
            var inicio = palavra.inicio
            return partes.map { parte in
                let fim = inicio + duracao * Double(parte.count) / max(letras, 1)
                defer { inicio = fim }
                return Segmento(inicio: inicio, fim: fim, texto: parte)
            }
        }
    }

    private static func terminaFrase(_ texto: String) -> Bool {
        texto.last.map { ".?!…".contains($0) } ?? false
    }

    private static func terminaPausa(_ texto: String) -> Bool {
        texto.last.map { ",;:.?!…".contains($0) } ?? false
    }
}
