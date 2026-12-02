import 'dart:async';

import 'package:dartchess/dartchess.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lichess_mobile/src/model/analysis/analysis_controller.dart';
import 'package:lichess_mobile/src/model/common/chess.dart';
import 'package:lichess_mobile/src/model/common/id.dart';
import 'package:lichess_mobile/src/tab_navigation.dart';
import 'package:lichess_mobile/src/utils/l10n_context.dart';
import 'package:lichess_mobile/src/view/analysis/analysis_screen.dart';
import 'package:lichess_mobile/src/view/analysis/pgn_games_list_screen.dart';
import 'package:lichess_mobile/src/widgets/feedback.dart';
import 'package:logging/logging.dart';

final _logger = Logger('SharedPgn');

const _methods = MethodChannel('mobile.lichess.org/share');
const _events = EventChannel('mobile.lichess.org/share/events');

final sharedPgnServiceProvider = Provider<SharedPgnService>((ref) {
  final service = SharedPgnService(ref);
  ref.onDispose(() => service.dispose());
  return service;
});

class SharedPgnService(final Ref ref) {
  StreamSubscription<dynamic>? _subscription;

  Future<void> start() async {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final pgn = await _methods.invokeMethod<String>('getInitialPgn');
        if (pgn != null) _handlePgn(pgn);
      } catch (e, st) {
        _logger.severe('Error handling initial shared PGN:', e, st);
      }
    });

    _subscription = _events.receiveBroadcastStream().listen((event) {
      if (event is String) _handlePgn(event);
    }, onError: (Object e, StackTrace st) => _logger.severe('Error in shared PGN stream:', e, st));
  }

  void _handlePgn(String pgnText) {
    final context = ref.read(currentNavigatorKeyProvider).currentContext;
    if (context == null || !context.mounted) return;

    try {
      final games = PgnGame.parseMultiGameLazy(pgnText);

      if (games.isEmpty) {
        showSnackBar(context, context.l10n.invalidPgn, type: .error);
        return;
      }

      if (games.length == 1) {
        final game = games.first;
        final rule = Rule.fromPgn(game.headers['Variant']);

        Navigator.of(context, rootNavigator: true).push(
          AnalysisScreen.buildRoute(
            AnalysisOptions.pgn(
              id: const StringId('pgn_import_single_game'),
              orientation: .white,
              pgn: pgnText,
              isComputerAnalysisAllowed: true,
              initialMoveCursor: 1,
              variant: rule != null ? Variant.fromRule(rule) : .standard,
            ),
          ),
        );
      } else {
        Navigator.of(context, rootNavigator: true).push(PgnGamesListScreen.buildRoute(games.lock));
      }
    } catch (_) {
      showSnackBar(context, context.l10n.invalidPgn, type: .error);
    }
  }

  void dispose() {
    _subscription?.cancel();
  }
}
