import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';

class WsService {
  static final WsService instance = WsService._();
  WsService._();

  WebSocketChannel? _ch;
  String? myId;
  void Function(Map<String, dynamic> msg)? onMessage;

  bool get connected => _ch != null;

  void connect({String url = "ws://localhost:8080"}) {
    if (_ch != null) return;
    _ch = WebSocketChannel.connect(Uri.parse(url));
    _ch!.stream.listen((event) {
      final data = jsonDecode(event as String) as Map<String, dynamic>;
      if (data["type"] == "welcome") {
        myId = data["playerId"] as String?;
      }
      onMessage?.call(data);
    }, onDone: () {
      _ch = null;
    }, onError: (e) {
      _ch = null;
    });
  }

  void send(Map<String, dynamic> msg) {
    final c = _ch;
    if (c == null) return;
    c.sink.add(jsonEncode(msg));
  }

  void disconnect() {
    _ch?.sink.close();
    _ch = null;
  }
}
