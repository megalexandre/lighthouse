import 'dart:async';
import 'dart:io';

import '../core/log.dart';

typedef HostLookup = Future<List<InternetAddress>> Function(String host);

/// The server's addresses, kept between connections. dart:io keeps none:
/// every new connection asks the DNS again, and on a shaky network an
/// answer lost costs the resolver's 5 s timeout (two: a failed connection).
/// A browser keeps them; this is the same for the app.
///
/// An answer is used as is for [fresh]. After that the DNS is asked again,
/// but when it fails or takes longer than [patience] the last answer is
/// used: a server's address rarely changes, and when it did, the connection
/// to the old one fails and [expire] makes the next one wait for the DNS.
class DnsCache {
  DnsCache({
    HostLookup? lookup,
    this.fresh = const Duration(minutes: 5),
    this.patience = const Duration(seconds: 3),
    DateTime Function()? now,
  }) : _lookup = lookup ?? InternetAddress.lookup,
       _now = now ?? DateTime.now;

  final HostLookup _lookup;
  final DateTime Function() _now;
  final Duration fresh;
  final Duration patience;

  final _known = <String, _Answer>{};

  /// One lookup per host at a time: a screen opens many connections at once.
  final _asking = <String, Future<List<InternetAddress>>>{};

  /// [host]'s addresses (itself when it is one). Throws what the lookup
  /// threw when there is no earlier answer to fall back on.
  Future<List<InternetAddress>> resolve(String host) async {
    final literal = InternetAddress.tryParse(host);
    if (literal != null) return [literal];

    final known = _known[host];
    if (known != null &&
        !known.expired &&
        _now().difference(known.at) < fresh) {
      return known.addresses;
    }
    final asking = _asking[host] ??= _ask(host);
    if (known == null) return asking;
    try {
      return await asking.timeout(patience);
    } on Object catch (e) {
      log.info('dns', '$host: no answer ($e), using the last one');
      return known.addresses;
    }
  }

  /// A connection to [host]'s known addresses failed: ask the DNS before
  /// the next one (the last answer stays as a fallback).
  void expire(String host) => _known[host]?.expired = true;

  Future<List<InternetAddress>> _ask(String host) async {
    try {
      final found = await _lookup(host);
      if (found.isEmpty) {
        throw SocketException('no address for $host');
      }
      _known[host] = _Answer(found, _now());
      return found;
    } finally {
      unawaited(_asking.remove(host));
    }
  }
}

class _Answer {
  _Answer(this.addresses, this.at);

  final List<InternetAddress> addresses;
  final DateTime at;
  bool expired = false;
}

/// Connects to [uri]'s host through [dns], for
/// [HttpClient.connectionFactory]. That factory replaces dart:io's own
/// connect, TLS included: an https socket is secured here, for the host's
/// name (the certificate is checked against it, and it goes as SNI).
///
/// Returns at once: the lookup is part of the task, so the client's
/// connection timeout covers it, and a cancel (that timeout) stops it.
ConnectionTask<Socket> connectThrough(
  DnsCache dns,
  Uri uri, {
  SecurityContext? context,
}) {
  final secure = uri.scheme == 'https';
  final port = uri.hasPort ? uri.port : (secure ? 443 : 80);
  ConnectionTask<Socket>? current;
  var cancelled = false;

  Future<Socket> open() async {
    final addresses = await dns.resolve(uri.host);
    Object error = SocketException('could not connect to ${uri.host}');
    for (final address in addresses) {
      if (cancelled) break;
      Socket? socket;
      try {
        final task = current = await Socket.startConnect(address, port);
        socket = await task.socket;
        if (cancelled) {
          socket.destroy();
          break;
        }
        if (!secure) return socket;
        final secured = await SecureSocket.secure(
          socket,
          host: uri.host,
          context: context,
        );
        if (!cancelled) return secured;
        secured.destroy();
        break;
      } on Object catch (e) {
        socket?.destroy();
        // A refused certificate is not the address's fault: no other one
        // will do better.
        if (e is HandshakeException) rethrow;
        error = e;
      }
    }
    if (!cancelled) dns.expire(uri.host);
    throw error;
  }

  return ConnectionTask.fromSocket(open(), () {
    cancelled = true;
    current?.cancel();
  });
}
