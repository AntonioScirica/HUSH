import Foundation

/// Ricerca delle voci "a prescindere da cosa scrivi": ogni parola cercata
/// deve comparire in un campo qualsiasi della voce (titolo, utente, url,
/// note, campi extra, nome del cassetto), senza badare a maiuscole o
/// accenti, in qualsiasi ordine, e un errore di battitura è perdonato.
/// "gmail mario", "Mario Rossi Banca", "netlfix" trovano tutti la voce
/// giusta. La password resta fuori apposta: cercarla vorrebbe dire
/// scriverla in chiaro nel campo di ricerca.
public enum EntrySearch {
    /// `nil` se la voce non corrisponde, altrimenti un punteggio: più alto,
    /// più in alto va mostrata.
    public static func score(_ entry: VaultEntry, query: String, project: String = "") -> Int? {
        let parole = normalize(query).split(whereSeparator: \.isWhitespace).map(String.init)
        guard !parole.isEmpty else { return nil }
        let titolo = normalize(entry.title)
        let altri = ([entry.username, entry.url, project, entry.notes]
            + entry.customFields.filter { !$0.isProtected }.flatMap { [$0.key, $0.value] })
            .map(normalize)

        var totale = 0
        for p in parole {
            if titolo.hasPrefix(p) { totale += 100 }
            else if titolo.contains(p) { totale += 60 }
            else if altri.contains(where: { $0.contains(p) }) { totale += 30 }
            else if p.count >= 4, ([titolo] + altri).contains(where: { quasi(p, in: $0) }) { totale += 10 }
            else { return nil }
        }
        return totale
    }

    /// Le voci che corrispondono, dalla più pertinente; a parità, in ordine
    /// alfabetico di titolo.
    public static func rank<T>(_ items: [T], query: String,
                               entry: (T) -> VaultEntry, project: (T) -> String = { _ in "" }) -> [T] {
        items.compactMap { item in score(entry(item), query: query, project: project(item)).map { (item, $0) } }
            .sorted { a, b in
                a.1 != b.1 ? a.1 > b.1
                    : entry(a.0).title.localizedCaseInsensitiveCompare(entry(b.0).title) == .orderedAscending
            }
            .map(\.0)
    }

    static func normalize(_ s: String) -> String {
        s.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }

    /// Una parola del testo (o il suo inizio, mentre si sta ancora
    /// scrivendo) a un solo errore dalla parola cercata: lettera sbagliata,
    /// mancante, in più o due lettere scambiate.
    private static func quasi(_ p: String, in testo: String) -> Bool {
        let cercata = Array(p)
        return testo.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).contains { w in
            let parola = Array(w)
            if abs(parola.count - cercata.count) <= 1, distanza(cercata, parola) <= 1 { return true }
            return parola.count > cercata.count && distanza(cercata, Array(parola.prefix(cercata.count))) <= 1
        }
    }

    /// Distanza di Damerau-Levenshtein (versione "optimal string alignment").
    static func distanza(_ a: [Character], _ b: [Character]) -> Int {
        if a.isEmpty { return b.count }
        if b.isEmpty { return a.count }
        var d = Array(repeating: Array(repeating: 0, count: b.count + 1), count: a.count + 1)
        for i in 0...a.count { d[i][0] = i }
        for j in 0...b.count { d[0][j] = j }
        for i in 1...a.count {
            for j in 1...b.count {
                let costo = a[i - 1] == b[j - 1] ? 0 : 1
                d[i][j] = min(d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + costo)
                if i > 1, j > 1, a[i - 1] == b[j - 2], a[i - 2] == b[j - 1] {
                    d[i][j] = min(d[i][j], d[i - 2][j - 2] + 1)
                }
            }
        }
        return d[a.count][b.count]
    }
}
