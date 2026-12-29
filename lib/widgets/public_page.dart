import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../theme/app_theme.dart';

/// Scrolling page body, centred and limited in width on large screens.
class PublicPage extends StatelessWidget {
  const PublicPage({super.key, required this.children, this.maxWidth = 1100});

  final List<Widget> children;
  final double maxWidth;

  /// Room for side-by-side layouts.
  static bool isWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 800;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.s4,
              AppSpacing.s2,
              AppSpacing.s4,
              AppSpacing.s12,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}

/// Lays children out in equal columns, or stacked when [columns] is 1.
class EqualColumns extends StatelessWidget {
  const EqualColumns({
    super.key,
    required this.columns,
    required this.children,
    this.gap = AppSpacing.s4,
  });

  final int columns;
  final double gap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i += columns) ...[
          if (i > 0) SizedBox(height: gap),
          if (columns == 1)
            children[i]
          else
            _EqualRow(
              columns: columns,
              gap: gap,
              children: children.sublist(
                i,
                math.min(i + columns, children.length),
              ),
            ),
        ],
      ],
    );
  }
}

/// A row of equally wide children, all as tall as the tallest.
///
/// Used instead of IntrinsicHeight, which on the web keeps the text height it
/// measured before the web font arrived and then cuts off the last line.
class _EqualRow extends MultiChildRenderObjectWidget {
  const _EqualRow({
    required this.columns,
    required this.gap,
    required super.children,
  });

  final int columns;
  final double gap;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderEqualRow(columns, gap);

  @override
  void updateRenderObject(BuildContext context, _RenderEqualRow renderObject) {
    renderObject
      ..columns = columns
      ..gap = gap;
  }
}

class _RowParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderEqualRow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _RowParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _RowParentData> {
  _RenderEqualRow(this._columns, this._gap);

  int _columns;
  set columns(int value) {
    if (value == _columns) return;
    _columns = value;
    markNeedsLayout();
  }

  double _gap;
  set gap(double value) {
    if (value == _gap) return;
    _gap = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _RowParentData) {
      child.parentData = _RowParentData();
    }
  }

  @override
  void performLayout() {
    final width = (constraints.maxWidth - _gap * (_columns - 1)) / _columns;
    var height = 0.0;
    for (var c = firstChild; c != null; c = childAfter(c)) {
      c.layout(BoxConstraints.tightFor(width: width), parentUsesSize: true);
      height = math.max(height, c.size.height);
    }
    var x = 0.0;
    for (var c = firstChild; c != null; c = childAfter(c)) {
      c.layout(
        BoxConstraints(minWidth: width, maxWidth: width, minHeight: height),
        parentUsesSize: true,
      );
      (c.parentData! as _RowParentData).offset = Offset(x, 0);
      x += width + _gap;
    }
    size = constraints.constrain(Size(constraints.maxWidth, height));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
