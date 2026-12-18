package com.perrystreet.woof.models.woof

import com.perrystreet.woof.models.dog.Dog

data class ReceivedWoof(
    val dog: Dog,
    val woofedAtMillis: Long,
    val woofedBack: Boolean,
)
