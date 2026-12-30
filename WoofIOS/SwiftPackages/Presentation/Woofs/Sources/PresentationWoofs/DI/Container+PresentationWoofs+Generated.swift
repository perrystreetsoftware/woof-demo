import Swinject
import SwinjectAutoregistration

public extension Container {
    func injectPresentationWoofsGenerated() -> Container {
        self.autoregister(ReceivedWoofDomainToCellUIModelMapper.self, initializer: ReceivedWoofDomainToCellUIModelMapper.init).inObjectScope(.transient)
        self.autoregister(ReceivedWoofsViewModel.self, initializer: ReceivedWoofsViewModel.init).inObjectScope(.transient)
        return self
    }
}
