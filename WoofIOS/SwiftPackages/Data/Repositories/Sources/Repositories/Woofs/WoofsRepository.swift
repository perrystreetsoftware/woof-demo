import Combine
import DI
import DataSource
import Models
import Utils

@Single
public final class WoofsRepository {
    private let dataSource: WoofsDataSourceImplementing
    private let receivedWoofMapper: ReceivedWoofDTOToDomainMapper

    private let woofs = CurrentValueSubject<Set<Int>, Never>([])
    private let received = CurrentValueSubject<[ReceivedWoof], Never>([])
    private var cancellables = Set<AnyCancellable>()

    public var woofedDogIds: AnyPublisher<Set<Int>, Never> {
        woofs.eraseToAnyPublisher()
    }

    // A woof sent from a profile marks the matching received woof as woofed back without reloading.
    public var receivedWoofs: AnyPublisher<[ReceivedWoof], Never> {
        Publishers.CombineLatest(received, woofs)
            .map { list, woofedIds in
                list.map { woof in
                    ReceivedWoof(
                        dog: woof.dog,
                        woofedAtMillis: woof.woofedAtMillis,
                        woofedBack: woof.woofedBack || woofedIds.contains(woof.dog.id)
                    )
                }
            }
            .eraseToAnyPublisher()
    }

    public func loadReceivedWoofs() -> AnyPublisher<Void, WoofError> {
        dataSource.getReceivedWoofs()
            .map { [receivedWoofMapper] dtos in dtos.map { receivedWoofMapper($0) } }
            .mapError { _ in WoofError.unavailable }
            .handleEvents(receiveOutput: { [received, woofs] list in
                woofs.send(woofs.value.union(list.filter(\.woofedBack).map(\.dog.id)))
                received.send(list)
            })
            .map { _ in () }
            .eraseToAnyPublisher()
    }

    public func addWoof(dog: Dog) -> AnyPublisher<Void, WoofError> {
        let publisher = dataSource.sendWoof(dogId: dog.id)
            .mapError { _ in WoofError.unavailable }
            .handleEvents(
                receiveSubscription: { [woofs] _ in
                    woofs.send(woofs.value.union([dog.id]))
                },
                receiveCompletion: { [woofs] completion in
                    if case .failure = completion {
                        woofs.send(woofs.value.subtracting([dog.id]))
                    }
                }
            )
            .share()

        publisher.pss_sink { _ in }.store(in: &cancellables)

        return publisher.eraseToAnyPublisher()
    }
}
