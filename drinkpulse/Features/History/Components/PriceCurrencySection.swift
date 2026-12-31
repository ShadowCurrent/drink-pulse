import SwiftUI

struct PriceCurrencySection: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Binding var priceText: String
    @Binding var currencyCode: String
    var fieldIdentifier: String?
    @FocusState private var isFieldFocused: Bool

    private var selected: CurrencyOption { CurrencyCatalog.option(for: currencyCode) }

    var body: some View {
        Section {
            DPAdaptiveStack(spacing: 12) {
                priceField
                    .keyboardType(.decimalPad)
                    .focused($isFieldFocused)
                    .keyboardDismissButton($isFieldFocused)
                    .accessibilityIdentifier(fieldIdentifier ?? "", isEnabled: fieldIdentifier != nil)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    // Not while typing: replacing the text then loses digits typed meanwhile.
                    .onChange(of: isFieldFocused) { _, isFocused in
                        if !isFocused { priceText = DrinkPrice.withoutMinusSign(priceText) }
                    }

                if !dynamicTypeSize.isAccessibilitySize {
                    Divider()
                        .frame(height: 24)
                }

                Menu {
                    Picker(String(localized: "addDrink.currency"), selection: $currencyCode) {
                        ForEach(CurrencyCatalog.common) { option in
                            Text("\(option.code) · \(option.symbol)").tag(option.code)
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text("\(selected.code) · \(selected.symbol)")
                            .font(.body)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.caption2)
                            .foregroundStyle(Color.accentColor)
                    }
                    .fixedSize()
                }
                .tint(.primary)
                .accessibilityLabel(String(localized: "addDrink.currency"))
                .accessibilityValue(selected.code)
            }
        } header: {
            Text(String(localized: "addDrink.price")).foregroundStyle(Color.dpSecondaryText)
        }
    }

    /// At accessibility sizes the placeholder needs a second line, which a vertical-axis field shows only
    /// when the space is reserved. A typed price does not need it. Regular sizes keep the single-line field.
    @ViewBuilder
    private var priceField: some View {
        if dynamicTypeSize.isAccessibilitySize {
            TextField(String(localized: "addDrink.pricePlaceholder"), text: $priceText, axis: .vertical)
                .lineLimit(2, reservesSpace: priceText.isEmpty)
                // A vertical-axis field reports its placeholder only while it is empty.
                .accessibilityLabel(String(localized: "addDrink.pricePlaceholder"))
        } else {
            TextField(String(localized: "addDrink.pricePlaceholder"), text: $priceText)
        }
    }
}

#Preview("Accessibility 5") {
    @Previewable @State var price = ""
    @Previewable @State var code = "EUR"
    return Form {
        PriceCurrencySection(priceText: $price, currencyCode: $code)
    }
    .dynamicTypeSize(.accessibility5)
}

#Preview {
    @Previewable @State var price = "12.50"
    @Previewable @State var code = "EUR"
    return Form {
        PriceCurrencySection(priceText: $price, currencyCode: $code)
    }
}
