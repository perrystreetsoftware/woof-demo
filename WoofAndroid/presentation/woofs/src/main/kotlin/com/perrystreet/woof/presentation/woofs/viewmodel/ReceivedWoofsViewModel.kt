package com.perrystreet.woof.presentation.woofs.viewmodel

import com.perrystreet.woof.presentation.common.rx.UiObservable
import com.perrystreet.woof.presentation.common.rx.UiObservable.Companion.asUiObservable
import com.perrystreet.woof.presentation.common.viewmodel.StateDerivingViewModel
import com.perrystreet.woof.presentation.woofs.mapper.ReceivedWoofDomainToCellUIModelMapper
import com.perrystreet.woof.presentation.woofs.uimodel.ReceivedWoofCellUIModel
import com.perrystreet.woof.usecase.woofs.GetReceivedWoofsUseCase
import com.perrystreet.woof.usecase.woofs.LoadReceivedWoofsUseCase
import com.perrystreet.woof.usecase.woofs.SendWoofUseCase
import io.reactivex.rxjava3.core.Observable
import io.reactivex.rxjava3.kotlin.plusAssign
import io.reactivex.rxjava3.subjects.BehaviorSubject
import org.koin.android.annotation.KoinViewModel
import java.util.Optional

@KoinViewModel
class ReceivedWoofsViewModel(
    private val loadReceivedWoofsUseCase: LoadReceivedWoofsUseCase,
    private val sendWoofUseCase: SendWoofUseCase,
    private val cellMapper: ReceivedWoofDomainToCellUIModelMapper,
    private val getReceivedWoofsUseCase: GetReceivedWoofsUseCase,
) : StateDerivingViewModel<ReceivedWoofsViewModel.State>() {

    sealed class State {
        data object Loading : State()

        data object Empty : State()

        data class Loaded(val cells: List<ReceivedWoofCellUIModel>) : State()

        data object Error : State()
    }

    private enum class LoadStatus { Loading, Loaded, Failed }

    private val loadStatus: BehaviorSubject<LoadStatus> = BehaviorSubject.createDefault(LoadStatus.Loading)

    // Woofs on screen always win, so Loading and Error only replace an empty list.
    override val state: UiObservable<State> = Observable.combineLatest(
        loadStatus,
        getReceivedWoofsUseCase(),
    ) { status, woofs ->
        when {
            woofs.isNotEmpty() -> State.Loaded(cells = woofs.map { cellMapper(it) })
            status == LoadStatus.Loading -> State.Loading
            status == LoadStatus.Failed -> State.Error
            else -> State.Empty
        }
    }.distinctUntilChanged().asUiObservable(State.Loading)

    override fun onEveryAppear() {
        load()
    }

    fun onRetryTap() {
        load()
    }

    fun onWoofBackTap(cell: ReceivedWoofCellUIModel) {
        disposables += sendWoofUseCase(cell.domain.dog).subscribe(
            {},
            { error -> mutableError.onNext(Optional.of(error)) },
        )
    }

    private fun load() {
        loadStatus.onNext(LoadStatus.Loading)
        disposables += loadReceivedWoofsUseCase().subscribe(
            { loadStatus.onNext(LoadStatus.Loaded) },
            { error -> onLoadError(error) },
        )
    }

    // A failed refresh keeps the woofs already on screen and reports the error as a toast.
    private fun onLoadError(error: Throwable) {
        disposables += getReceivedWoofsUseCase().firstOrError().subscribe { woofs ->
            when (woofs.isEmpty()) {
                true -> loadStatus.onNext(LoadStatus.Failed)
                false -> {
                    loadStatus.onNext(LoadStatus.Loaded)
                    mutableError.onNext(Optional.of(error))
                }
            }
        }
    }
}
