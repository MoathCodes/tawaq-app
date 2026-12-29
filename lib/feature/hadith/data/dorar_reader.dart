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
  DorarWorker._(this._requests);

  /// Starts a worker that keeps what it downloads in [directory].
  static Future<DorarWorker> start(Directory directory) async {
    final ready = ReceivePort();
    await Isolate.spawn(
      _serve,
      (directory, ready.sendPort),
      errorsAreFatal: false,
      debugName: 'dorar',
    );
    return DorarWorker._(await ready.first as SendPort);
  }

  final SendPort _requests;

  @override
  Future<T> read<T>(DorarRequest<T> request) async {
    final reply = ReceivePort();
    _requests.send((request, reply.sendPort));
    return switch (await reply.first) {
      _Failure(:final error, :final stackTrace) => Error.throwWithStackTrace(
        error,
        stackTrace,
      ),
      final answer => answer as T,
    };
  }

  /// Closes the connection and the saved pages, then ends the isolate.
  void stop() => _requests.send(null);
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
  } on ArgumentError catch (error, stackTrace) {
    // Something in the answer cannot leave this isolate. Say so, or the page
    // would wait forever.
    reply.send(_Failure(StateError('$answer: $error'), stackTrace));
  }
}
