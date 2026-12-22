package com.perrystreet.woof.presentation.woofs.mapper

import com.perrystreet.woof.models.woof.ReceivedWoof
import com.perrystreet.woof.presentation.woofs.uimodel.ReceivedWoofCellUIModel
import org.koin.core.annotation.Factory

@Factory
class ReceivedWoofDomainToCellUIModelMapper {
    operator fun invoke(woof: ReceivedWoof): ReceivedWoofCellUIModel = ReceivedWoofCellUIModel(
        id = woof.dog.id,
        name = woof.dog.name,
        photoUrl = woof.dog.photoUrl,
        woofedAtMillis = woof.woofedAtMillis,
        woofedBack = woof.woofedBack,
        domain = woof,
    )
}
