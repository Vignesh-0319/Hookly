import Foundation

func rupees(_ paise: Int) -> String {
  (Decimal(paise) / 100).formatted(.currency(code: "INR").locale(Locale(identifier: "en_IN")))
}

func amount(_ paise: Int) -> String {
  rupees(paise).replacingOccurrences(of: ".00", with: "")
}

extension AdDraft {
  var destinationText: String {
    switch destination {
    case .website(let url): url.absoluteString
    case .messaging: "WhatsApp Business"
    case nil: "Choose a website or messaging inbox"
    }
  }
  var cta: String { if case .messaging = destination { "Send message" } else { "Shop now" } }
  @MainActor var accountText: String {
    [AdSetupViewModel.pages.first { $0.id == pageID }?.name, selectedAccount?.name].compactMap {
      $0
    }.joined(separator: " · ")
  }
  var schedule: String {
    guard let dailyBudgetPaise, let durationDays else {
      return "Choose a daily budget and duration"
    }
    return "\(amount(dailyBudgetPaise))/day · \(durationDays) days"
  }
}
