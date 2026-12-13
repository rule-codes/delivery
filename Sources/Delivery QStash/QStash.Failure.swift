public import Delivery
import IETF_RFC_9110
import IETF_RFC_9110_Additional_Status_Codes
public import QStash

extension QStash.Failure {
    public init(_ refusal: Delivery.Refusal) {
        self =
            switch refusal {
            case .notFound, .settled: .refused(QStash.Error(error: "message not found"), .notFound)
            case .unreadable(let text): .refused(QStash.Error(error: text), .badRequest)
            case .exhausted: .refused(QStash.Error(error: "the daily message limit is reached"), .tooManyRequests)
            case .unavailable: .refused(QStash.Error(error: "the service is not available"), .serviceUnavailable)
            }
    }
}
