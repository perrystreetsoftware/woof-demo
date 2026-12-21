package com.perrystreet.woof.usecase.woofs

import com.perrystreet.woof.models.woof.ReceivedWoof
import com.perrystreet.woof.repositories.moderation.ModerationRepository
import com.perrystreet.woof.repositories.woofs.WoofsRepository
import io.reactivex.rxjava3.core.Observable
import org.koin.core.annotation.Factory

@Factory
class GetReceivedWoofsUseCase(
    private val woofsRepository: WoofsRepository,
    private val moderationRepository: ModerationRepository,
) {
    operator fun invoke(): Observable<List<ReceivedWoof>> =
        Observable.combineLatest(
            woofsRepository.receivedWoofs,
            moderationRepository.blockedDogIds,
        ) { woofs, blockedIds ->
            woofs
                .filterNot { it.dog.id in blockedIds }
                .sortedByDescending { it.woofedAtMillis }
        }.distinctUntilChanged()
}
