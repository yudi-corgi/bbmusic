import 'dart:math';

import 'package:bbmusic/components/text_tags/tags.dart';
import 'package:bbmusic/modules/player/model.dart';
import 'package:bbmusic/origin_sdk/origin_types.dart';
import 'package:bbmusic/utils/clear_html_tags.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class MusicListTile extends StatelessWidget {
  final MusicItem music;
  final void Function() onMore;

  const MusicListTile(this.music, {super.key, required this.onMore});

  @override
  Widget build(BuildContext context) {
    final List<String> tags = [
      music.origin.name,
      seconds2duration(music.duration),
    ];
    return Consumer<PlayerModel>(builder: (context, player, child) {
      final isPlaying =
          (player.current != null && player.current!.id == music.id);
      final color = Theme.of(context).colorScheme.primary;
      // 当前歌曲：播放中显示跳动的竖条，暂停时显示播放图标
      final playingIcon = isPlaying
          ? player.isPlaying
              ? _PlayingBars(color: color)
              : Icon(Icons.play_arrow, size: 18, color: color)
          : null;
      return ListTile(
        title: Text(
          music.name,
          style: TextStyle(
            overflow: TextOverflow.ellipsis,
            color: isPlaying ? Theme.of(context).colorScheme.primary : null,
          ),
        ),
        leading: playingIcon,
        subtitle: TextTags(tags: tags),
        trailing: InkWell(
          borderRadius: BorderRadius.circular(4.0),
          onTap: onMore,
          child: const Icon(Icons.more_vert),
        ),
        onTap: () {
          Provider.of<PlayerModel>(context, listen: false).play(music: music);
        },
        onLongPress: onMore,
      );
    });
  }
}

// 正在播放的动画：4 根竖条上下跳动，和原来的 graphic_eq 图标一样大
class _PlayingBars extends StatefulWidget {
  final Color color;

  const _PlayingBars({required this.color});

  @override
  State<_PlayingBars> createState() => _PlayingBarsState();
}

class _PlayingBarsState extends State<_PlayingBars>
    with SingleTickerProviderStateMixin {
  // 动画的驱动：value 在 1.2 秒内从 0 走到 1，然后从头循环
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  // 每根竖条的（速度，起始位置）。速度取整数：一个周期结束时每根都刚好回到起点，
  // 循环衔接处不会跳一下；速度、起始位置错开，看起来不那么机械
  static const _bars = [(1, 0.0), (2, 0.25), (1, 0.5), (2, 0.75)];

  @override
  void dispose() {
    // 不释放的话，页面关掉后它还在每一帧回调，浪费性能
    _controller.dispose();
    super.dispose();
  }

  // 竖条的高度比例：沿正弦曲线在 0.3 ~ 1 之间来回变化
  double _height(int speed, double offset) {
    final t = _controller.value * speed + offset;
    return 0.3 + 0.7 * (sin(2 * pi * t) + 1) / 2;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 18,
      height: 18,
      // AnimatedBuilder：动画每走一帧，只重建这一小块，不用整个列表项跟着 setState
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final (speed, offset) in _bars)
                Container(
                  width: 3,
                  height: 18 * _height(speed, offset),
                  decoration: BoxDecoration(
                    color: widget.color,
                    borderRadius: BorderRadius.circular(1.5),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
