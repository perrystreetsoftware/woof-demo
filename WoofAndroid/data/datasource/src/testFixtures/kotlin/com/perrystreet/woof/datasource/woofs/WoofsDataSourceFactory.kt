package com.perrystreet.woof.datasource.woofs

import com.perrystreet.woof.dto.dog.DogDTO
import com.perrystreet.woof.dto.woof.ReceivedWoofDTO
import org.koin.test.KoinTest
import org.koin.test.inject

class WoofsDataSourceFactory : KoinTest {
    private val dataSource: FakeWoofsDataSource by inject()

    fun withSendWoofError() = apply {
        dataSource.sendWoofError = IllegalStateException("Could not send woof")
    }

    fun withReceivedWoof(dogId: Long, woofedAtMillis: Long, woofedBack: Boolean = false) = apply {
        dataSource.receivedWoofs += ReceivedWoofDTO(
            dog = DogDTO(id = dogId, name = "Dog $dogId", photoUrl = "file:///android_asset/dogs/golden_retriever_01.jpg"),
            woofedAtMillis = woofedAtMillis,
            woofedBack = woofedBack,
        )
    }

    fun withReceivedWoofsError() = apply {
        dataSource.getReceivedWoofsError = IllegalStateException("Could not load received woofs")
    }

    fun withoutErrors() = apply {
        dataSource.sendWoofError = null
        dataSource.getReceivedWoofsError = null
    }
}
