package com.perrystreet.woof.usecase.woofs

import com.perrystreet.woof.repositories.woofs.WoofsRepository
import io.reactivex.rxjava3.core.Completable
import org.koin.core.annotation.Factory

@Factory
class LoadReceivedWoofsUseCase(
    private val woofsRepository: WoofsRepository,
) {
    operator fun invoke(): Completable = woofsRepository.loadReceivedWoofs()
}
