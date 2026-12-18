import Combine
import DI
import Models
import Repositories

@Factory
public final class LoadReceivedWoofsUseCase {
    private let woofsRepository: WoofsRepository

    public func callAsFunction() -> AnyPublisher<Void, WoofError> {
        woofsRepository.loadReceivedWoofs()
    }
}
