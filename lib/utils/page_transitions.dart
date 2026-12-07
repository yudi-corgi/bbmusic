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