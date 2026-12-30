import Combine
import DataSourceFakes
import Nimble
import PresentationWoofs
import Quick
import Repositories
import Swinject
import SwinjectAutoregistration
import TestUtils
import UtilsTestExtensions

final class ReceivedWoofsViewModelTest: QuickSpec {
    override class func spec() {
        var container: Container!
        var viewModel: ReceivedWoofsViewModel!
        var woofsRepository: WoofsRepository!
        var moderationRepository: ModerationRepository!
        var cancellables = Set<AnyCancellable>()

        func loadedCells() -> [ReceivedWoofCellUIModel] {
            guard case .loaded(let cells) = viewModel.state else {
                fail("Expected loaded state, got \(String(describing: viewModel.state))")
                return []
            }
            return cells
        }

        Given("I open the received woofs") {
            beforeEach {
                container = Container().injectForViewModelTests()
                TimeAdvancingFactory(container).withTestSchedulers()
                woofsRepository = container~>
                moderationRepository = container~>
                viewModel = container~>
            }

            Then("The received woofs are loading") {
                expect(viewModel.state) == .loading
            }

            When("Nobody has woofed at me") {
                justBeforeEach {
                    viewModel.onViewAppear()
                    TimeAdvancingFactory(container).tick()
                }

                Then("The received woofs are empty") {
                    expect(viewModel.state) == .empty
                }
            }

            When("Three dogs woofed at me and I already woofed back at one") {
                beforeEach {
                    WoofsDataSourceFactory(container)
                        .withReceivedWoof(dogId: 1, woofedAtMillis: 100)
                        .withReceivedWoof(dogId: 2, woofedAtMillis: 300, woofedBack: true)
                        .withReceivedWoof(dogId: 3, woofedAtMillis: 200)
                }

                justBeforeEach {
                    viewModel.onViewAppear()
                    TimeAdvancingFactory(container).tick()
                }

                Then("The newest woofs are shown first") {
                    expect(loadedCells().map(\.name)) == ["Dog 2", "Dog 3", "Dog 1"]
                    expect(loadedCells().map(\.woofedBack)) == [true, false, false]
                }

                And("I woof back at a dog") {
                    justBeforeEach {
                        viewModel.onWoofBackTap(cell: loadedCells()[1])
                        TimeAdvancingFactory(container).tick()
                    }

                    Then("The dog is marked as woofed back") {
                        expect(loadedCells().map(\.woofedBack)) == [true, true, false]
                    }
                }

                And("I woof back at a dog I already woofed back") {
                    justBeforeEach {
                        viewModel.onWoofBackTap(cell: loadedCells()[0])
                        TimeAdvancingFactory(container).tick()
                    }

                    Then("An already woofed error is emitted") {
                        expect(viewModel.error) == .alreadyWoofed
                    }
                }

                And("Woofing back fails") {
                    beforeEach {
                        WoofsDataSourceFactory(container).withSendWoofError()
                    }

                    justBeforeEach {
                        viewModel.onWoofBackTap(cell: loadedCells()[1])
                        TimeAdvancingFactory(container).tick()
                    }

                    Then("The dog stays not woofed back and an error is emitted") {
                        expect(loadedCells()[1].woofedBack) == false
                        expect(viewModel.error).toNot(beNil())
                    }
                }

                And("I block a dog") {
                    justBeforeEach {
                        let dog = woofsRepository.receivedWoofs.record().lastValue().first { $0.dog.id == 3 }!.dog
                        moderationRepository.addBlock(dog: dog).pss_sink { _ in }.store(in: &cancellables)
                        TimeAdvancingFactory(container).tick()
                    }

                    Then("The blocked dog disappears from the received woofs") {
                        expect(loadedCells().map(\.name)) == ["Dog 2", "Dog 1"]
                    }
                }

                And("A new dog woofs at me and I open the received woofs again") {
                    justBeforeEach {
                        WoofsDataSourceFactory(container).withReceivedWoof(dogId: 4, woofedAtMillis: 400)
                        viewModel.onViewAppear()
                        TimeAdvancingFactory(container).tick()
                    }

                    Then("The new woof is shown first") {
                        expect(loadedCells().map(\.name)) == ["Dog 4", "Dog 2", "Dog 3", "Dog 1"]
                    }
                }

                And("Refreshing fails while the woofs are shown") {
                    justBeforeEach {
                        WoofsDataSourceFactory(container).withReceivedWoofsError()
                        viewModel.onViewAppear()
                        TimeAdvancingFactory(container).tick()
                    }

                    Then("The woofs stay on screen and an error is emitted") {
                        expect(loadedCells().map(\.name)) == ["Dog 2", "Dog 3", "Dog 1"]
                        expect(viewModel.error) == .unavailable
                    }
                }
            }

            When("Only one dog woofed at me") {
                beforeEach {
                    WoofsDataSourceFactory(container).withReceivedWoof(dogId: 1, woofedAtMillis: 100)
                }

                justBeforeEach {
                    viewModel.onViewAppear()
                    TimeAdvancingFactory(container).tick()
                }

                And("I block that dog") {
                    justBeforeEach {
                        let dog = woofsRepository.receivedWoofs.record().lastValue().first!.dog
                        moderationRepository.addBlock(dog: dog).pss_sink { _ in }.store(in: &cancellables)
                        TimeAdvancingFactory(container).tick()
                    }

                    Then("The received woofs are empty") {
                        expect(viewModel.state) == .empty
                    }
                }
            }

            When("Loading the received woofs fails") {
                beforeEach {
                    WoofsDataSourceFactory(container)
                        .withReceivedWoof(dogId: 1, woofedAtMillis: 100)
                        .withReceivedWoofsError()
                }

                justBeforeEach {
                    viewModel.onViewAppear()
                    TimeAdvancingFactory(container).tick()
                }

                Then("The received woofs show an error") {
                    expect(viewModel.state) == .error
                }

                And("I retry after the problem is gone") {
                    Then("The received woofs go from the error, through loading, to the woofs") {
                        let recorder = viewModel.$state.record()
                        WoofsDataSourceFactory(container).withoutErrors()
                        viewModel.onRetryTap()
                        TimeAdvancingFactory(container).tick()

                        let states = try! recorder.availableElements.get()
                        expect(states) == [.error, .loading, .loaded(cells: loadedCells())]
                        expect(loadedCells().map(\.name)) == ["Dog 1"]
                    }
                }
            }
        }
    }
}
