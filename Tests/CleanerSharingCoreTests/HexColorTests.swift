import Testing
@testable import CleanerSharingCore

@Test func hexParsesAndFormatsAuraPurple() {
    let color = HexColor(hex: "#8A61FE")
    #expect(color == HexColor(red: 0x8A, green: 0x61, blue: 0xFE))
    #expect(color?.hex == "#8A61FE")
}

@Test func hexRoundTripsIncludingLeadingZeros() {
    for color in [HexColor(red: 0, green: 0, blue: 0), HexColor(red: 1, green: 2, blue: 3), HexColor(red: 255, green: 255, blue: 255)] {
        #expect(HexColor(hex: color.hex) == color)
    }
    #expect(HexColor(red: 1, green: 2, blue: 3).hex == "#010203")
}

@Test func hexAcceptsLowerCaseAndMissingHash() {
    #expect(HexColor(hex: "8a61fe") == HexColor(red: 0x8A, green: 0x61, blue: 0xFE))
}

@Test func hexRejectsInvalidInput() {
    for text in ["", "#", "#8A61F", "#8A61FEE", "#GG0000", "#+12345", "# 12345", "8A61FE ", "#８A61FE"] {
        #expect(HexColor(hex: text) == nil, "\(text)")
    }
}
