import DTO
import DataSource
import Swinject
import SwinjectAutoregistration

public final class WoofsDataSourceFactory {
    private let dataSource: FakeWoofsDataSource

    public init(_ container: Container) {
        dataSource = container~>
    }

    @discardableResult
    public func withSendWoofError() -> Self {
        dataSource.sendWoofError = .unavailable("Could not send woof")
        return self
    }

    @discardableResult
    public func withReceivedWoof(dogId: Int, woofedAtMillis: Int64, woofedBack: Bool = false) -> Self {
        dataSource.receivedWoofs.append(
            ReceivedWoofDTO(
                dog: DogDTO(id: dogId, name: "Dog \(dogId)", photoUrl: "woof://dogs/golden_retriever_01.jpg"),
                woofedAtMillis: woofedAtMillis,
                woofedBack: woofedBack
            )
        )
        return self
    }

    @discardableResult
    public func withReceivedWoofsError() -> Self {
        dataSource.getReceivedWoofsError = .unavailable("Could not load received woofs")
        return self
    }

    @discardableResult
    public func withoutErrors() -> Self {
        dataSource.sendWoofError = nil
        dataSource.getReceivedWoofsError = nil
        return self
    }
}
