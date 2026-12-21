import DI
import DTO
import Models

@Factory
public final class ReceivedWoofDTOToDomainMapper {
    private let dogMapper: DogDTOToDomainMapper

    public func callAsFunction(_ dto: ReceivedWoofDTO) -> ReceivedWoof {
        ReceivedWoof(
            dog: dogMapper(dto.dog),
            woofedAtMillis: dto.woofedAtMillis,
            woofedBack: dto.woofedBack
        )
    }
}
