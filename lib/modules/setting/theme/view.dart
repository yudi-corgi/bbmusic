import 'package:bbmusic/modules/setting/theme/model.dart';
import 'package:bbmusic/utils/page_transitions.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// 预设颜色,({ ... }) 是 dart 3.x 的 record 类型
const List<({String name, Color color})> presetColors = [
  (name: "紫罗兰", color: Color(0xFF673AB7)),
  (name: '靛青蓝', color: Color(0xFF3F51B5)),
  (name: '天空蓝', color: Color(0xFF2196F3)),
  (name: '孔雀绿', color: Color(0xFF009688)),
  (name: '草木绿', color: Color(0xFF4CAF50)),
  (name: '琥珀橙', color: Color(0xFFFF9800)),
  (name: '胭脂粉', color: Color(0xFFE91E63)),
  (name: '朱砂红', color: Color(0xFFF44336)),
];

// 构建主题色
ColorScheme buildColorScheme(Color seedColor, Brightness brightness) {
  return ColorScheme.fromSeed(
    seedColor: seedColor, 
    brightness: brightness, 
    dynamicSchemeVariant: DynamicSchemeVariant.fidelity
  );
}

// 主题设置页
class ThemeSettingView extends StatelessWidget {
  const ThemeSettingView({super.key});

  @override
  Widget build(BuildContext context) {

    // 获取主题状态,并添加监听依赖,当变化时,重建当前组件
    final themeModel = context.watch<ThemeModel>();
    // 获取当前的主题色
    final seedValue = themeModel.seedColor.toARGB32();
    // 是否为自定义颜色
    final isCustom = presetColors.every((p) => p.color.toARGB32() != seedValue);

    return Scaffold(
      appBar: AppBar(title: const Text("选择颜色")),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          // 手机是垂直布局,所有交叉轴就是横向的
          maxCrossAxisExtent: 200,   // 每列宽度
          mainAxisSpacing: 12,       // 主轴间距
          crossAxisSpacing: 12,      // 交叉轴间距
          childAspectRatio: 1.4,     // 元素宽高比:宽/高
        ), 
        itemCount: presetColors.length + 1,   // 这里多一项是给自定义颜色
        itemBuilder: (context, index) {
          // 列表下标从 0 开始，能跟 length 一致，说明是最后的自定义颜色
          if (index == presetColors.length) {
            return _ColorCard(
              name: '自定义颜色', 
              color: isCustom ? themeModel.seedColor : null,
              selected: isCustom, 
              onTap: () async {
                final color = await showHuePickerDialog(context, themeModel.seedColor);
                if (color != null) {
                  themeModel.setSeedColor(color);
                }
              } 
            );
          }
          final preset = presetColors[index];
          return _ColorCard(
            name: preset.name,
            color: preset.color,
            selected: preset.color.toARGB32() == seedValue,
            onTap: () => themeModel.setSeedColor(preset.color),
          );
        }
      ),
    );
  }
}

// 颜色卡片：上面色块,下面名称
class _ColorCard extends StatelessWidget {

  final String name;
  final Color? color;         // 为空时显示调色盘
  final bool selected;
  final VoidCallback onTap;   // 卡片点击后的执行逻辑

  const _ColorCard({
    required this.name, 
    required this.color, 
    required this.selected, 
    required this.onTap
  });

  @override
  Widget build(BuildContext context) {

    var colorScheme = Theme.of(context).colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,    // 按圆角裁剪内容，否则色块会盖住卡片的圆角
      shape: RoundedRectangleBorder(   // 修改卡片边框样式
        borderRadius: BorderRadius.circular(12),
        side: selected 
          ? BorderSide(color: colorScheme.primary, width: 3)  // 选中给主题色边框
          : BorderSide.none
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Ink(
                color: color,
                child: Center(
                  child: color == null
                    ? Icon(Icons.palette, size: 40, color: colorScheme.onSurfaceVariant)
                    : selected 
                      ? const Icon(Icons.check, size: 32, color: Colors.white,)
                      : null,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(name, textAlign: TextAlign.center),
            ),
          ],
        )
      ),
    );
  }
}

// 打开色相选择器
Future<Color?> showHuePickerDialog(BuildContext context, Color initial) {
  return showDialog<Color>(
    context: context,
    builder: (context) => _HuePickerDialog(initial: initial),
  );
}

// 色相选择器
class _HuePickerDialog extends StatefulWidget {

  final Color initial;

  const _HuePickerDialog({required this.initial});

  @override
  State<_HuePickerDialog> createState() => _HuePickerDialogState();
}

class _HuePickerDialogState extends State<_HuePickerDialog> {

  late double _hue;            // 色相
  late double _saturation;     // 饱和度
  late double _value;          // 亮度

  /// 在 build 前执行且仅执行一次
  @override
  void initState() {
    super.initState();
    // 用当前主题作为初始值
    var hsv = HSVColor.fromColor(widget.initial);
    _hue = hsv.hue;
    _saturation = hsv.saturation;
    _value = hsv.value;
  }

  // 由色相、饱和度、亮度共同生成种子色
  Color get _color => HSVColor.fromAHSV(1, _hue, _saturation, _value).toColor();
  // 文本前景色
  Color get _textForeColor => _value >= 0.5 ? Colors.black : Colors.white;

  // 十六进制色值
  String get _hex {
    final argb = _color.toARGB32();   // 0xFF673AB7
    final rgb = argb.toRadixString(16).padLeft(8, '0').substring(2);   // 'ff673ab7' → '673ab7'
    return '#${rgb.toUpperCase()}';   // '#673AB7'
  }

  @override
  Widget build(BuildContext context) {
    
    // 预览：用当前的深浅模式，算出这个种子色最终生成的主色
    final preview = buildColorScheme(_color, Theme.of(context).brightness);

    return AlertDialog(
      title: const Text("自定义"),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 预览效果
          Container(
            height: 60,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _color,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(_hex, style: TextStyle(color: _textForeColor)),
          ),
          const SizedBox(height: 12),

          _buildSlider(
            label: '色相', 
            value: _hue, 
            valueText: '${_hue.round()}°',
            max: 360, 
            colors: [
              for (var h = 0; h <= 360; h += 60)
                  HSVColor.fromAHSV(1, h.toDouble(), _saturation, _value).toColor(),
            ], 
            onChanged: (v) => setState(() => _hue = v)
          ),
          _buildSlider(
            label: '饱和度',
            value: _saturation,
            valueText: '${(_saturation * 100).round()}%',
            max: 1,
            colors: [
              HSVColor.fromAHSV(1, _hue, 0, _value).toColor(),   // 不饱和：灰色
              HSVColor.fromAHSV(1, _hue, 1, _value).toColor(),   // 最饱和：纯色
            ],
            onChanged: (v) => setState(() => _saturation = v),
          ),
          _buildSlider(
            label: '亮度',
            value: _value,
            valueText: '${(_value * 100).round()}%',
            max: 1,
            colors: [
              Colors.black,                                     // 最暗：黑色
              HSVColor.fromAHSV(1, _hue, _value, 1).toColor(),    // 最亮
            ],
            onChanged: (v) => setState(() => _value = v),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                alignment: Alignment.center,
                backgroundColor: _color,
                foregroundColor: preview.onPrimary,
                minimumSize: const Size.fromHeight(44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)
                )
              ),
              onPressed: () => Navigator.of(context).pop(_color), 
              child:  Text("选择此颜色", style: TextStyle(color: _textForeColor))
            ),
          )
        ],
      ),
    );
  }

  Widget _buildSlider({
    required String label,
    required double value,
    required String valueText,
    required double max,
    required List<Color> colors,
    required ValueChanged<double> onChanged,
  }) {

    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label, style: textTheme.labelLarge),
            // const Spacer(),
            Text(
              " ($valueText)",
              style: textTheme.labelMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],    // 数字等宽，拖动时不抖动
              ),
            )
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 30,
            trackShape: _GradientTrackShape(colors),
            thumbColor: Colors.white,
            // overlayColor: colorScheme.outline,
          ), 
          child: Slider(
            padding: const EdgeInsets.symmetric(vertical: 8),
            value: value,
            max: max,
            onChanged: onChanged,
          )
        ) 
      ],
    );
  }

}

// 渐变轨道：把传入的颜色列表画成滑条轨道
class _GradientTrackShape extends RoundedRectSliderTrackShape {

  final List<Color> colors;

  const _GradientTrackShape(this.colors);

  @override
  bool get isRounded => false;  // 不让 Slider 因为圆角轨道而钳制滑块的位置

  @override
  Rect getPreferredRect({required RenderBox parentBox, Offset offset = Offset.zero, required SliderThemeData sliderTheme, bool isEnabled = false, bool isDiscrete = false}) {
    final rect = super.getPreferredRect(
      parentBox: parentBox, 
      offset: offset, 
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete
    );
    final inset = rect.height / 2;
    return Rect.fromLTRB(rect.left + inset, rect.top, rect.right - inset, rect.bottom);
  }

  @override
  void paint(PaintingContext context, Offset offset, {required RenderBox parentBox, required SliderThemeData sliderTheme, required Animation<double> enableAnimation, required TextDirection textDirection, required Offset thumbCenter, Offset? secondaryOffset, bool isDiscrete = false, bool isEnabled = false, double additionalActiveTrackHeight = 2}) {
    
    // 滑块的移动范围
    final inner = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );

    // 实际画出来的轨道：左右各向外扩回半个高度，两端正好是半圆
    final half = inner.height / 2;
    final outer = Rect.fromLTRB(inner.left - half, inner.top, inner.right + half, inner.bottom);

    final paint = Paint()..shader = LinearGradient(colors: colors).createShader(inner);
    context.canvas.drawRRect(
      RRect.fromRectAndRadius(outer, Radius.circular(inner.height / 2)),
      paint,
    );
  }

}

// 页面切换效果的选择框，返回用户选择的效果，直接关闭时返回 null
Future<PageTransitionType?> showPageTransitionDialog(BuildContext context, PageTransitionType current) {
  return showDialog<PageTransitionType>(
    context: context,
    builder: (context) {
      return SimpleDialog(
        title: const Text("页面切换效果"),
        children: [
          RadioGroup<PageTransitionType>(
            groupValue: current,
            // 选中就关闭，并带出值
            onChanged: (type) => Navigator.of(context).pop(type),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: PageTransitionType.values.map((type) {
                return RadioListTile(value: type, title: Text(type.label));
              }).toList(),
            ),
          ),
        ],
      );
    },
  );
}

// 外观模式的名称显示函数
String themeModeLabel(ThemeMode mode) => switch(mode) {
  ThemeMode.system => "跟随系统",
  ThemeMode.light => "亮色模式",
  ThemeMode.dark => "暗黑模式"
};

// 外观模式的选择框,返回用户选择的模式,直接关闭时返回 null
Future<ThemeMode?> showThemeModeDialog(BuildContext context, ThemeMode current) {
  return showDialog<ThemeMode>(
    context: context, 
    builder: (context) {
      return SimpleDialog(
        title: const Text("外观模式"),
        children: [
          RadioGroup<ThemeMode>(
            groupValue: current,
            // 选中就关闭,并带出值
            onChanged: (mode) => Navigator.of(context).pop(mode), 
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: ThemeMode.values.map((mode) {
                return RadioListTile(value: mode, title: Text(themeModeLabel(mode)));
              }).toList(),
            )
          )
        ],
      );
    }
  );
}

