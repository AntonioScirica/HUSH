import XCTest
@testable import VaultCore

final class EntrySearchTests: XCTestCase {
    let netflix = VaultEntry(title: "Netflix", username: "mario.rossi@gmail.com", password: "segreta123", url: "netflix.com")
    let banca = VaultEntry(title: "Intesa Sanpaolo", username: "MRRRSS80", password: "x", notes: "conto corrente cointestato",
                           customFields: [VaultCustomField(key: "IBAN", value: "IT60X0542811101000000123456"),
                                          VaultCustomField(key: "PIN", value: "4821", isProtected: true)])

    func testCampiParoleOrdineEAccenti() {
        XCTAssertNotNil(EntrySearch.score(netflix, query: "NETFLIX"))
        XCTAssertNotNil(EntrySearch.score(netflix, query: "gmail mario"))          // utente, parole in ordine sparso
        XCTAssertNotNil(EntrySearch.score(netflix, query: "rossi streaming", project: "Streaming")) // nome del cassetto
        XCTAssertNotNil(EntrySearch.score(banca, query: "cointestato"))             // note
        XCTAssertNotNil(EntrySearch.score(banca, query: "iban"))                    // campo extra
        XCTAssertNotNil(EntrySearch.score(VaultEntry(title: "Caffè"), query: "caffe")) // accenti
        XCTAssertNil(EntrySearch.score(netflix, query: "netflix banca"))            // tutte le parole devono esserci
    }

    func testErroriDiBattitura() {
        XCTAssertNotNil(EntrySearch.score(netflix, query: "netlfix"))  // lettere scambiate
        XCTAssertNotNil(EntrySearch.score(netflix, query: "netfix"))   // lettera mancante
        XCTAssertNotNil(EntrySearch.score(netflix, query: "netfli"))   // ancora a metà parola
        XCTAssertNil(EntrySearch.score(netflix, query: "spotify"))
        XCTAssertNil(EntrySearch.score(netflix, query: "nx"))          // parole corte: nessuna tolleranza
    }

    func testSegretiFuoriDallaRicerca() {
        XCTAssertNil(EntrySearch.score(netflix, query: "segreta123"))   // password
        XCTAssertNil(EntrySearch.score(banca, query: "4821"))           // campo protetto
    }

    func testOrdine() {
        let voci = [VaultEntry(title: "Email lavoro", username: "netflix-fan"), netflix, VaultEntry(title: "My Netflix")]
        XCTAssertEqual(EntrySearch.rank(voci, query: "netflix", entry: { $0 }).map(\.title),
                       ["Netflix", "My Netflix", "Email lavoro"])
    }
}
