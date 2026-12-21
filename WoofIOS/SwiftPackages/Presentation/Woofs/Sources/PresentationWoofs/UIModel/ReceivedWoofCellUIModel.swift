import Models

public struct ReceivedWoofCellUIModel: Hashable, Identifiable {
    public let id: Int
    public let name: String
    public let photoUrl: String
    public let woofedAtMillis: Int64
    public let woofedBack: Bool
    let domain: ReceivedWoof

    init(id: Int, name: String, photoUrl: String, woofedAtMillis: Int64, woofedBack: Bool, domain: ReceivedWoof) {
        self.id = id
        self.name = name
        self.photoUrl = photoUrl
        self.woofedAtMillis = woofedAtMillis
        self.woofedBack = woofedBack
        self.domain = domain
    }
}
