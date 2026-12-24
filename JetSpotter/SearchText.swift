import Foundation

extension String {
    /// Whether every word of a search is somewhere in this text. Capitals, accents, spaces and
    /// dashes don't matter, so "737800" finds "737-800". An empty search finds everything.
    func matches(search: String) -> Bool {
        let text = searchable
        return search.split(whereSeparator: \.isWhitespace).allSatisfy { word in
            let word = String(word).searchable
            return word.isEmpty || text.contains(word)
        }
    }

    private var searchable: String {
        folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
            .filter { $0.isLetter || $0.isNumber }
    }
}
