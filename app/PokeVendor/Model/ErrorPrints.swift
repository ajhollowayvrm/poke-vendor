import SwiftUI

// Error cards (docs/proposals/realism.md, section 10). tools/export/add_errors.py puts each error print in the "errors"
// list of its set file. An error print is not in the slot map, so a pull reaches it only through `swapped`.

enum ErrorPrints {
    /// The error prints of each loaded set, by the key of the print whose pulls they take.
    private static var bySwapKey: [String: [String: [CardPrint]]] = [:]

    static func key(_ print: CardPrint) -> String { print.num + "|" + print.name + "|" + print.variant }

    /// The error prints that can take the place of this print in a pull.
    static func candidates(for print: CardPrint, slug: String) -> [CardPrint] {
        guard SetLibrary.info(slug) != nil else { return [] }
        if bySwapKey[slug] == nil {
            var table: [String: [CardPrint]] = [:]
            for error in SetLibrary.set(slug).errors ?? [] {
                guard let share = error.pullShare, share > 0 else { continue }
                table[error.replaces ?? (error.num + "|" + error.name + "|" + (error.errorOf ?? error.variant)), default: []].append(error)
            }
            bySwapKey[slug] = table
        }
        return bySwapKey[slug]?[key(print)] ?? []
    }

    /// The print that a pull of `print` gives. An error print takes the place of its normal print at its pull share.
    /// `roll` is a number from 0 to 1. A print with no error print comes back as it is.
    static func swapped(_ print: CardPrint, slug: String, roll: Double = .random(in: 0..<1)) -> CardPrint {
        var rest = roll
        for error in candidates(for: print, slug: slug) {
            let share = error.pullShare ?? 0
            if rest < share { return error }
            rest -= share
        }
        return print
    }
}

extension CardPrint {
    /// The variant that the player sees. An error print looks like its normal print in lists and on buy screens.
    var shownVariant: String { errorOf ?? variant }

    /// The normal print of an error print, or nil for any other print.
    var normalPrint: CardPrint? {
        guard let errorOf, let setSlug else { return nil }
        return SetLibrary.print(slug: setSlug, num: num, name: name, variant: errorOf)
    }

    /// The print that a naive seller prices: an error print is priced as its normal print.
    var naivePrint: CardPrint { normalPrint ?? self }
}

extension VendorKind {
    /// A seller who does not know the errors: a collector, a garage sale, or an estate sale. A dealer prices an error
    /// print at its own price.
    var isNaiveSeller: Bool {
        switch self {
        case .collector, .garageSale, .estateSale: true
        default: false
        }
    }
}

extension VendorItem {
    /// The error of a card or a slab on a table, for the Error card guide.
    var errorName: String? {
        switch goods {
        case .single(let print, _, _), .slab(let print, _, _): print.errorName
        default: nil
        }
    }
}

@MainActor
extension GameStore {
    /// The player can see the error of this card: the Error card guide, or one day of ownership.
    func errorSeen(_ card: OwnedCard) -> Bool {
        card.print.errorName != nil && (hasUpgrade(.errorGuide) || data.day > card.acquiredDay)
    }
}

/// "Error card" with the error, on a table, in hunting stock, and in a lot. It needs the Error card guide.
struct ErrorLine: View {
    @Environment(GameStore.self) private var store
    let goods: VendorGoods

    var body: some View {
        if store.hasUpgrade(.errorGuide) {
            switch goods {
            case .single(let print, _, _), .slab(let print, _, _):
                if let name = print.errorName {
                    Label("Error card · \(name)", systemImage: "exclamationmark.magnifyingglass")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.green)
                }
            default:
                EmptyView()
            }
        }
    }
}
