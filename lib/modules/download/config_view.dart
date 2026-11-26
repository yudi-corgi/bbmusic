import 'dart:io';

import 'package:bbmusic/modules/download/model.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// 下载设置：改了立即生效并保存，不需要「保存」按钮
class DownloadConfigView extends StatelessWidget {
  const DownloadConfigView({super.key});

  // 选择默认保存目录；取消选择时保持原来的设置
  Future<void> _pickDir(DownloadModel model) async {
    final dir = await FilePicker.platform.getDirectoryPath(
      dialogTitle: '选择默认保存目录',
    );
    if (dir != null) await model.setSaveDir(dir);
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<DownloadModel>();
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('下载设置')),
      body: ListView(
        children: [
          const ListTile(
            title: Text('同时下载数'),
            subtitle: Text('数量过多时容易触发 B 站的风控'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                for (var i = 1; i <= 5; i++)
                  ButtonSegment(value: i, label: Text('$i')),
              ],
              // 支持多选，所以选中值是一个 Set；这里只能选一个
              selected: {model.parallelCount},
              onSelectionChanged: (selected) {
                model.setParallelCount(selected.first);
              },
            ),
          ),
          const SizedBox(height: 8),
          const Divider(),
          // Android 固定保存到「下载/哔哔音乐」；桌面端可以选每次询问还是默认目录
          if (Platform.isAndroid)
            const ListTile(
              title: Text('保存位置'),
              subtitle: Text('下载/哔哔音乐'),
            )
          else ...[
            const ListTile(title: Text('保存位置')),
            RadioGroup<bool>(
              // true：保存到默认目录；false：每次询问
              groupValue: model.saveDir != null,
              onChanged: (useDir) {
                if (useDir == true) {
                  // 选好目录才切换过去，取消就还是每次询问
                  _pickDir(model);
                } else {
                  model.setSaveDir(null);
                }
              },
              child: Column(
                children: [
                  const RadioListTile(
                    value: false,
                    title: Text('每次询问'),
                  ),
                  RadioListTile(
                    value: true,
                    title: const Text('保存到默认目录'),
                    subtitle: model.saveDir == null
                        ? null
                        : Text(
                            model.saveDir!,
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                    // 已经选了默认目录：可以更改
                    secondary: model.saveDir == null
                        ? null
                        : TextButton(
                            onPressed: () => _pickDir(model),
                            child: const Text('更改'),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}