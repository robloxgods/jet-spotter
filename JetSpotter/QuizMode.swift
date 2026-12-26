import Foundation

enum QuizMode: String, CaseIterable, Codable, Identifiable {
    case casual, thorough

    static var gameTitle: String { "Quizzes".translated }
    static var details: String { "Test your non visual knowledge!".translated }

    var id: Self { self }

    var title: String {
        switch self {
        case .casual: "Casual".translated
        case .thorough: "Thorough".translated
        }
    }

    var details: String {
        switch self {
        case .casual: "Simple quiz questions to test your knowledge!".translated
        case .thorough: "Deeper questions, deeper knowledge required!".translated
        }
    }

    /// Random picks from the photos of jet airliners.
    var photo: String {
        switch self {
        case .casual: "Jet, Embraer ERJ 140, Embraer, ERJ 140, none, American Eagle"
        case .thorough: "Jet, Tupolev Tu-104, Tupolev, Tu-104, none, Aeroflot"
        }
    }

    /// For a right answer. A wrong one changes nothing.
    var points: Int {
        switch self {
        case .casual: 2
        case .thorough: 10
        }
    }

    var questions: [QuizQuestion] { QuizQuestion.all.filter { $0.mode == self } }
}

/// One entry of quiz.json.
struct QuizQuestion: Decodable, Identifiable, Sendable {
    let id: Int
    let mode: QuizMode
    let question: String
    /// The first one is right. They are mixed when the question comes up.
    let options: [String]
    /// The name of a photo from the guessing games that fits the question, but doesn't help with it.
    let photo: String?

    /// Xcode stores accented letters in decomposed form, so the name has to match that.
    var photoName: String? { photo?.decomposedStringWithCanonicalMapping }

    var text: String { Localizer.shared.translate(question, in: .quiz) }

    func text(ofOption index: Int) -> String {
        let option = options[index]
        let translated = Localizer.shared.translate(option, in: .quiz)
        guard translated == option else { return translated }
        // The names of places, manufacturers and airlines are in the other lists.
        let name = option.placeName.manufacturerName.airlineName
        return name == option ? name.leftToRight : name
    }

    static let all: [QuizQuestion] = {
        guard let url = Bundle.app.url(forResource: "quiz", withExtension: "json") else {
            fatalError("quiz.json is missing from the app")
        }
        do {
            return try JSONDecoder().decode([QuizQuestion].self, from: Data(contentsOf: url))
        } catch {
            fatalError("quiz.json could not be read: \(error)")
        }
    }()
}
