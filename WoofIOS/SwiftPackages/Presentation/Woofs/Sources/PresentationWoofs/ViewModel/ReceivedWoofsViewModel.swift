import Combine
import DI
import Models
import PresentationCommon
import UseCase
import Utils

@Factory
public final class ReceivedWoofsViewModel: StateDerivingViewModel<ReceivedWoofsViewModel.State, WoofError> {
    private let loadReceivedWoofsUseCase: LoadReceivedWoofsUseCase
    private let sendWoofUseCase: SendWoofUseCase
    private let loadStatus: CurrentValueSubject<LoadStatus, Never>

    init(
        loadReceivedWoofsUseCase: LoadReceivedWoofsUseCase,
        sendWoofUseCase: SendWoofUseCase,
        cellMapper: ReceivedWoofDomainToCellUIModelMapper,
        getReceivedWoofsUseCase: GetReceivedWoofsUseCase
    ) {
        let loadStatus = CurrentValueSubject<LoadStatus, Never>(.loading)
        self.loadReceivedWoofsUseCase = loadReceivedWoofsUseCase
        self.sendWoofUseCase = sendWoofUseCase
        self.loadStatus = loadStatus
        // The repository starts with an empty list, so the load status decides whether an empty list means empty or still loading.
        super.init(
            initialValue: .loading,
            source: Publishers.CombineLatest(loadStatus, getReceivedWoofsUseCase())
                .map { status, woofs in
                    switch status {
                    case .loading: State.loading
                    case .failed: State.error
                    case .loaded:
                        switch woofs.isEmpty {
                        case true: State.empty
                        case false: State.loaded(cells: woofs.map { cellMapper(woof: $0) })
                        }
                    }
                }
                .removeDuplicates()
                .eraseToAnyPublisher()
        )
    }

    public override func onFirstAppear() {
        load()
    }

    public func onRetryTap() {
        load()
    }

    public func onWoofBackTap(cell: ReceivedWoofCellUIModel) {
        sendWoofUseCase(dog: cell.domain.dog)
            .pss_sink { [weak self] result in
                guard let self else { return }
                switch result {
                case .success: break
                case .failure(let error): emitError(error)
                }
            }
            .store(in: &cancellables)
    }

    private func load() {
        loadStatus.send(.loading)
        loadReceivedWoofsUseCase()
            .pss_sink { [loadStatus] result in
                switch result {
                case .success: loadStatus.send(.loaded)
                case .failure: loadStatus.send(.failed)
                }
            }
            .store(in: &cancellables)
    }
}

extension ReceivedWoofsViewModel {
    public enum State: Equatable {
        case loading
        case empty
        case loaded(cells: [ReceivedWoofCellUIModel])
        case error
    }

    enum LoadStatus: Equatable {
        case loading
        case loaded
        case failed
    }
}
