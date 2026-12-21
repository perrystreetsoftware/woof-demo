import Combine
import DI
import Models
import Repositories

@Factory
public final class GetReceivedWoofsUseCase {
    private let woofsRepository: WoofsRepository
    private let moderationRepository: ModerationRepository

    public func callAsFunction() -> AnyPublisher<[ReceivedWoof], Never> {
        Publishers.CombineLatest(
            woofsRepository.receivedWoofs,
            moderationRepository.blockedDogIds
        )
        .map { woofs, blockedIds in
            woofs
                .filter { !blockedIds.contains($0.dog.id) }
                .sorted { $0.woofedAtMillis > $1.woofedAtMillis }
        }
        .removeDuplicates()
        .eraseToAnyPublisher()
    }
}
