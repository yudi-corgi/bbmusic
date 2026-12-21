import 'package:bbmusic/constants/cache_key.dart';
import 'package:flutter/material.dart';

/// 导出选项：要导出的数据项（导出文件里的键），以及加密用的密码
typedef ExportOptions = ({Set<String> keys, String password});

/// 导出选项弹窗：点「导出」返回所选的选项；取消或点击遮罩关闭，返回 null
Future<ExportOptions?> showExportDialog(BuildContext context) {
  return showDialog<ExportOptions>(
    context: context,
    builder: (context) => const _ExportDialog(),
  );
}

/// 可导出的数据项：导出文件里的键、名称、说明
final _items = [
  (key: CacheKey.localMusicOrderList, title: '本地歌单（含歌曲）', subtitle: null),
  (key: CacheKey.playerList, title: '播放列表', subtitle: null),
  (key: CacheKey.openMusicOrderUrls, title: '广场订阅地址', subtitle: null),
  (key: CacheKey.searchHistory, title: '搜索历史', subtitle: null),
  (key: CacheKey.cloudMusicOrderSetting, title: '云端歌单配置', subtitle: '含 GitHub Token，导出的文件会用密码加密'),
];

class _ExportDialog extends StatefulWidget {
  const _ExportDialog();

  @override
  State<_ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends State<_ExportDialog> {

  final _passwordController = TextEditingController();
  // 默认只导出本地歌单
  final Set<String> _selected = {CacheKey.localMusicOrderList};
  String? _error;

  // 包含云端歌单配置时，文件里有 Token，需要加密
  bool get _includeOrigin => _selected.contains(CacheKey.cloudMusicOrderSetting);

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  void _toggle(String key, bool checked) {
    setState(() {
      checked ? _selected.add(key) : _selected.remove(key);
      _error = null;
    });
  }

  // 全选：已全部选中时取消全部，否则选中全部
  void _toggleAll() {
    setState(() {
      if (_selected.length == _items.length) {
        _selected.clear();
      } else {
        _selected.addAll(_items.map((i) => i.key));
      }
      _error = null;
    });
  }

  void _submit() {
    if (_selected.isEmpty) return;
    final password = _passwordController.text;
    if (_includeOrigin && password.isEmpty) {
      setState(() => _error = '请输入密码');
      return;
    }
    Navigator.of(context).pop(
      (keys: Set.of(_selected), password: password),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 全选框：全部选中为勾，部分选中为横线，都没选为空
    final bool? allValue = _selected.length == _items.length
        ? true
        : (_selected.isEmpty ? false : null);
    return AlertDialog(
      title: const Text('导出数据'),
      content: SizedBox(
        width: 320,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                tristate: true,
                title: const Text('全选'),
                value: allValue,
                onChanged: (_) => _toggleAll(),
              ),
              const Divider(height: 1),
              for (final item in _items)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(item.title),
                  subtitle: item.subtitle == null ? null : Text(item.subtitle!),
                  value: _selected.contains(item.key),
                  onChanged: (value) => _toggle(item.key, value ?? false),
                ),
              if (_includeOrigin)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: TextField(
                    controller: _passwordController,
                    autofocus: true,
                    decoration: InputDecoration(
                      border: const OutlineInputBorder(),
                      labelText: '密码',
                      helperText: '导入时需要输入同一个密码',
                      errorText: _error,
                    ),
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
                    onSubmitted: (_) => _submit(),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        TextButton(
          // 一项都没选时不能导出
          onPressed: _selected.isEmpty ? null : _submit,
          child: const Text('导出'),
        ),
      ],
    );
  }
}

/// 导入加密文件时输入密码的弹窗：点「确定」返回密码；取消返回 null
Future<String?> showImportPasswordDialog(BuildContext context) {
  return showDialog<String>(
    context: context,
    builder: (context) => const _ImportPasswordDialog(),
  );
}

class _ImportPasswordDialog extends StatefulWidget {
  const _ImportPasswordDialog();

  @override
  State<_ImportPasswordDialog> createState() => _ImportPasswordDialogState();
}

class _ImportPasswordDialogState extends State<_ImportPasswordDialog> {
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    final password = _passwordController.text;
    if (password.isEmpty) return;
    Navigator.of(context).pop(password);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('输入密码'),
      content: SizedBox( 
        width: 320,
        child: TextField(
          controller: _passwordController,
          autofocus: true,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            labelText: '密码',
            helperText: '请输入文件导出时设置的密码',
          ),
          onSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        TextButton(
          onPressed: _submit,
          child: const Text('确定'),
        ),
      ],
    );
  }
}
