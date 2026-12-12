public import Release_Server

extension Release.Server.Check {
    public static let delivery = Release.Server.Check(
        database: "delivery",
        variable: "DELIVERY_DATABASE_URI",
        environment: ["DELIVERY_ACCOUNTS_SECRET": "only-for-the-check-of-the-image"],
        requests: [
            .init(path: "/v2/keys", status: 401),
            .init(path: "/accounts/check/usage?from=0&to=1", status: 401),
            .init(
                path: "/accounts/check/usage?from=0&to=1",
                headers: ["Authorization": "Bearer only-for-the-check-of-the-image"]
            ),
            .init(path: "/", status: 404),
        ]
    )
}
