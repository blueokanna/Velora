import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/motion.dart';

enum PageTurnDirection { next, prev }

class PageTurnController extends ChangeNotifier {
  PageTurnController({required int initialPage}) : _page = initialPage;

  int _page;
  int get page => _page;

  void jumpTo(int page) {
    _page = page;
    notifyListeners();
  }
}

enum PageTurnEffectType { slide, cover, curl, fade, scroll }

class _TurnPresentation extends StatelessWidget {
  final Widget current;
  final Widget next;
  final PageTurnDirection direction;
  final PageTurnEffectType effect;
  final double progress;

  const _TurnPresentation({
    required this.current,
    required this.next,
    required this.direction,
    required this.effect,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final bounded = progress.clamp(0.0, 1.0).toDouble();
    return switch (effect) {
      PageTurnEffectType.fade => _buildFade(bounded),
      PageTurnEffectType.slide => _buildSlide(context, bounded),
      PageTurnEffectType.cover => _buildCover(context, bounded),
      PageTurnEffectType.scroll => _buildScroll(bounded),
      PageTurnEffectType.curl => _buildCurl(context, bounded),
    };
  }

  Widget _buildFade(double v) {
    return Stack(
      children: [
        current,
        Opacity(opacity: v, child: next),
      ],
    );
  }

  Widget _buildSlide(BuildContext context, double v) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final sign = direction == PageTurnDirection.next ? 1.0 : -1.0;
        return Stack(
          children: [
            Transform.translate(
              offset: Offset(-sign * v * width, 0),
              child: current,
            ),
            Transform.translate(
              offset: Offset(sign * (1 - v) * width, 0),
              child: next,
            ),
          ],
        );
      },
    );
  }

  Widget _buildCover(BuildContext context, double v) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final sign = direction == PageTurnDirection.next ? 1.0 : -1.0;
        final shadow = Theme.of(context).colorScheme.shadow;
        final edgeBegin = direction == PageTurnDirection.next
            ? Alignment.centerLeft
            : Alignment.centerRight;
        final edgeEnd = direction == PageTurnDirection.next
            ? Alignment.centerRight
            : Alignment.centerLeft;
        return Stack(
          children: [
            Transform.translate(
              offset: Offset(-sign * v * width * 0.08, 0),
              child: current,
            ),
            Transform.translate(
              offset: Offset(sign * (1 - v) * width, 0),
              child: Stack(
                children: [
                  next,
                  Positioned(
                    top: 0,
                    bottom: 0,
                    left: direction == PageTurnDirection.next ? 0 : null,
                    right: direction == PageTurnDirection.next ? null : 0,
                    width: 42,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: edgeBegin,
                            end: edgeEnd,
                            colors: [
                              shadow.withValues(alpha: 0.9 * v * (1 - v)),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildScroll(double v) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        final sign = direction == PageTurnDirection.next ? 1.0 : -1.0;
        return Stack(
          children: [
            Transform.translate(
              offset: Offset(0, -sign * v * height),
              child: current,
            ),
            Transform.translate(
              offset: Offset(0, sign * (1 - v) * height),
              child: next,
            ),
          ],
        );
      },
    );
  }

  Widget _buildCurl(BuildContext context, double v) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final sign = direction == PageTurnDirection.next ? 1.0 : -1.0;
        final width = constraints.maxWidth;
        final foldX = width * (sign > 0 ? 1 - v : v);
        final foldWidth = math.min(24 + width * v * 0.16, width * 0.24);
        return Stack(
          children: [
            next,
            Transform(
              alignment: sign > 0
                  ? Alignment.centerLeft
                  : Alignment.centerRight,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0015)
                ..rotateY(-sign * v * 0.88),
              child: ClipPath(
                clipper: _PageCurlClipper(
                  direction: direction,
                  foldX: foldX,
                  foldWidth: foldWidth * v,
                ),
                child: current,
              ),
            ),
            IgnorePointer(
              child: CustomPaint(
                size: Size(constraints.maxWidth, constraints.maxHeight),
                painter: _CurlShadowPainter(
                  progress: v,
                  direction: direction,
                  foldX: foldX,
                  foldWidth: foldWidth,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PageCurlClipper extends CustomClipper<Path> {
  final PageTurnDirection direction;
  final double foldX;
  final double foldWidth;

  _PageCurlClipper({
    required this.direction,
    required this.foldWidth,
    required this.foldX,
  });

  @override
  Path getClip(Size size) {
    final path = Path();
    final width = size.width;
    final height = size.height;
    final resolvedFoldX = foldX.clamp(0.0, width).toDouble();
    final sweep = foldWidth;
    if (direction == PageTurnDirection.next) {
      path.moveTo(0, 0);
      path.lineTo(resolvedFoldX, 0);
      path.cubicTo(
        math.max(0, resolvedFoldX - sweep * 0.14),
        height * 0.12,
        math.max(0, resolvedFoldX - sweep * 0.96),
        height * 0.36,
        math.max(0, resolvedFoldX - sweep * 0.82),
        height * 0.58,
      );
      path.cubicTo(
        math.max(0, resolvedFoldX - sweep * 0.56),
        height * 0.78,
        math.max(0, resolvedFoldX - sweep * 0.16),
        height * 0.92,
        resolvedFoldX,
        height,
      );
      path.lineTo(0, height);
      path.close();
    } else {
      path.moveTo(resolvedFoldX, 0);
      path.lineTo(width, 0);
      path.lineTo(width, height);
      path.lineTo(resolvedFoldX, height);
      path.cubicTo(
        math.min(width, resolvedFoldX + sweep * 0.16),
        height * 0.92,
        math.min(width, resolvedFoldX + sweep * 0.56),
        height * 0.78,
        math.min(width, resolvedFoldX + sweep * 0.82),
        height * 0.58,
      );
      path.cubicTo(
        math.min(width, resolvedFoldX + sweep * 0.96),
        height * 0.36,
        math.min(width, resolvedFoldX + sweep * 0.14),
        height * 0.12,
        resolvedFoldX,
        0,
      );
      path.close();
    }
    return path;
  }

  @override
  bool shouldReclip(_PageCurlClipper oldClipper) {
    return oldClipper.foldX != foldX ||
        oldClipper.foldWidth != foldWidth ||
        oldClipper.direction != direction;
  }
}

class _CurlShadowPainter extends CustomPainter {
  final double progress;
  final PageTurnDirection direction;
  final double foldX;
  final double foldWidth;

  _CurlShadowPainter({
    required this.progress,
    required this.direction,
    required this.foldX,
    required this.foldWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final height = size.height;
    final primaryWidth = foldWidth * 1.1;
    final primaryRect = Rect.fromLTWH(
      direction == PageTurnDirection.next
          ? foldX - primaryWidth
          : foldX - primaryWidth * 0.18,
      0,
      primaryWidth * 1.18,
      height,
    );
    final intensity = 4 * progress * (1 - progress);
    final shadowPaint = Paint()
      ..shader = LinearGradient(
        begin: direction == PageTurnDirection.next
            ? Alignment.centerRight
            : Alignment.centerLeft,
        end: direction == PageTurnDirection.next
            ? Alignment.centerLeft
            : Alignment.centerRight,
        colors: [
          Colors.black.withValues(alpha: 0.34 * intensity),
          Colors.black.withValues(alpha: 0.11 * intensity),
          Colors.transparent,
        ],
        stops: const [0, 0.42, 1],
      ).createShader(primaryRect);
    canvas.drawRect(primaryRect, shadowPaint);

    final highlightRect = Rect.fromLTWH(
      direction == PageTurnDirection.next ? foldX - 12 : foldX - 4,
      0,
      18,
      height,
    );
    final highlightPaint = Paint()
      ..shader = LinearGradient(
        begin: direction == PageTurnDirection.next
            ? Alignment.centerRight
            : Alignment.centerLeft,
        end: direction == PageTurnDirection.next
            ? Alignment.centerLeft
            : Alignment.centerRight,
        colors: [
          Colors.white.withValues(alpha: 0.1 * intensity),
          Colors.transparent,
        ],
      ).createShader(highlightRect);
    canvas.drawRect(highlightRect, highlightPaint);
  }

  @override
  bool shouldRepaint(_CurlShadowPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.direction != direction ||
        oldDelegate.foldX != foldX ||
        oldDelegate.foldWidth != foldWidth;
  }
}

class PageTurnView extends StatefulWidget {
  final int pageCount;
  final int initialPage;
  final IndexedWidgetBuilder pageBuilder;
  final PageTurnEffectType effect;
  final Object? contentRevision;
  final VoidCallback? onTapCenter;
  final ValueChanged<int>? onPageChanged;
  final VoidCallback? onReachStart;
  final VoidCallback? onReachEnd;

  const PageTurnView({
    super.key,
    required this.pageCount,
    required this.pageBuilder,
    this.initialPage = 0,
    this.effect = PageTurnEffectType.cover,
    this.contentRevision,
    this.onTapCenter,
    this.onPageChanged,
    this.onReachStart,
    this.onReachEnd,
  });

  @override
  State<PageTurnView> createState() => PageTurnViewState();
}

class PageTurnViewState extends State<PageTurnView>
    with SingleTickerProviderStateMixin {
  late final _progress = AnimationController(vsync: this);
  late int _current = widget.initialPage.clamp(
    0,
    math.max(0, widget.pageCount - 1),
  );
  int? _target;
  PageTurnDirection _dir = PageTurnDirection.next;
  double? _dragStartX;
  PageTurnDirection? _edgeDragDirection;
  Widget? _cachedTransitionCurrentPage;
  Widget? _cachedTransitionNextPage;
  int? _cachedTransitionCurrentIndex;
  int? _cachedTransitionNextIndex;

  int get debugCurrentPage => _current;
  bool get debugHasInteractivePreview =>
      _target != null && !_progress.isAnimating && _progress.value > 0;
  double get debugDragProgress => _progress.value;

  void _clearTransitionCache() {
    _cachedTransitionCurrentPage = null;
    _cachedTransitionNextPage = null;
    _cachedTransitionCurrentIndex = null;
    _cachedTransitionNextIndex = null;
  }

  void _settleTransitionCache({required bool commit, required int? target}) {
    if (commit &&
        target != null &&
        _cachedTransitionNextIndex == target &&
        _cachedTransitionNextPage != null) {
      _cachedTransitionCurrentPage = _cachedTransitionNextPage;
      _cachedTransitionCurrentIndex = target;
    }
    _cachedTransitionNextPage = null;
    _cachedTransitionNextIndex = null;
  }

  Widget _buildPage(BuildContext context, int index) {
    return KeyedSubtree(
      key: GlobalKey(debugLabel: 'reader-page-$index'),
      child: RepaintBoundary(child: widget.pageBuilder(context, index)),
    );
  }

  Widget _currentPageFor(BuildContext context) {
    if (_cachedTransitionCurrentPage == null ||
        _cachedTransitionCurrentIndex != _current) {
      _cachedTransitionCurrentPage = _buildPage(context, _current);
      _cachedTransitionCurrentIndex = _current;
    }
    return _cachedTransitionCurrentPage!;
  }

  Widget? _targetPageFor(BuildContext context) {
    final target = _target;
    if (target == null) {
      return null;
    }
    if (_cachedTransitionNextPage == null ||
        _cachedTransitionNextIndex != target) {
      _cachedTransitionNextPage = _buildPage(context, target);
      _cachedTransitionNextIndex = target;
    }
    return _cachedTransitionNextPage!;
  }

  void debugPreview(PageTurnDirection direction, double progress) {
    if (!_canTurn(direction)) return;
    setState(() {
      _dir = direction;
      _target = _targetPage(direction);
      _progress.value = progress.clamp(0.0, 1.0).toDouble();
      _dragStartX = null;
      _edgeDragDirection = null;
    });
  }

  void debugResolvePreview({required bool commit}) => _finishTurn(commit);

  void _finishTurn(bool commit) {
    final target = _target;
    setState(() {
      if (commit && target != null) {
        _current = target;
      }
      _resetTurn();
      _settleTransitionCache(commit: commit, target: target);
    });
    if (commit && target != null) {
      widget.onPageChanged?.call(_current);
    }
  }

  void _resetTurn() {
    _target = null;
    _dragStartX = null;
    _edgeDragDirection = null;
    _progress.value = 0;
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant PageTurnView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pageCount <= 0) {
      _current = 0;
      _resetTurn();
      _clearTransitionCache();
      return;
    }
    if (_current >= widget.pageCount) {
      _current = widget.pageCount - 1;
    }
    if (_target != null &&
        (_target! >= widget.pageCount || oldWidget.effect != widget.effect)) {
      _resetTurn();
    }
    if (oldWidget.contentRevision != widget.contentRevision ||
        oldWidget.pageCount != widget.pageCount) {
      _clearTransitionCache();
    }
  }

  bool _canTurn(PageTurnDirection direction) {
    if (widget.pageCount <= 0) return false;
    return switch (direction) {
      PageTurnDirection.next => _current < widget.pageCount - 1,
      PageTurnDirection.prev => _current > 0,
    };
  }

  int _targetPage(PageTurnDirection direction) {
    return switch (direction) {
      PageTurnDirection.next => _current + 1,
      PageTurnDirection.prev => _current - 1,
    };
  }

  void _notifyEdge(PageTurnDirection direction) {
    if (direction == PageTurnDirection.next) {
      widget.onReachEnd?.call();
    } else {
      widget.onReachStart?.call();
    }
  }

  void _beginAnimatedTurn(PageTurnDirection direction) {
    if (_target != null) return;
    if (!_canTurn(direction)) {
      _notifyEdge(direction);
      return;
    }
    setState(() {
      _dir = direction;
      _target = _targetPage(direction);
      _dragStartX = null;
      _edgeDragDirection = null;
    });
    _settle(commit: true);
  }

  void next() => _beginAnimatedTurn(PageTurnDirection.next);
  void prev() => _beginAnimatedTurn(PageTurnDirection.prev);

  void jumpTo(int page) {
    if (widget.pageCount <= 0) return;
    final target = page.clamp(0, widget.pageCount - 1);
    setState(() {
      _current = target;
      _resetTurn();
      _settleTransitionCache(commit: true, target: target);
    });
    widget.onPageChanged?.call(_current);
  }

  void _settle({required bool commit, double velocity = 0}) {
    final end = commit ? 1.0 : 0.0;
    final start = _progress.value;
    if (start == end || MediaQuery.disableAnimationsOf(context)) {
      _finishTurn(commit);
      return;
    }
    _progress
        .animateWith(M3Motion.pageSpring(start, end, velocity))
        .whenComplete(() => _finishTurn(commit));
  }

  void _updateDrag(double currentX, double width) {
    if (_progress.isAnimating || width <= 0) return;
    final startX = _dragStartX;
    if (startX == null) return;
    final deltaX = currentX - startX;
    if (_target == null) {
      if (deltaX.abs() < 12) return;
      final direction = deltaX < 0
          ? PageTurnDirection.next
          : PageTurnDirection.prev;
      if (!_canTurn(direction)) {
        _edgeDragDirection = direction;
        return;
      }
      setState(() {
        _dir = direction;
        _target = _targetPage(direction);
        _edgeDragDirection = null;
      });
    }
    final rawProgress = switch (_dir) {
      PageTurnDirection.next => (-deltaX / width).clamp(0.0, 1.0),
      PageTurnDirection.prev => (deltaX / width).clamp(0.0, 1.0),
    };
    _progress.value = rawProgress.toDouble();
  }

  bool _shouldCommit(double velocity) {
    final fastEnough = switch (_dir) {
      PageTurnDirection.next => velocity < -320,
      PageTurnDirection.prev => velocity > 320,
    };
    return fastEnough || _progress.value > 0.33;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.pageCount <= 0) {
      return const SizedBox.shrink();
    }

    final currentPage = _currentPageFor(context);
    final nextPage = _targetPageFor(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            if (details.localPosition.dx < width / 3) {
              prev();
            } else if (details.localPosition.dx > width * 2 / 3) {
              next();
            } else {
              widget.onTapCenter?.call();
            }
          },
          onHorizontalDragStart: (details) {
            if (_progress.isAnimating) return;
            _dragStartX = details.localPosition.dx;
            _edgeDragDirection = null;
          },
          onHorizontalDragUpdate: (details) {
            if (_dragStartX == null) return;
            _updateDrag(details.localPosition.dx, width);
          },
          onHorizontalDragEnd: (details) {
            if (_dragStartX == null) return;
            _dragStartX = null;
            final velocity = details.primaryVelocity ?? 0;
            if (_target == null) {
              final direction = _edgeDragDirection;
              _edgeDragDirection = null;
              if (direction != null && velocity.abs() > 120) {
                _notifyEdge(direction);
              }
              return;
            }
            _settle(
              commit: _shouldCommit(velocity),
              velocity:
                  (_dir == PageTurnDirection.next ? -velocity : velocity) /
                  width,
            );
          },
          onHorizontalDragCancel: () {
            if (_dragStartX == null) return;
            _dragStartX = null;
            _edgeDragDirection = null;
            if (_target != null) _settle(commit: false);
          },
          child: AnimatedBuilder(
            animation: _progress,
            builder: (context, child) {
              if (nextPage == null || MediaQuery.disableAnimationsOf(context)) {
                return currentPage;
              }
              return _TurnPresentation(
                current: currentPage,
                next: ExcludeSemantics(child: nextPage),
                direction: _dir,
                effect: widget.effect,
                progress: _progress.value,
              );
            },
          ),
        );
      },
    );
  }
}
