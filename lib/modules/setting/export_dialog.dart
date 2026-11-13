import 'package:flutter/material.dart';

/// 导出选项：是否包含云端歌单配置，以及加密用的密码
typedef ExportOptions = ({bool includeOrigin, String password});

/// 导出选项弹窗：点「导出」返回所选的选项；取消或点击遮罩关闭，返回 null
Future<ExportOptions?> showExportDialog(BuildContext context) {
  return showDialog<ExportOptions>(
    context: context,
    builder: (context) => const _ExportDialog(),
  );
}

class _ExportDialog extends StatefulWidget {
  const _ExportDialog();

  @override
  State<_ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends State<_ExportDialog> {
  
  final _passwordController = TextEditingController();
  bool _includeOrigin = false; // 默认不包含
  String? _error;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    final password = _passwordController.text;
    // 包含云端歌单配置时，文件里有 Token，必须设置密码
    if (_includeOrigin && password.isEmpty) {
      setState(() => _error = '请输入密码');
      return;
    }
    Navigator.of(context).pop(
      (includeOrigin: _includeOrigin, password: password),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('导出数据'),
      content:  SizedBox( 
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('包含云端歌单配置'),
              subtitle: const Text('含 GitHub Token，导出的文件会用密码加密'),
              value: _includeOrigin,
              onChanged: (value) {
                setState(() {
                  _includeOrigin = value ?? false;
                  _error = null;
                });
              },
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
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        TextButton(
          onPressed: _submit,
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
