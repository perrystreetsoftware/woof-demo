import DI
import Models

@Factory
public final class ReceivedWoofDomainToCellUIModelMapper {
    public func callAsFunction(woof: ReceivedWoof) -> ReceivedWoofCellUIModel {
        ReceivedWoofCellUIModel(
            id: woof.dog.id,
            name: woof.dog.name,
            photoUrl: woof.dog.photoUrl,
            woofedAtMillis: woof.woofedAtMillis,
            woofedBack: woof.woofedBack,
            domain: woof
        )
    }
}
