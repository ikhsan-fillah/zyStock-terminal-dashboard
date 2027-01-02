import '../broker/format_broker.dart' show teksNetLot;

/// Net lot bertanda dengan ▲ ▼ ◆, mis. "▲ +1.234 lot"; null menjadi "-".
String teksNetFlow(double? net) =>
    net == null ? teksNetLot(null) : '${teksNetLot(net)} lot';
