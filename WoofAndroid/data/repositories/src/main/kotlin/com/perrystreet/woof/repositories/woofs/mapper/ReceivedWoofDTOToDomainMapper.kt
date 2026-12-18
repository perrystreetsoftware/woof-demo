package com.perrystreet.woof.repositories.woofs.mapper

import com.perrystreet.woof.dto.woof.ReceivedWoofDTO
import com.perrystreet.woof.models.woof.ReceivedWoof
import com.perrystreet.woof.repositories.dogs.mapper.DogDTOToDomainMapper
import org.koin.core.annotation.Factory

@Factory
class ReceivedWoofDTOToDomainMapper(
    private val dogMapper: DogDTOToDomainMapper,
) {
    operator fun invoke(dto: ReceivedWoofDTO): ReceivedWoof = ReceivedWoof(
        dog = dogMapper(dto.dog),
        woofedAtMillis = dto.woofedAtMillis,
        woofedBack = dto.woofedBack,
    )
}
