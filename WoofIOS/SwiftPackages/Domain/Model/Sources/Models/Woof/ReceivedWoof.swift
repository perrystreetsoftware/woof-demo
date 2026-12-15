import Foundation

public struct ReceivedWoof: Hashable {
    public let dog: Dog
    public let woofedAtMillis: Int64
    public let woofedBack: Bool

    public init(dog: Dog, woofedAtMillis: Int64, woofedBack: Bool) {
        self.dog = dog
        self.woofedAtMillis = woofedAtMillis
        self.woofedBack = woofedBack
    }
}
