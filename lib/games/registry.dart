import 'package:flutter/widgets.dart';

import 'build_word_game.dart';
import 'map_game.dart';
import 'match_game.dart';
import 'pick_game.dart';
import 'pick_many_game.dart';
import 'round.dart';

/// Game templates by name. A content pack picks one with "template".
/// Adding a new kind of game = add a widget here; everything else is data.
final Map<String, Widget Function(RoundCtx ctx, Key key)> templates = {
  'pick': (ctx, key) => PickGame(key: key, ctx: ctx),
  'pick_many': (ctx, key) => PickManyGame(key: key, ctx: ctx),
  'build_word': (ctx, key) => BuildWordGame(key: key, ctx: ctx),
  'match': (ctx, key) => MatchGame(key: key, ctx: ctx),
  'map': (ctx, key) => MapGame(key: key, ctx: ctx),
};
