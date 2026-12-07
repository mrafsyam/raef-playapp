import 'dart:async';

import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import '../widgets/map_view.dart';
import 'round.dart';

/// Template "map": tap the named place on the map.
/// pack: {map: "maps/x.json", regions: {id: name}, markers: [ids]}
/// item: {target: id, label: name, hint?: Visual, say: name}
class MapGame extends StatefulWidget {
  const MapGame({super.key, required this.ctx});
  final RoundCtx ctx;
  @override
  State<MapGame> createState() => _MapGameState();
}

class _MapGameState extends State<MapGame> {
  MapData? landscape;
  MapData? portrait;
  String? flash;
  bool done = false;
  int mistakes = 0;
  Timer? _flashTimer;

  RoundCtx get ctx => widget.ctx;
  Map<String, dynamic> get raw => ctx.pack.raw;
  String get target => ctx.item['target'] as String;

  @override
  void initState() {
    super.initState();
    MapData.load(raw['map'] as String).then((d) {
      if (mounted) setState(() => landscape = d);
    });
    final p = raw['mapPortrait'] as String?;
    if (p != null) {
      MapData.load(p).then((d) {
        if (mounted) setState(() => portrait = d);
      });
    }
  }

  @override
  void dispose() {
    _flashTimer?.cancel();
    super.dispose();
  }

  void _tap(String id) {
    if (done) return;
    final name = (raw['regions'] as Map?)?[id];
    if (id == target) {
      setState(() => done = true);
      ctx.onDone(mistakes, said: ctx.speech(ctx.item['say'] ?? name));
    } else {
      mistakes++;
      _flashTimer?.cancel();
      setState(() => flash = id);
      _flashTimer = Timer(const Duration(milliseconds: 1200), () {
        if (mounted) setState(() => flash = null);
      });
      ctx.onWrong(said: name == null ? null : ctx.speech(name));
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth > c.maxHeight * 1.15;
        final d = (!wide && raw['mapPortrait'] != null) ? portrait : landscape;
        return _build(context, d, wide);
      },
    );
  }

  Widget _build(BuildContext context, MapData? d, bool wide) {
    final sc = uiScale(context);
    final colors = (raw['colors'] as Map?)?.cast<String, dynamic>() ?? const {};
    final hint = ctx.item['hint'] == null ? null : Visual.fromJson(ctx.item['hint']);
    final label = resolveText(ctx.item['label'], ctx.lang);
    final fills = <String, Color>{};
    if (d != null) {
      var i = 0;
      for (final id in d.regions.keys) {
        fills[id] = colors[id] != null ? hex(colors[id] as String) : Palette.tiles[i++ % Palette.tiles.length];
      }
      if (flash != null) fills[flash!] = Palette.red.withValues(alpha: 0.75);
      if (done) fills[target] = Palette.green;
    }
    final promptCard = CardBox(
      color: Palette.cream,
      child: LayoutBuilder(
        builder: (context, c) {
          final wide = c.maxWidth > c.maxHeight * 1.3;
          final children = <Widget>[
            if (hint != null) Expanded(flex: 3, child: Center(child: VisualView(hint))),
            if (label.isNotEmpty)
              Expanded(
                flex: 2,
                child: Center(
                  child: FittedBox(
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Text(label, style: txt(48 * sc)),
                    ),
                  ),
                ),
              ),
          ];
          return wide ? Row(children: children) : Column(children: children);
        },
      ),
    );
    final mapCard = CardBox(
      color: const Color(0xFFBEE7FF),
      padding: EdgeInsets.all(8 * sc),
      child: Center(
        child: d == null
            ? const CircularProgressIndicator()
            : RegionMap(
                data: d,
                fills: fills,
                markers: ((raw['markers'] as List?) ?? const []).cast<String>(),
                markerRadius: (raw['markerRadius'] as num?)?.toDouble() ?? 14,
                onTapRegion: _tap,
              ),
      ),
    );
    return Builder(
      builder: (context) {
        return wide
            ? Row(
                children: [
                  Expanded(flex: 2, child: promptCard),
                  SizedBox(width: 12 * sc),
                  Expanded(flex: 6, child: mapCard),
                ],
              )
            : Column(
                children: [
                  Expanded(flex: 2, child: promptCard),
                  SizedBox(height: 12 * sc),
                  Expanded(flex: 8, child: mapCard),
                ],
              );
      },
    );
  }
}
