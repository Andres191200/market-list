import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// Slides [child] from where it was to where it is whenever its parent lays
/// it out somewhere else, instead of letting it jump there.
///
/// Meant for the keyed children of a [SlideOnMoveColumn]: when the children
/// are reordered, every child whose position changed slides to its new one.
/// A child that just appeared shows straight away at its position. The move
/// is detected from the child's offset within its parent, so scrolling an
/// ancestor doesn't count as a move. Children should paint an opaque
/// background, or a sliding child draws over the ones it passes.
class SlideOnMove extends StatefulWidget {
  const SlideOnMove({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 300),
    this.curve = Curves.easeInOut,
  });

  final Widget child;

  /// How long a slide takes.
  final Duration duration;

  /// How a slide eases from the old position to the new one.
  final Curve curve;

  @override
  State<SlideOnMove> createState() => _SlideOnMoveState();
}

class _SlideOnMoveState extends State<SlideOnMove>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
    value: 1,
  );
  late final _progress = CurvedAnimation(
    parent: _controller,
    curve: widget.curve,
  );

  @override
  void didUpdateWidget(SlideOnMove oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.duration = widget.duration;
    _progress.curve = widget.curve;
  }

  @override
  void dispose() {
    _progress.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _slide() {
    if (mounted) _controller.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return _SlideOnMoveBox(
      progress: _progress,
      onMoved: _slide,
      child: widget.child,
    );
  }
}

class _SlideOnMoveBox extends SingleChildRenderObjectWidget {
  const _SlideOnMoveBox({
    required this.progress,
    required this.onMoved,
    super.child,
  });

  final Animation<double> progress;
  final VoidCallback onMoved;

  @override
  _RenderSlideOnMove createRenderObject(BuildContext context) =>
      _RenderSlideOnMove(progress: progress, onMoved: onMoved);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSlideOnMove renderObject,
  ) {
    renderObject
      ..progress = progress
      ..onMoved = onMoved;
  }
}

/// Paints its child shifted from where its parent laid it out, by an offset
/// that shrinks to zero as [progress] runs from 0 to 1.
///
/// The move is noticed while painting, the first moment the new position is
/// known, so the frame that moves the child already paints it at its old
/// position. Restarting [progress] has to wait until after that frame (see
/// [onMoved]); meanwhile the full offset is painted.
class _RenderSlideOnMove extends RenderProxyBox {
  _RenderSlideOnMove({required this._progress, required this.onMoved});

  Animation<double> get progress => _progress;
  Animation<double> _progress;
  set progress(Animation<double> value) {
    if (value == _progress) return;
    if (attached) _progress.removeListener(markNeedsPaint);
    _progress = value;
    if (attached) _progress.addListener(markNeedsPaint);
    markNeedsPaint();
  }

  /// Restarts [progress] from 0; called after the frame in which the child
  /// moved.
  VoidCallback onMoved;

  /// Where the parent last laid the child out.
  Offset? _lastPosition;

  /// How far from its laid-out position the child is when a slide starts.
  Offset _slideStart = Offset.zero;

  /// Whether a move was noticed and [progress] hasn't been restarted yet.
  bool _restartPending = false;

  /// How far from its laid-out position the child is painted right now.
  Offset get _shift =>
      _restartPending ? _slideStart : _slideStart * (1 - _progress.value);

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _progress.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _progress.removeListener(markNeedsPaint);
    super.detach();
  }

  /// How far from its laid-out position the child is painted right now; 0
  /// when it isn't sliding.
  double get _slideDistance => _shift.distance;

  @override
  void paint(PaintingContext context, Offset offset) {
    _noticeMove();
    super.paint(context, offset + _shift);
  }

  /// Starts a slide when the parent laid the child out somewhere else since
  /// the last paint, starting from wherever the child is painted now. Does
  /// nothing when called again for the same layout.
  void _noticeMove() {
    final parentData = this.parentData;
    if (parentData is! BoxParentData) return;
    final position = parentData.offset;
    final lastPosition = _lastPosition;
    _lastPosition = position;
    if (lastPosition == null || lastPosition == position) return;

    _slideStart = _shift + (lastPosition - position);
    if (_restartPending) return;
    _restartPending = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _restartPending = false;
      if (attached) onMoved();
    });
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final shift = _shift;
    transform.translateByDouble(shift.dx, shift.dy, 0, 1);
  }

  /// Hit tests where the child is painted, so a sliding row can be tapped
  /// where the user sees it.
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    return result.addWithPaintOffset(
      offset: _shift,
      position: position,
      hitTest: (result, shifted) => super.hitTest(result, position: shifted),
    );
  }
}

/// A [Column] of [SlideOnMove] children that paints the sliding ones over
/// the others, whatever their order.
///
/// A plain [Column] paints its children in order, so a child sliding up to
/// an earlier place would be hidden under every child it passes. This one
/// paints the children that aren't sliding first, in order, and then the
/// sliding ones, the one with the furthest to go last (on top). Hit testing
/// goes the other way, so a tap reaches the child painted on top.
///
/// Children that slide the same distance keep their order. So when an Item
/// is inserted, the children after it, which all slide down by its height,
/// still cover it until they have slid off it.
class SlideOnMoveColumn extends Column {
  const SlideOnMoveColumn({super.key, super.children});

  @override
  RenderFlex createRenderObject(BuildContext context) {
    return _RenderSlideOnMoveFlex(
      direction: direction,
      mainAxisAlignment: mainAxisAlignment,
      mainAxisSize: mainAxisSize,
      crossAxisAlignment: crossAxisAlignment,
      textDirection: getEffectiveTextDirection(context),
      verticalDirection: verticalDirection,
      textBaseline: textBaseline,
      clipBehavior: clipBehavior,
      spacing: spacing,
    );
  }
}

class _RenderSlideOnMoveFlex extends RenderFlex {
  _RenderSlideOnMoveFlex({
    super.direction,
    super.mainAxisAlignment,
    super.mainAxisSize,
    super.crossAxisAlignment,
    super.textDirection,
    super.verticalDirection,
    super.textBaseline,
    super.clipBehavior,
    super.spacing,
  });

  /// The children in the order they are painted: the ones that aren't
  /// sliding, in order, then the sliding ones from the shortest to the
  /// longest distance left to go.
  List<RenderBox> _paintOrder() {
    final still = <RenderBox>[];
    final sliding = <(RenderBox, double, int)>[];
    var index = 0;
    for (var child = firstChild; child != null; child = childAfter(child)) {
      final distance = child is _RenderSlideOnMove ? child._slideDistance : 0.0;
      if (distance > 0) {
        sliding.add((child, distance, index));
      } else {
        still.add(child);
      }
      index++;
    }
    sliding.sort((a, b) {
      final byDistance = a.$2.compareTo(b.$2);
      return byDistance != 0 ? byDistance : a.$3.compareTo(b.$3);
    });
    return [...still, for (final (child, _, _) in sliding) child];
  }

  @override
  void defaultPaint(PaintingContext context, Offset offset) {
    // Children notice their moves while painting; notice them all first, so
    // a child that moved in this frame is already painted as sliding.
    for (var child = firstChild; child != null; child = childAfter(child)) {
      if (child is _RenderSlideOnMove) child._noticeMove();
    }
    for (final child in _paintOrder()) {
      final childParentData = child.parentData! as FlexParentData;
      context.paintChild(child, childParentData.offset + offset);
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final child in _paintOrder().reversed) {
      final childParentData = child.parentData! as FlexParentData;
      final isHit = result.addWithPaintOffset(
        offset: childParentData.offset,
        position: position,
        hitTest: (result, transformed) =>
            child.hitTest(result, position: transformed),
      );
      if (isHit) return true;
    }
    return false;
  }
}
