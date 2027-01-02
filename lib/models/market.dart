import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import 'position.dart';
import 'quote.dart';

/// 10.0.2.2 is your computer as seen from the Android emulator.
/// On a real phone: flutter run --dart-define=SERVER_URL=http://192.168.x.x:3000
const serverUrl = String.fromEnvironment(
  'SERVER_URL',
  defaultValue: 'http://10.0.2.2:3000',
);

class AccountInfo {
  AccountInfo(Map j)
      : id = j['id'] as int,
        name = j['name'] as String,
        number = j['number'] as String,
        broker = j['broker'] as String? ?? 'Demo Broker',
        server = j['server'] as String? ?? 'Demo-Server',
        mode = j['mode'] as String? ?? 'Hedge',
        // The version makes the app load a changed image instead of its cached copy.
        imageUrl = (j['image'] as int? ?? 0) == 0
            ? null
            : '$serverUrl/account-images/${j['id']}?v=${j['image']}',
        balance = (j['balance'] as num).toDouble();
  final int id;
  final String name, number, broker, server, mode;
  final String? imageUrl;
  final double balance;
}

class Market extends ChangeNotifier {
  Market() {
    selected = quotes.first;
    _socket = io.io(
      serverUrl,
      io.OptionBuilder().setTransports(['websocket']).build(),
    );
    _socket.onConnect((_) {
      // Go back to the chosen account after a reconnect.
      if (accountId != null) _request('switch', {'accountId': accountId});
      notifyListeners();
    });
    _socket.onDisconnect((_) {
      for (final q in quotes) {
        q.live = false;
      }
      notifyListeners();
    });
    _socket.on('accounts', (data) {
      accounts = [for (final a in data as List) AccountInfo(a as Map)];
      notifyListeners();
    });
    _socket.on('quotes', (data) {
      for (final j in data as List) {
        _quote((j as Map)['symbol'] as String).apply(j);
      }
      notifyListeners();
    });
    _socket.on('state', (data) {
      final j = data as Map;
      accountId = j['accountId'] as int;
      balance = (j['balance'] as num).toDouble();
      open = _positions((j['positions'] as List?) ?? []);
      orders = _positions((j['orders'] as List?) ?? []);
      notifyListeners();
    });
    _socket.on('history', (data) {
      final j = data as Map;
      closed = _positions((j['items'] as List?) ?? []);
      summary = {
        for (final e in (j['summary'] as Map).entries)
          e.key as String: (e.value as num).toDouble(),
      };
      notifyListeners();
    });
  }

  late final io.Socket _socket;

  final quotes = [Quote('BTCUSD', 1, 2), Quote('XAUUSD', 100, 3)];
  List<Position> open = [], orders = [], closed = [];
  List<AccountInfo> accounts = [];
  Map<String, double> summary = {};
  int? accountId;
  late Quote selected;
  double lots = .01, balance = 0;

  bool get connected => _socket.connected;
  AccountInfo? get account =>
      accounts.where((a) => a.id == accountId).firstOrNull;
  double get floating => open.fold(0, (s, p) => s + p.profit);
  double get equity => balance + floating;
  double get margin =>
      open.fold(0, (s, p) => s + p.entry * p.lots * p.quote.contract / 500);

  Quote _quote(String symbol) {
    final s = symbol.replaceAll(RegExp(r'm$'), '');
    return quotes.firstWhere((q) => q.symbol == s || q.symbol == symbol,
        orElse: () => quotes.first);
  }

  List<Position> _positions(List list) => [
        for (final j in list)
          if (j is Map && j['symbol'] != null)
            Position(j, _quote(j['symbol'] as String)),
      ];

  /// Returns (data, error). Never queues while offline, so an old tap
  /// cannot turn into a trade after reconnecting.
  Future<(Object?, String?)> _request(String event, Map body) {
    if (!_socket.connected) return Future.value((null, 'offline'));
    final done = Completer<(Object?, String?)>();
    _socket.emitWithAck(event, body, ack: (res) {
      if (done.isCompleted) return;
      final r = res as Map;
      done.complete(
          r['ok'] == true ? (r['data'], null) : (null, r['error'] as String));
    });
    return done.future.timeout(
      const Duration(seconds: 8),
      onTimeout: () => (null, 'timed out'),
    );
  }

  void select(Quote q) {
    selected = q;
    notifyListeners();
  }

  void changeLots(double by) {
    lots = max(.01, lots + by);
    notifyListeners();
  }

  /// All of these return null on success, otherwise the reason.
  Future<String?> trade(bool buy,
          {String type = 'Market', double? price, double? sl, double? tp}) async =>
      (await _request('order', {
        'symbol': selected.symbol,
        'side': buy ? 'buy' : 'sell',
        'type': type,
        'lots': lots,
        'price': price,
        'sl': sl,
        'tp': tp,
      }))
          .$2;

  Future<String?> close(Position p) async =>
      (await _request('close', {'id': p.id})).$2;

  Future<String?> closeMany({bool losingOnly = false}) async =>
      (await _request('closeMany', {'losingOnly': losingOnly})).$2;

  Future<String?> cancel(Position p) async =>
      (await _request('cancel', {'id': p.id})).$2;

  Future<String?> switchAccount(int id) async {
    final error = (await _request('switch', {'accountId': id})).$2;
    return error;
  }

  /// Null when the server could not be reached.
  Future<List<Candle>?> fetchCandles(String symbol, int minutes) async {
    final (data, error) =
        await _request('candles', {'symbol': symbol, 'minutes': minutes});
    if (error != null) return null;
    double n(Object? v) => (v as num).toDouble();
    return [
      for (final c in data as List)
        Candle.ohlc(
          DateTime.fromMillisecondsSinceEpoch(((c as Map)['t'] as num).toInt() * 1000),
          n(c['o']),
          n(c['h']),
          n(c['l']),
          n(c['c']),
        ),
    ];
  }

  @override
  void dispose() {
    _socket.dispose();
    super.dispose();
  }
}