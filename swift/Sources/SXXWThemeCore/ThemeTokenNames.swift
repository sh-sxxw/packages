public extension SXXWColorToken {
    /// Exact source CSS spelling, including case and aliases.
    var cssName: String { SXXWTokenData.cssNames[rawValue]! }
}
