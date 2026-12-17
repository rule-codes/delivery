import Delivery_Server_Release
import Release_Command

await Release.Server.Command.main(try .delivery, on: .deliveryProduction)
