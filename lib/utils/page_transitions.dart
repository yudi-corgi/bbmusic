import 'dart:math';

import 'package:flutter/material.dart';

// 翻转切换：以页面的竖直中线为轴，像翻卡片一样转到下一个页面。
// 前半段：旧页面从 0° 转到 90°，转到侧面对着用户时就看不见了；
// 后半段：新页面从 -90° 转到 0°，接着旧页面的方向转进来，看起来是一张卡片翻了个面
class FlipPageTransitionsBuilder extends PageTransitionsBuilder {
  const FlipPageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 500);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // 新页面只在动画的后半段转进来：前半段停在 -90°（侧面），看不见
    final enter = CurvedAnimation(
      parent: animation,
      curve: const Interval(0.5, 1.0, curve: Curves.easeOut),
    );
    // 被盖住的旧页面只在前半段转出去：后半段停在 90°（侧面），看不见
    final exit = CurvedAnimation(
      parent: secondaryAnimation,
      curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
    );
    return AnimatedBuilder(
      // 两个动画任意一个变化都要重画
      animation: Listenable.merge([enter, exit]),
      builder: (context, child) {
        // 进场：-90° → 0°；被盖住：0° → 90°。同一个页面不会同时处在两种状态，所以直接相加
        final angle = (enter.value - 1) * pi / 2 + exit.value * pi / 2;
        return Transform(
          // 旋转轴：页面水平方向的中点，竖直穿过页面
          alignment: Alignment.center,
          transform: Matrix4.identity()
            // 透视：离用户远的一侧显得小，近的一侧显得大，才有立体感；不加的话只是在横向压扁
            ..setEntry(3, 2, 0.001)
            // 绕 Y 轴（竖直方向）旋转
            ..rotateY(angle),
          child: child,
        );
      },
      // 页面本身只构建一次，每一帧只重新计算变换矩阵
      child: child,
    );
  }
}

// 翻卡片
class TossPageTransitionsBuilder extends PageTransitionsBuilder {

  const TossPageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 500);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route, 
    BuildContext context, 
    Animation<double> animation, 
    Animation<double> secondaryAnimation, 
    Widget child
  ) {
    
    // 新页面进入时的动画
    // 1. 定义数据源的动画曲线效果
    final enterCurved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutBack,
    );

    // 2. 为动画定义起止位置，不同动画组件有不同的起始位置
    final slideEnter = enterCurved.drive(
      Tween(begin: const Offset(0, 1), end: Offset.zero)
    );
    final rotationEnter = enterCurved.drive(
      Tween(begin: 0.028, end: 0.0)
    );

    // 3. 为动画组件赋值运动曲线与位置
    final enter = SlideTransition(
      position: slideEnter,
      child: RotationTransition(
        alignment: Alignment.bottomLeft,
        turns: rotationEnter,
        child: child
      )
    );

    // 旧页面退出时的动画
    final exitCurved = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeOut,
    );

    var scaleExit = exitCurved.drive(
      Tween(begin: 1.0, end: 0.94)
    );
    var fadeExit = exitCurved.drive(
      Tween(begin: 1.0, end: 0.7)
    );

    final exit = ScaleTransition(
      scale: scaleExit,
      child: FadeTransition(
        opacity: fadeExit,
        child: enter,  
      ),
    );

    return exit;
  }

}

// 音符揭幕：旧页面不动，新页面被裁成一个音符 ♪（符头、符干、符尾），
// 音符从页面中心一边摆正一边放大，直到符头盖满整个页面；返回时音符缩回去
class NotePageTransitionsBuilder extends PageTransitionsBuilder {
  const NotePageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 600);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // ClipPath：只显示裁剪形状以内的部分，形状由 clipper 提供
    return ClipPath(clipper: _NoteClipper(animation), child: child);
  }
}

// 音符形状的裁剪：把事先画好的音符，按动画进度缩放、旋转、移动到页面上
class _NoteClipper extends CustomClipper<Path> {
  final Animation<double> progress;

  // reclip：动画每变化一次就重新裁剪一次，不需要重建组件
  _NoteClipper(this.progress) : super(reclip: progress);

  // 音符的形状只画一次，之后每一帧只做变换。
  // 坐标以符头的中心为原点，y 轴向下，整个音符高约 2
  static final Path _note = _buildNote();

  // 符头椭圆的短半径。符头以页面中心为圆心放大，短半径超过「页面中心到四个角的距离」时，
  // 符头就盖住了整个页面
  static const _headMinorRadius = 0.22;

  // 整个音符外接矩形的中心。刚出现时用它对准页面中心，音符看起来是居中的
  static const _noteCenter = Offset(0.24, -0.75);

  @override
  Path getClip(Size size) {
    final t = progress.value;
    // 动画结束（或者是首页这种没有动画的页面）：裁剪成整个页面，相当于不裁剪
    if (t >= 1) return Path()..addRect(Offset.zero & size);

    final center = size.center(Offset.zero);
    // 放大倍数：中心点到原点 (0, 0) 的距离，就是页面中心到四个角的距离
    final maxScale = center.distance / _headMinorRadius * 1.05;
    // 先慢后快：前半段音符还小，能看清整个形状；后半段迅速放大盖满页面
    final scale = Curves.easeInCubic.transform(t) * maxScale;
    // 从向左歪 20° 摆正
    final rotation = (1 - Curves.easeOutCubic.transform(t)) * -0.35;
    // 对准页面中心的点：从整个音符的中心，逐渐移到符头的中心
    final anchor = Offset.lerp(_noteCenter, Offset.zero, t)!;

    // 变换从下往上读：先把 anchor 移到原点，再旋转、放大，最后移到页面中心
    final matrix = Matrix4.identity()
      ..translateByDouble(center.dx, center.dy, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1)
      ..rotateZ(rotation)
      ..translateByDouble(-anchor.dx, -anchor.dy, 0, 1);
    return _note.transform(matrix.storage);
  }

  @override
  bool shouldReclip(_NoteClipper oldClipper) => oldClipper.progress != progress;

  // 画音符 ♪：倾斜的椭圆符头、竖直的符干、符干顶端向右下弯的符尾，合并成一个形状
  static Path _buildNote() {
    // 符头：宽 0.64、高 0.44 的椭圆，以原点为中心，向左倾斜 20°
    final head = (Path()
          ..addOval(Rect.fromCenter(
            center: Offset.zero,
            width: 0.64,
            height: 2 * _headMinorRadius,
          )))
        .transform(Matrix4.rotationZ(-0.35).storage);
    // 符干：从符头右侧往上
    final stem = Path()..addRect(const Rect.fromLTRB(0.22, -1.72, 0.31, -0.05));
    // 符尾：从符干顶端向右下弯出去的旗子。
    // 外侧一条曲线弯到尖端，内侧一条曲线收回符干，围成一片弯月形
    final flag = Path()
      ..moveTo(0.31, -1.72)
      ..cubicTo(0.36, -1.45, 0.80, -1.35, 0.62, -0.92)
      ..cubicTo(0.66, -1.18, 0.45, -1.28, 0.31, -1.36)
      ..close();
    // 把三个部分合并（并集）成一个形状
    return [head, stem, flag]
        .reduce((a, b) => Path.combine(PathOperation.union, a, b));
  }
}

// 斜切彩条：两道主题色的斜彩条先后冲过屏幕，新页面在第二道彩条后面被斜着揭开；
// 旧页面不动，返回时彩条倒着扫回去
class SlashPageTransitionsBuilder extends PageTransitionsBuilder {
  const SlashPageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 550);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    // 两道彩条错开出发：第一道在 0 ~ 75% 的时间里冲过去，第二道晚 12% 出发
    final lead = CurvedAnimation(
      parent: animation,
      curve: const Interval(0.0, 0.75, curve: Curves.easeOutCubic),
    );
    final trail = CurvedAnimation(
      parent: animation,
      curve: const Interval(0.12, 0.87, curve: Curves.easeOutCubic),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        // 底层：新页面，只显示第二道彩条已经扫过的部分
        ClipPath(clipper: _SlashRevealClipper(trail), child: child),
        // 上层：两道彩条。只是装饰，IgnorePointer 让它不挡住点击
        IgnorePointer(
          child: CustomPaint(
            painter: _SlashBarsPainter(
              lead: lead,
              trail: trail,
              leadColor: colorScheme.primary,
              trailColor: colorScheme.tertiary,
            ),
          ),
        ),
      ],
    );
  }
}

// 一道彩条在某个进度时的四个角：左上、右上、右下、左下。
// 彩条是向右倾斜 20° 的平行四边形，宽度是页面宽度的 34%；
// 进度 0 时整条在页面左边外面，进度 1 时整条在页面右边外面
List<Offset> _slashBarCorners(double progress, Size size) {
  final width = size.width * 0.34;
  // 顶边比底边往右偏多少：高度 × tan(20°)
  final slant = size.height * tan(20 * pi / 180);
  // 底边左端点的 x：从 -(width + slant)（整条在左边外面）移到 size.width（整条在右边外面）
  final left = -(width + slant) + progress * (size.width + width + slant);
  return [
    Offset(left + slant, 0),
    Offset(left + slant + width, 0),
    Offset(left + width, size.height),
    Offset(left, size.height),
  ];
}

// 新页面的裁剪：只保留第二道彩条中线左边的部分。
// 揭开的边缘在彩条中间，被彩条盖住，看不到生硬的切口
class _SlashRevealClipper extends CustomClipper<Path> {
  final Animation<double> progress;

  _SlashRevealClipper(this.progress) : super(reclip: progress);

  @override
  Path getClip(Size size) {
    final t = progress.value;
    if (t >= 1) return Path()..addRect(Offset.zero & size);
    final corners = _slashBarCorners(t, size);
    // 彩条中线在顶边、底边上的 x 坐标
    final top = (corners[0].dx + corners[1].dx) / 2;
    final bottom = (corners[3].dx + corners[2].dx) / 2;
    return Path()
      ..moveTo(0, 0)
      ..lineTo(top, 0)
      ..lineTo(bottom, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(_SlashRevealClipper oldClipper) =>
      oldClipper.progress != progress;
}

// 画两道彩条
class _SlashBarsPainter extends CustomPainter {
  final Animation<double> lead;
  final Animation<double> trail;
  final Color leadColor;
  final Color trailColor;

  // repaint：两个动画任意一个变化就重画，不需要重建组件
  _SlashBarsPainter({
    required this.lead,
    required this.trail,
    required this.leadColor,
    required this.trailColor,
  }) : super(repaint: Listenable.merge([lead, trail]));

  @override
  void paint(Canvas canvas, Size size) {
    for (final (animation, color) in [(lead, leadColor), (trail, trailColor)]) {
      final t = animation.value;
      // 还没出发，或者已经冲出页面：不画
      if (t <= 0 || t >= 1) continue;
      final path = Path()..addPolygon(_slashBarCorners(t, size), true);
      canvas.drawPath(path, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_SlashBarsPainter oldDelegate) =>
      oldDelegate.lead != lead ||
      oldDelegate.trail != trail ||
      oldDelegate.leadColor != leadColor ||
      oldDelegate.trailColor != trailColor;
}

// 设置页可选的页面切换效果。builder 为 null 表示用系统默认的效果（各平台不同）
enum PageTransitionType {
  system('系统默认', null),
  flip('翻转', FlipPageTransitionsBuilder()),
  toss('抛卡片', TossPageTransitionsBuilder()),
  note('音符揭幕', NotePageTransitionsBuilder()),
  slash('斜切彩条', SlashPageTransitionsBuilder());

  final String label;
  final PageTransitionsBuilder? builder;

  const PageTransitionType(this.label, this.builder);
}

// 新页面从右侧 30% 处滑入并淡入；被盖住的旧页面往左挪一点
class SlideFadePageTransitionsBuilder extends PageTransitionsBuilder {
  const SlideFadePageTransitionsBuilder();

  // 动画时长。不重写的话默认是 300 毫秒
  @override
  Duration get transitionDuration => const Duration(milliseconds: 300);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,          // 新页面自己的进度
    Animation<double> secondaryAnimation, // 被新页面盖住的进度
    Widget child,                         // 页面本身
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    // 新页面：从右边 30% 处移到原位
    final enter = curved.drive(
      Tween(begin: const Offset(0.3, 0), end: Offset.zero),
    );
    // 旧页面：被盖住时往左挪 10%
    final exit = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    ).drive(Tween(begin: Offset.zero, end: const Offset(-0.1, 0)));

    return SlideTransition(
      position: exit, // 外层：被盖住时的效果
      child: SlideTransition(
        position: enter, // 中间：进场时的平移
        child: FadeTransition(opacity: curved, child: child), // 内层：进场时的淡入
      ),
    );
  }
}