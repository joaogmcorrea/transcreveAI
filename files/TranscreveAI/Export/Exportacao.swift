import Foundation
import TranscreveMotores

/// Salvar a transcrição em arquivo, ao lado do áudio *(21/12/2026, pedido do owner)*: o `.txt` com o tempo de cada
/// parágrafo ("[00:01:23] texto") e as legendas `.srt`, montadas pelo tempo de cada palavra (`Legendas`).
enum Exportacao {
    enum Formato: String {
        case txt, srt

        func conteudo(_ paragrafos: [Segmento]) -> String {
            switch self {
            case .txt: Legendas.textoComTempo(paragrafos) + "\n"
            case .srt: Legendas.srt(paragrafos)
            }
        }
    }

    /// Grava `<nome do áudio>.<formato>` na pasta do áudio; se o nome já existe, `<nome> 2.txt`, `<nome> 3.txt`…
    /// Sem permissão de escrita ali, vai para Downloads. Devolve onde ficou.
    static func salvar(_ paragrafos: [Segmento], como formato: Formato, ao audio: URL) throws -> URL {
        let texto = formato.conteudo(paragrafos)
        let nome = audio.deletingPathExtension().lastPathComponent
        do {
            let destino = livre(nome, formato, em: audio.deletingLastPathComponent())
            try texto.write(to: destino, atomically: true, encoding: .utf8)
            return destino
        } catch {
            let downloads = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask)[0]
            let destino = livre(nome, formato, em: downloads)
            try texto.write(to: destino, atomically: true, encoding: .utf8)
            return destino
        }
    }

    private static func livre(_ nome: String, _ formato: Formato, em pasta: URL) -> URL {
        var destino = pasta.appendingPathComponent(nome).appendingPathExtension(formato.rawValue)
        var numero = 2
        while FileManager.default.fileExists(atPath: destino.path) {
            destino = pasta.appendingPathComponent("\(nome) \(numero)").appendingPathExtension(formato.rawValue)
            numero += 1
        }
        return destino
    }
}
