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
    private let getReceivedWoofsUseCase: GetReceivedWoofsUseCase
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
        self.getReceivedWoofsUseCase = getReceivedWoofsUseCase
        self.loadStatus = loadStatus
        
        super.init(
            initialValue: .loading,
            source: Publishers.CombineLatest(loadStatus, getReceivedWoofsUseCase())
                .map { status, woofs in
                    switch (woofs.isEmpty, status) {
                    case (false, _): State.loaded(cells: woofs.map { cellMapper(woof: $0) })
                    case (true, .loading): State.loading
                    case (true, .failed): State.error
                    case (true, .loaded): State.empty
                    }
                }
                .removeDuplicates()
                .eraseToAnyPublisher()
        )
    }

    public override func onEveryAppear() {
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
            .pss_sink { [weak self] result in
                guard let self else { return }
                switch result {
                case .success: loadStatus.send(.loaded)
                case .failure(let error): onLoadError(error)
                }
            }
            .store(in: &cancellables)
    }

    private func onLoadError(_ error: WoofError) {
        getReceivedWoofsUseCase()
            .first()
            .pss_sink { [weak self] result in
                guard let self, case .success(let woofs) = result else { return }
                switch woofs.isEmpty {
                case true: loadStatus.send(.failed)
                case false:
                    loadStatus.send(.loaded)
                    emitError(error)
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
