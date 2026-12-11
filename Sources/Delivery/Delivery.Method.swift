extension Delivery {
    public enum Method: Swift.String, Swift.Hashable, Swift.Sendable {
        case get = "GET"
        case post = "POST"
        case put = "PUT"
        case patch = "PATCH"
        case delete = "DELETE"
    }
}
