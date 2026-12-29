import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:dorar_hadith_flutter/dorar_hadith_flutter.dart';

/// A question for Dorar. It travels to another isolate, so it may only hold
/// plain values such as an id or search words, never a provider or a widget.
typedef DorarRequest<T> = Future<T> Function(DorarClient dorar);

/// Answers questions from Dorar's website.
abstract interface class DorarReader {
  Future<T> read<T>(DorarRequest<T> request);
}

/// Answers with [client] on the isolate that asks.
class DirectDorarReader implements DorarReader {
  const DirectDorarReader(this.client);

  final DorarClient client;

  @override
  Future<T> read<T>(DorarRequest<T> request) => request(client);
}

/// Answers on an isolate of its own.
///
/// Dorar answers with web pages of up to 1.4 MB. Reading one takes up to half a
/// second, which froze the window when it happened where the app is drawn.
class DorarWorker implements DorarReader {
  /// Creates a worker that keeps what it downloads in [directory].
  DorarWorker(this.directory, {this.rest = const Duration(minutes: 1)});

  final Directory directory;

  /// How long the isolate waits for another question. Ending it gives back the
  /// memory of the pages it read. The next question starts it again.
  final Duration rest;

  Future<SendPort>? _isolate;
  Timer? _ending;
  int _unanswered = 0;

  @override
  Future<T> read<T>(DorarRequest<T> request) async {
    _ending?.cancel();
    _unanswered++;
    final reply = ReceivePort();
    try {
      final requests = await (_isolate ??= _start());
      requests.send((request, reply.sendPort));
      return switch (await reply.first) {
        _Failure(:final error, :final stackTrace) => Error.throwWithStackTrace(
          error,
          stackTrace,
        ),
        final answer => answer as T,
      };
    } finally {
      reply.close();
      if (--_unanswered == 0) _ending = Timer(rest, stop);
    }
  }

  Future<SendPort> _start() async {
    final ready = ReceivePort();
    try {
      await Isolate.spawn(
        _serve,
        (directory, ready.sendPort),
        errorsAreFatal: false,
        debugName: 'dorar',
      );
      return await ready.first as SendPort;
    } on Object {
      ready.close();
      _isolate = null;
      rethrow;
    }
  }

  /// Closes the connection and the saved pages, then ends the isolate.
  void stop() {
    _ending?.cancel();
    final isolate = _isolate;
    _isolate = null;
    isolate?.then((requests) => requests.send(null)).ignore();
  }
}

class _Failure {
  const _Failure(this.error, this.stackTrace);

  final Object error;
  final StackTrace stackTrace;
}

void _serve((Directory, SendPort) start) {
  final (directory, ready) = start;
  CacheDatabase.configureConnection(
    createFlutterCacheConnectionFactory(targetDirectory: directory),
  );
  final dorar = DorarClient();
  final requests = ReceivePort();
  ready.send(requests.sendPort);
  requests.listen((message) {
    if (message case (
      final DorarRequest<Object?> request,
      final SendPort reply,
    )) {
      unawaited(_answer(dorar, request, reply));
    } else {
      requests.close();
      unawaited(dorar.dispose());
    }
  });
}

Future<void> _answer(
  DorarClient dorar,
  DorarRequest<Object?> request,
  SendPort reply,
) async {
  Object? answer;
  try {
    answer = await request(dorar);
  } on Object catch (error, stackTrace) {
    answer = _Failure(error, stackTrace);
  }
  try {
    reply.send(answer);
    // An answer that cannot be sent is reported as an ArgumentError.
    // ignore: avoid_catching_errors
  } on ArgumentError catch (error, stackTrace) {
    // Something in the answer cannot leave this isolate. Say so, or the page
    // would wait forever.
    reply.send(_Failure(StateError('$answer: $error'), stackTrace));
  }
}
