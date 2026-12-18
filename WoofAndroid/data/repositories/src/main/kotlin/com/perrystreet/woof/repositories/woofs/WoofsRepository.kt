package com.perrystreet.woof.repositories.woofs

import com.perrystreet.woof.datasource.woofs.IWoofsDataSource
import com.perrystreet.woof.models.dog.Dog
import com.perrystreet.woof.models.woof.ReceivedWoof
import com.perrystreet.woof.repositories.woofs.mapper.ReceivedWoofDTOToDomainMapper
import io.reactivex.rxjava3.core.Completable
import io.reactivex.rxjava3.core.Observable
import io.reactivex.rxjava3.disposables.CompositeDisposable
import io.reactivex.rxjava3.kotlin.plusAssign
import io.reactivex.rxjava3.subjects.BehaviorSubject
import org.koin.core.annotation.Single

@Single
class WoofsRepository(
    private val dataSource: IWoofsDataSource,
    private val receivedWoofMapper: ReceivedWoofDTOToDomainMapper,
) {
    private val disposables = CompositeDisposable()
    private val woofs: BehaviorSubject<Set<Long>> = BehaviorSubject.createDefault(emptySet())
    private val received: BehaviorSubject<List<ReceivedWoof>> = BehaviorSubject.createDefault(emptyList())

    val woofedDogIds: Observable<Set<Long>> = woofs

    // A woof sent from a profile marks the matching received woof as woofed back without reloading.
    val receivedWoofs: Observable<List<ReceivedWoof>> = Observable.combineLatest(received, woofs) { list, woofedIds ->
        list.map { woof -> woof.copy(woofedBack = woof.woofedBack || woof.dog.id in woofedIds) }
    }

    fun loadReceivedWoofs(): Completable =
        dataSource.getReceivedWoofs()
            .map { dtos -> dtos.map { receivedWoofMapper(it) } }
            .doOnSuccess { list ->
                // Woofs answered before this load must also count as sent, so profiles agree with the inbox.
                woofs.onNext(woofs.value!! + list.filter { it.woofedBack }.map { it.dog.id })
                received.onNext(list)
            }
            .ignoreElement()

    fun addWoof(dog: Dog): Completable {
        val stream = dataSource.sendWoof(dog.id)
            .doOnComplete { woofs.onNext(woofs.value!! + dog.id) }
            .cache()
        disposables += stream.subscribe({}, {})
        return stream
    }
}
