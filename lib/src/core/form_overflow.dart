import 'dart:math' as math;

import 'package:nocterm/nocterm.dart';

import '../ascii/ascii_chrome.dart';

// TerminalCanvas is likewise render-object infrastructure rather than public API.
// ignore: implementation_imports
import 'package:nocterm/src/framework/terminal_canvas.dart';
// RenderFlex exposes the bounded-overflow signal needed for the direct-flex
// compatibility path.
// ignore: implementation_imports
import 'package:nocterm/src/components/render_flex.dart';

/// The one terminal row occupied by a shell-provided submit action.
const shellSubmitActionRowHeight = 1.0;

const _layoutEpsilon = 0.01;

/// Geometry of one focusable participant in the unscrolled coordinate space
/// of a scrollable body region.
typedef FormOverflowParticipantGeometry = ({
  double offset,
  double extent,
  bool focused,
});

/// Supplies the nearest internal overflow coordinator to body participants.
class FormOverflowScope extends InheritedComponent {
  const FormOverflowScope({
    super.key,
    required this.coordinator,
    required super.child,
  });

  /// The coordinator shared by the enclosing form structure.
  final FormOverflowScrollCoordinator coordinator;

  static FormOverflowScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedComponentOfExactType<FormOverflowScope>();
  }

  @override
  bool updateShouldNotify(FormOverflowScope oldComponent) {
    return coordinator != oldComponent.coordinator;
  }
}

/// Coordinates the internal scrollable body region shared by single,
/// paginated, and rotating forms.
///
/// This class is intentionally not exported from `noctua.dart`: it is the
/// internal coordination point between form structure, modal keyboard input,
/// and overflow rendering rather than a public scrolling API.
class FormOverflowScrollCoordinator {
  FormOverflowScrollCoordinator();

  /// The controller backing the currently mounted scrollable body region.
  final ScrollController controller = ScrollController();

  RenderFormOverflowBody? _viewport;
  final _participants = <int, FormOverflowParticipantGeometry? Function()>{};

  /// Whether the currently mounted body is in its overflowing arrangement.
  bool get isOverflowing => _viewport?.overflowing ?? false;

  /// Absolute top row of the mounted body viewport in root coordinates.
  double? get viewportTop {
    final viewport = _viewport;
    if (viewport == null || !viewport.hasSize) {
      return null;
    }
    var top = 0.0;
    RenderObject? current = viewport;
    while (current != null) {
      final parentData = current.parentData;
      if (parentData is BoxParentData) {
        top += parentData.offset.dy;
      }
      current = current.parent;
    }
    return top;
  }

  /// Visible height of the scrollable body, excluding pinned shell actions.
  double? get viewportBodyExtent => _viewport?._bodyViewportHeight;

  void _attachViewport(RenderFormOverflowBody viewport) {
    _viewport = viewport;
  }

  void _detachViewport(RenderFormOverflowBody viewport) {
    if (identical(_viewport, viewport)) {
      _viewport = null;
    }
  }

  /// Registers a participant geometry reader for focus-following scroll.
  void registerParticipant(
    int token,
    FormOverflowParticipantGeometry? Function() measure,
  ) {
    _participants[token] = measure;
  }

  /// Removes a previously registered participant geometry reader.
  void unregisterParticipant(int token) {
    _participants.remove(token);
  }

  /// Reveals [token] immediately when its current geometry is known.
  void revealParticipant(int token) {
    final viewport = _viewport;
    final measure = _participants[token];
    if (viewport == null || measure == null) {
      return;
    }
    final geometry = measure();
    if (geometry != null) {
      viewport.ensureParticipantVisible(geometry);
    }
  }

  /// Reveals whichever participant currently reports focus.
  ///
  /// The viewport calls this after layout so resize and dynamic content-height
  /// changes retain focus visibility without requiring participants to rebuild.
  void refreshFocusedParticipant() {
    for (final measure in _participants.values) {
      final geometry = measure();
      if (geometry != null && geometry.focused) {
        _viewport?.ensureParticipantVisible(geometry);
        return;
      }
    }
  }

  /// Returns the scroll position to the top of the scrollable body region.
  void resetScroll() {
    controller.jumpTo(0);
  }

  /// Scrolls up by one page when overflow is active.
  void pageUp() {
    if (isOverflowing) {
      controller.scrollUp(controller.viewportDimension);
    }
  }

  /// Scrolls down by one page when overflow is active.
  void pageDown() {
    if (isOverflowing) {
      controller.scrollDown(controller.viewportDimension);
    }
  }

  /// Jumps to the start of the scrollable body region.
  void scrollToStart() {
    if (isOverflowing) {
      controller.jumpTo(0);
    }
  }

  /// Jumps to the end of the scrollable body region.
  void scrollToEnd() {
    if (isOverflowing) {
      controller.jumpTo(controller.maxScrollExtent);
    }
  }

  /// Releases scroll coordination resources.
  void dispose() {
    controller.dispose();
  }
}

/// Owns one participant's registration with the nearest overflow scope.
///
/// Field and action states have different focus implementations but share
/// the same dependency lifecycle for overflow geometry registration.
final class FormOverflowParticipantRegistration {
  FormOverflowScrollCoordinator? _coordinator;
  int? _token;

  /// Synchronizes this registration with the nearest scope and form token.
  void sync({
    required BuildContext context,
    required int? token,
    required bool Function() elementActive,
    required bool Function() focused,
  }) {
    unregister();
    final scope = FormOverflowScope.maybeOf(context);
    if (scope == null || token == null) {
      return;
    }
    final coordinator = scope.coordinator;
    _coordinator = coordinator;
    _token = token;
    coordinator.registerParticipant(token, () {
      if (!elementActive()) {
        return null;
      }
      return measureFormOverflowParticipant(
        context,
        coordinator,
        focused: focused(),
      );
    });
  }

  /// Removes the current registration, if any.
  void unregister() {
    final coordinator = _coordinator;
    final token = _token;
    if (coordinator != null && token != null) {
      coordinator.unregisterParticipant(token);
    }
    _coordinator = null;
    _token = null;
  }

  /// Reveals this participant when its geometry is currently measurable.
  void reveal() {
    final token = _token;
    if (token != null) {
      _coordinator?.revealParticipant(token);
    }
  }
}

/// Whether direct children include vertical flex participants whose natural
/// height cannot be measured inside a scrollable body region.
bool formChildrenHaveDirectVerticalFlex(Iterable<Component> children) {
  return children.any(
    (child) => child is Spacer || child is Flexible || child is Expanded,
  );
}

/// Measures the outermost render object produced by a participant component
/// in the unscrolled coordinate space of [coordinator]'s active viewport.
FormOverflowParticipantGeometry? measureFormOverflowParticipant(
  BuildContext context,
  FormOverflowScrollCoordinator coordinator, {
  required bool focused,
}) {
  RenderObject? participantRenderObject;

  void visit(Element element) {
    if (participantRenderObject != null) {
      return;
    }
    if (element is RenderObjectElement) {
      participantRenderObject = element.renderObject;
      return;
    }
    element.visitChildren(visit);
  }

  context.visitChildElements(visit);
  final renderObject = participantRenderObject;
  final viewport = coordinator._viewport;
  if (renderObject == null || viewport == null || !renderObject.hasSize) {
    return null;
  }

  var offset = 0.0;
  RenderObject? current = renderObject;
  while (current != null && !identical(current, viewport)) {
    final parent = current.parent;
    if (parent is RenderPadding) {
      offset += parent.padding.top;
    } else {
      final parentData = current.parentData;
      if (parentData is BoxParentData) {
        offset += parentData.offset.dy;
      }
    }
    current = parent;
  }
  if (!identical(current, viewport)) {
    return null;
  }
  return (offset: offset, extent: renderObject.size.height, focused: focused);
}

/// A form body that automatically becomes a scrollable body region when its
/// ordinary inline content exceeds the available height.
///
/// The child remains the ordinary inline body, including any trailing shell
/// submit action. When overflow is active the final [pinnedTrailingExtent]
/// rows are painted in a pinned submit region rather than being allowed to
/// scroll out of view. This preserves the ordinary fitting layout exactly
/// while making overflow arrangement an internal rendering concern.
class FormOverflowBody extends StatelessComponent {
  const FormOverflowBody({
    super.key,
    required this.coordinator,
    required this.child,
    this.pinnedTrailingExtent = 0,
    this.hasDirectVerticalFlex = false,
    this.enabled = true,
  });

  /// Internal scroll coordination for this form body.
  final FormOverflowScrollCoordinator coordinator;

  /// The ordinary inline body content.
  final Component child;

  /// Rows at the end of [child] occupied by the shell-provided submit action.
  final double pinnedTrailingExtent;

  /// Whether direct vertical flex children are present. Flex is preserved in
  /// fitting bodies but rejected clearly if the body overflows.
  final bool hasDirectVerticalFlex;

  /// Whether this body participates in overflow scrolling and viewport
  /// coordination. Inactive retained bodies can remain mounted without
  /// claiming the shared coordinator.
  final bool enabled;

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    return MouseRegion(
      onHover: (event) {
        if (!coordinator.isOverflowing) {
          return;
        }
        if (event.button == MouseButton.wheelUp) {
          coordinator.controller.scrollUp(3);
        } else if (event.button == MouseButton.wheelDown) {
          coordinator.controller.scrollDown(3);
        }
      },
      child: _FormOverflowBodyRenderComponent(
        coordinator: coordinator,
        pinnedTrailingExtent: pinnedTrailingExtent,
        hasDirectVerticalFlex: hasDirectVerticalFlex,
        enabled: enabled,
        trackColor: theme.outline,
        thumbColor: theme.primary,
        useAsciiScrollbar: AsciiChrome.maybeOf(context) != null,
        child: child,
      ),
    );
  }
}

class _FormOverflowBodyRenderComponent
    extends SingleChildRenderObjectComponent {
  const _FormOverflowBodyRenderComponent({
    required this.coordinator,
    required this.pinnedTrailingExtent,
    required this.hasDirectVerticalFlex,
    required this.enabled,
    required this.trackColor,
    required this.thumbColor,
    required this.useAsciiScrollbar,
    required super.child,
  });

  final FormOverflowScrollCoordinator coordinator;
  final double pinnedTrailingExtent;
  final bool hasDirectVerticalFlex;
  final bool enabled;
  final Color trackColor;
  final Color thumbColor;
  final bool useAsciiScrollbar;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return RenderFormOverflowBody(
      coordinator,
      pinnedTrailingExtent,
      hasDirectVerticalFlex,
      enabled,
      trackColor,
      thumbColor,
      useAsciiScrollbar,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    RenderFormOverflowBody renderObject,
  ) {
    renderObject
      ..coordinator = coordinator
      ..pinnedTrailingExtent = pinnedTrailingExtent
      ..hasDirectVerticalFlex = hasDirectVerticalFlex
      ..enabled = enabled
      ..trackColor = trackColor
      ..thumbColor = thumbColor
      ..useAsciiScrollbar = useAsciiScrollbar;
  }
}

/// Render object implementing the shared overflowing-body arrangement.
///
/// Layout deliberately measures the ordinary inline arrangement before
/// deciding whether pinned chrome exists, avoiding the circular measurement
/// in which reserving pinned submit space would itself cause overflow.
class RenderFormOverflowBody extends RenderObject
    with RenderObjectWithChildMixin<RenderObject> {
  RenderFormOverflowBody(
    this._coordinator,
    this._pinnedTrailingExtent,
    this._hasDirectVerticalFlex,
    this._enabled,
    this._trackColor,
    this._thumbColor,
    this._useAsciiScrollbar,
  ) {
    _coordinator.controller.addListener(_handleScrollUpdate);
  }

  FormOverflowScrollCoordinator _coordinator;
  FormOverflowScrollCoordinator get coordinator => _coordinator;
  set coordinator(FormOverflowScrollCoordinator value) {
    if (identical(_coordinator, value)) {
      return;
    }
    _coordinator._detachViewport(this);
    _coordinator.controller.removeListener(_handleScrollUpdate);
    _coordinator = value;
    _syncViewportAttachment();
    _coordinator.controller.addListener(_handleScrollUpdate);
    markNeedsLayout();
  }

  double _pinnedTrailingExtent;
  double get pinnedTrailingExtent => _pinnedTrailingExtent;
  set pinnedTrailingExtent(double value) {
    if (_pinnedTrailingExtent != value) {
      _pinnedTrailingExtent = value;
      markNeedsLayout();
    }
  }

  bool _hasDirectVerticalFlex;
  bool get hasDirectVerticalFlex => _hasDirectVerticalFlex;
  set hasDirectVerticalFlex(bool value) {
    if (_hasDirectVerticalFlex != value) {
      _hasDirectVerticalFlex = value;
      markNeedsLayout();
    }
  }

  bool _enabled;
  bool get enabled => _enabled;
  set enabled(bool value) {
    if (_enabled == value) {
      return;
    }
    _enabled = value;
    _syncViewportAttachment();
    markNeedsLayout();
  }

  Color _trackColor;
  Color get trackColor => _trackColor;
  set trackColor(Color value) {
    if (_trackColor != value) {
      _trackColor = value;
      markNeedsPaint();
    }
  }

  Color _thumbColor;
  Color get thumbColor => _thumbColor;
  set thumbColor(Color value) {
    if (_thumbColor != value) {
      _thumbColor = value;
      markNeedsPaint();
    }
  }

  bool _useAsciiScrollbar;
  bool get useAsciiScrollbar => _useAsciiScrollbar;
  set useAsciiScrollbar(bool value) {
    if (_useAsciiScrollbar != value) {
      _useAsciiScrollbar = value;
      markNeedsPaint();
    }
  }

  /// Whether the last layout activated the overflowing-body arrangement.
  bool get overflowing => _overflowing;

  var _overflowing = false;
  var _contentHeight = 0.0;
  var _effectivePinnedExtent = 0.0;
  var _bodyViewportHeight = 0.0;

  ScrollController get _scrollController => _coordinator.controller;

  void _handleScrollUpdate() {
    markNeedsPaint();
  }

  void _syncViewportAttachment() {
    if (_enabled) {
      _coordinator._attachViewport(this);
    } else {
      _coordinator._detachViewport(this);
    }
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _syncViewportAttachment();
  }

  @override
  void detach() {
    _coordinator._detachViewport(this);
    super.detach();
  }

  @override
  void dispose() {
    _coordinator._detachViewport(this);
    _coordinator.controller.removeListener(_handleScrollUpdate);
    super.dispose();
  }

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! BoxParentData) {
      child.parentData = BoxParentData();
    }
  }

  BoxConstraints _measurementConstraints(double maxWidth) {
    return BoxConstraints(
      minWidth: 0,
      maxWidth: maxWidth,
      minHeight: 0,
      maxHeight: double.infinity,
    );
  }

  bool _outermostFlexHasOverflow(RenderObject root) {
    if (root is RenderFlex) {
      return root.direction == Axis.vertical && root.hasOverflow;
    }
    RenderObject? onlyChild;
    var childCount = 0;
    root.visitChildren((child) {
      childCount++;
      onlyChild ??= child;
    });
    final child = onlyChild;
    if (childCount != 1 || child == null) {
      return false;
    }
    return _outermostFlexHasOverflow(child);
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.constrain(Size.zero);
      return;
    }

    final maxWidth = constraints.maxWidth;
    final maxHeight = constraints.maxHeight;
    if (!_enabled) {
      child.layout(constraints, parentUsesSize: true);
      size = constraints.constrain(child.size);
      _overflowing = false;
      _contentHeight = child.size.height;
      _effectivePinnedExtent = 0;
      _bodyViewportHeight = size.height;
      final childParentData = child.parentData as BoxParentData;
      childParentData.offset = Offset.zero;
      return;
    }

    if (!maxHeight.isFinite) {
      child.layout(
        BoxConstraints(
          minWidth: constraints.minWidth,
          maxWidth: maxWidth,
          minHeight: 0,
          maxHeight: double.infinity,
        ),
        parentUsesSize: true,
      );
      size = constraints.constrain(child.size);
      _overflowing = false;
      _contentHeight = child.size.height;
      _effectivePinnedExtent = 0;
      _bodyViewportHeight = size.height;
      _updateScrollMetrics(0, 0);
      return;
    }

    double contentHeight;
    bool ordinaryOverflows;
    if (_hasDirectVerticalFlex) {
      // Flexible children cannot be measured in unbounded height. Preserve
      // their ordinary bounded layout when they fit, and use the flex
      // overflow signal only to reject the unsupported overflowing case.
      child.layout(constraints, parentUsesSize: true);
      contentHeight = child.size.height;
      ordinaryOverflows = _outermostFlexHasOverflow(child);
      if (ordinaryOverflows) {
        throw StateError(
          'Direct vertical flex children are not supported in an overflowing '
          'body. Remove Spacer/Expanded/Flexible from the form body or keep the body '
          'within the available height.',
        );
      }
    } else {
      // Measure ordinary inline content at full width first. The reduced
      // scrollbar width and pinned submit region are consequences of overflow,
      // so they must not participate in the activation measurement.
      child.layout(_measurementConstraints(maxWidth), parentUsesSize: true);
      contentHeight = child.size.height;
      ordinaryOverflows = contentHeight > maxHeight + _layoutEpsilon;
    }

    _overflowing = ordinaryOverflows;
    if (_overflowing) {
      final scrollWidth = math.max(0.0, maxWidth - 1.0);
      child.layout(_measurementConstraints(scrollWidth), parentUsesSize: true);
      contentHeight = child.size.height;
      size = constraints.constrain(Size(maxWidth, maxHeight));
      _effectivePinnedExtent =
          size.height > _pinnedTrailingExtent + _layoutEpsilon
          ? _pinnedTrailingExtent
          : 0.0;
      _bodyViewportHeight = math.max(0.0, size.height - _effectivePinnedExtent);
    } else {
      // A fitting body is laid out again with the original bounded
      // constraints, preserving vertical alignment and direct flex behavior.
      child.layout(constraints, parentUsesSize: true);
      size = constraints.constrain(Size(maxWidth, maxHeight));
      _effectivePinnedExtent = 0;
      _bodyViewportHeight = size.height;
      contentHeight = child.size.height;
    }

    _contentHeight = contentHeight;
    final scrollableContentHeight = math.max(
      0.0,
      contentHeight - _effectivePinnedExtent,
    );
    _updateScrollMetrics(scrollableContentHeight, _bodyViewportHeight);

    final childParentData = child.parentData as BoxParentData;
    childParentData.offset = Offset.zero;
    _coordinator.refreshFocusedParticipant();
  }

  /// Applies minimal focus-following scroll for a participant measured in
  /// the unscrolled body coordinate space.
  void ensureParticipantVisible(FormOverflowParticipantGeometry geometry) {
    if (!_overflowing) {
      return;
    }
    final scrollableContentHeight = math.max(
      0.0,
      _contentHeight - _effectivePinnedExtent,
    );
    if (_effectivePinnedExtent > 0 &&
        geometry.offset >= scrollableContentHeight) {
      return;
    }
    _scrollController.ensureVisible(
      itemOffset: geometry.offset,
      itemExtent: geometry.extent,
    );
  }

  void _updateScrollMetrics(double contentHeight, double viewportHeight) {
    _scrollController.updateMetrics(
      minScrollExtent: 0,
      maxScrollExtent: math.max(0.0, contentHeight - viewportHeight),
      viewportDimension: viewportHeight,
    );
  }

  @override
  void paint(TerminalCanvas canvas, Offset offset) {
    super.paint(canvas, offset);
    final child = this.child;
    if (child == null) {
      return;
    }

    if (!_overflowing) {
      child.paintWithContext(canvas, offset);
      return;
    }

    final bodyClip = canvas.clip(
      Rect.fromLTWH(offset.dx, offset.dy, size.width, _bodyViewportHeight),
    );
    child.paintWithContext(bodyClip, Offset(0, -_scrollController.offset));

    if (_effectivePinnedExtent > 0) {
      final pinnedClip = canvas.clip(
        Rect.fromLTWH(
          offset.dx,
          offset.dy + _bodyViewportHeight,
          size.width,
          _effectivePinnedExtent,
        ),
      );
      final trailingStart = math.max(
        0.0,
        _contentHeight - _pinnedTrailingExtent,
      );
      child.paintWithContext(pinnedClip, Offset(0, -trailingStart));
    }

    _paintScrollbar(canvas, offset);
  }

  void _paintScrollbar(TerminalCanvas canvas, Offset offset) {
    if (!_overflowing || _bodyViewportHeight <= 0 || size.width <= 0) {
      return;
    }
    final scrollbarX = size.width - 1;
    final height = _bodyViewportHeight.toInt();
    final trackGlyph = _useAsciiScrollbar ? '|' : '│';
    final upGlyph = _useAsciiScrollbar ? '^' : '▲';
    final downGlyph = _useAsciiScrollbar ? 'v' : '▼';
    final thumbGlyph = _useAsciiScrollbar ? '#' : '█';

    for (var y = 0; y < height; y++) {
      canvas.drawText(
        offset + Offset(scrollbarX, y.toDouble()),
        trackGlyph,
        style: TextStyle(color: _trackColor),
      );
    }

    final hasArrows = height >= 3;
    final trackStart = hasArrows ? 1.0 : 0.0;
    final trackEnd = hasArrows ? _bodyViewportHeight - 1 : _bodyViewportHeight;
    final trackHeight = math.max(0.0, trackEnd - trackStart);

    if (hasArrows) {
      canvas.drawText(
        offset + Offset(scrollbarX, 0),
        upGlyph,
        style: TextStyle(
          color: _scrollController.atStart ? _trackColor : _thumbColor,
        ),
      );
      canvas.drawText(
        offset + Offset(scrollbarX, _bodyViewportHeight - 1),
        downGlyph,
        style: TextStyle(
          color: _scrollController.atEnd ? _trackColor : _thumbColor,
        ),
      );
    }

    if (_scrollController.maxScrollExtent <= 0 || trackHeight <= 0) {
      return;
    }
    final scrollFraction =
        _scrollController.viewportDimension /
        (_scrollController.maxScrollExtent +
            _scrollController.viewportDimension);
    final thumbHeight = math.max(1.0, trackHeight * scrollFraction);
    final thumbOffset =
        trackStart +
        (_scrollController.offset / _scrollController.maxScrollExtent) *
            (trackHeight - thumbHeight);
    final thumbStart = thumbOffset.floor();
    final thumbEnd = math.min(
      (thumbOffset + thumbHeight).ceil(),
      trackEnd.toInt(),
    );
    for (var y = thumbStart; y < thumbEnd; y++) {
      canvas.drawText(
        offset + Offset(scrollbarX, y.toDouble()),
        thumbGlyph,
        style: TextStyle(color: _thumbColor),
      );
    }
  }

  @override
  bool hitTestChildren(HitTestResult result, {required Offset position}) {
    final child = this.child;
    if (child == null) {
      return false;
    }
    if (!_overflowing) {
      return child.hitTest(result, position: position);
    }

    if (_effectivePinnedExtent > 0 &&
        position.dy >= _bodyViewportHeight &&
        position.dy < size.height) {
      final trailingStart = math.max(
        0.0,
        _contentHeight - _pinnedTrailingExtent,
      );
      final pinnedContentY =
          trailingStart + (position.dy - _bodyViewportHeight);
      return child.hitTest(
        result,
        position: Offset(position.dx, pinnedContentY),
      );
    }

    if (position.dy < _bodyViewportHeight) {
      return child.hitTest(
        result,
        position: Offset(position.dx, position.dy + _scrollController.offset),
      );
    }
    return false;
  }
}
