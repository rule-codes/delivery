import Byte
public import Delivery
import IETF_RFC_4648
import Kernel_Core
import Random

extension Delivery.Server {
    public enum Secret {}
}

extension Delivery.Server.Secret {
    public static func text() throws(Delivery.Refusal) -> Swift.String {
        try text(bytes: 32)
    }

    static func text(bytes count: Swift.Int) throws(Delivery.Refusal) -> Swift.String {
        var bytes = [Swift.UInt8](repeating: 0, count: count)
        do throws(Random.Error) {
            var span = bytes.mutableSpan
            var raw = span.mutableBytes
            try Random.fill(&raw)
        } catch {
            throw .unavailable
        }
        return bytes.map(Byte.init(_:)).base64URL()
    }

    public static func name() throws(Delivery.Refusal) -> Delivery.Message.ID {
        Delivery.Message.ID("msg_" + (try text(bytes: 18)))
    }
}
