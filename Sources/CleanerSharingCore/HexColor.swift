/// An 8-bit sRGB colour and its "#RRGGBB" text form.
public struct HexColor: Equatable, Sendable {
    public var red: UInt8
    public var green: UInt8
    public var blue: UInt8

    public init(red: UInt8, green: UInt8, blue: UInt8) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    /// "#RRGGBB" or "RRGGBB", any case. Anything else is nil.
    public init?(hex: String) {
        let digits = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        guard digits.count == 6, digits.allSatisfy({ $0.isASCII && $0.isHexDigit }), let value = UInt32(digits, radix: 16) else { return nil }
        self.init(red: UInt8(value >> 16), green: UInt8((value >> 8) & 0xFF), blue: UInt8(value & 0xFF))
    }

    /// "#RRGGBB", upper case.
    public var hex: String {
        // The extra high bit keeps the leading zeros.
        "#" + String(0x1000000 | UInt32(red) << 16 | UInt32(green) << 8 | UInt32(blue), radix: 16, uppercase: true).dropFirst()
    }
}
