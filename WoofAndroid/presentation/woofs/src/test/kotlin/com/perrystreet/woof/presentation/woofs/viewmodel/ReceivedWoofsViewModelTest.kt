package com.perrystreet.woof.presentation.woofs.viewmodel

import com.perrystreet.woof.datasource.woofs.WoofsDataSourceFactory
import com.perrystreet.woof.models.errors.WoofException
import com.perrystreet.woof.presentation.woofs.spec.ViewModelBehaviorSpec
import com.perrystreet.woof.presentation.woofs.utils.UiObservableExtensions.test
import com.perrystreet.woof.presentation.woofs.viewmodel.ReceivedWoofsViewModel.State
import com.perrystreet.woof.repositories.moderation.ModerationRepository
import com.perrystreet.woof.repositories.woofs.WoofsRepository
import com.perrystreet.woof.testutils.rx.lastValue
import com.perrystreet.woof.testutils.scheduler.TimeAdvancingFactory
import io.kotest.matchers.types.shouldBeInstanceOf
import org.amshove.kluent.shouldBeEqualTo
import org.koin.test.inject

class ReceivedWoofsViewModelTest : ViewModelBehaviorSpec() {
    private val viewModel: ReceivedWoofsViewModel by inject()
    private val woofsRepository: WoofsRepository by inject()
    private val moderationRepository: ModerationRepository by inject()

    private fun loadedCells() =
        viewModel.state.test().lastValue().shouldBeInstanceOf<State.Loaded>().cells

    init {
        Given("I open the received woofs") {
            TimeAdvancingFactory().withTestSchedulers()

            Then("The received woofs are loading") {
                viewModel.state.test().lastValue() shouldBeEqualTo State.Loading
            }

            When("Nobody has woofed at me") {
                beforeEach {
                    viewModel.onViewAppear()
                    TimeAdvancingFactory().tick()
                }

                Then("The received woofs are empty") {
                    viewModel.state.test().lastValue() shouldBeEqualTo State.Empty
                }
            }

            When("Three dogs woofed at me and I already woofed back at one") {
                WoofsDataSourceFactory()
                    .withReceivedWoof(dogId = 1, woofedAtMillis = 100)
                    .withReceivedWoof(dogId = 2, woofedAtMillis = 300, woofedBack = true)
                    .withReceivedWoof(dogId = 3, woofedAtMillis = 200)

                beforeEach {
                    viewModel.onViewAppear()
                    TimeAdvancingFactory().tick()
                }

                Then("The newest woofs are shown first") {
                    loadedCells().map { it.name } shouldBeEqualTo listOf("Dog 2", "Dog 3", "Dog 1")
                    loadedCells().map { it.woofedBack } shouldBeEqualTo listOf(true, false, false)
                }

                And("I woof back at a dog") {
                    beforeEach {
                        viewModel.onWoofBackTap(loadedCells()[1])
                        TimeAdvancingFactory().tick()
                    }

                    Then("The dog is marked as woofed back") {
                        loadedCells().map { it.woofedBack } shouldBeEqualTo listOf(true, true, false)
                    }
                }

                And("I woof back at a dog I already woofed back") {
                    beforeEach {
                        viewModel.onWoofBackTap(loadedCells()[0])
                        TimeAdvancingFactory().tick()
                    }

                    Then("An already woofed error is emitted") {
                        viewModel.error.test().lastValue().get() shouldBeEqualTo WoofException.AlreadyWoofed
                    }
                }

                And("Woofing back fails") {
                    WoofsDataSourceFactory().withSendWoofError()

                    beforeEach {
                        viewModel.onWoofBackTap(loadedCells()[1])
                        TimeAdvancingFactory().tick()
                    }

                    Then("The dog stays not woofed back and an error is emitted") {
                        loadedCells()[1].woofedBack shouldBeEqualTo false
                        viewModel.error.test().lastValue().isPresent shouldBeEqualTo true
                    }
                }

                And("I block a dog") {
                    beforeEach {
                        val dog = woofsRepository.receivedWoofs.test().lastValue().first { it.dog.id == 3L }.dog
                        moderationRepository.addBlock(dog)
                        TimeAdvancingFactory().tick()
                    }

                    Then("The blocked dog disappears from the received woofs") {
                        loadedCells().map { it.name } shouldBeEqualTo listOf("Dog 2", "Dog 1")
                    }
                }

                And("A new dog woofs at me and I open the received woofs again") {
                    beforeEach {
                        WoofsDataSourceFactory().withReceivedWoof(dogId = 4, woofedAtMillis = 400)
                        viewModel.onViewAppear()
                        TimeAdvancingFactory().tick()
                    }

                    Then("The new woof is shown first") {
                        loadedCells().map { it.name } shouldBeEqualTo listOf("Dog 4", "Dog 2", "Dog 3", "Dog 1")
                    }
                }

                And("Refreshing fails while the woofs are shown") {
                    beforeEach {
                        WoofsDataSourceFactory().withReceivedWoofsError()
                        viewModel.onViewAppear()
                        TimeAdvancingFactory().tick()
                    }

                    Then("The woofs stay on screen and an error is emitted") {
                        loadedCells().map { it.name } shouldBeEqualTo listOf("Dog 2", "Dog 3", "Dog 1")
                        viewModel.error.test().lastValue().isPresent shouldBeEqualTo true
                    }
                }
            }

            When("Only one dog woofed at me") {
                WoofsDataSourceFactory().withReceivedWoof(dogId = 1, woofedAtMillis = 100)

                beforeEach {
                    viewModel.onViewAppear()
                    TimeAdvancingFactory().tick()
                }

                And("I block that dog") {
                    beforeEach {
                        val dog = woofsRepository.receivedWoofs.test().lastValue().first().dog
                        moderationRepository.addBlock(dog)
                        TimeAdvancingFactory().tick()
                    }

                    Then("The received woofs are empty") {
                        viewModel.state.test().lastValue() shouldBeEqualTo State.Empty
                    }
                }
            }

            When("Loading the received woofs fails") {
                WoofsDataSourceFactory()
                    .withReceivedWoof(dogId = 1, woofedAtMillis = 100)
                    .withReceivedWoofsError()

                beforeEach {
                    viewModel.onViewAppear()
                    TimeAdvancingFactory().tick()
                }

                Then("The received woofs show an error") {
                    viewModel.state.test().lastValue() shouldBeEqualTo State.Error
                }

                And("I retry after the problem is gone") {
                    Then("The received woofs go from the error, through loading, to the woofs") {
                        val states = viewModel.state.test()
                        WoofsDataSourceFactory().withoutErrors()
                        viewModel.onRetryTap()
                        TimeAdvancingFactory().tick()

                        states.values() shouldBeEqualTo listOf(State.Error, State.Loading, State.Loaded(cells = loadedCells()))
                        loadedCells().map { it.name } shouldBeEqualTo listOf("Dog 1")
                    }
                }
            }
        }
    }
}
