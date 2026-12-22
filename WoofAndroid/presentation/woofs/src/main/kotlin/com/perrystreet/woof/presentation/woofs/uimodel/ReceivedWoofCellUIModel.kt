package com.perrystreet.woof.presentation.woofs.uimodel

import com.perrystreet.woof.models.woof.ReceivedWoof

data class ReceivedWoofCellUIModel(
    val id: Long,
    val name: String,
    val photoUrl: String,
    val woofedAtMillis: Long,
    val woofedBack: Boolean,
    internal val domain: ReceivedWoof,
)
