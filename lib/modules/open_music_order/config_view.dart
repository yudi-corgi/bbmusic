import 'package:bbmusic/components/dialog/confirm_dialog.dart';
import 'package:bbmusic/modules/open_music_order/model.dart';
import 'package:bbmusic/modules/open_music_order/utils.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class OpenMusicOrderConfigView extends StatefulWidget {
  const OpenMusicOrderConfigView({super.key});

  @override
  State<OpenMusicOrderConfigView> createState() =>
      _OpenMusicOrderConfigViewState();
}

class _OpenMusicOrderConfigViewState extends State<OpenMusicOrderConfigView> {
  List<String> _list = [];
  final TextEditingController _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  _init() async {
    final list = await getMusicOrderUrl();
    setState(() {
      _list = list;
    });
  }

  _saveHandler() async {
    await setMusicOrderUrl(_list);
    if (!mounted) return;
    context.read<OpenMusicOrderModel>().reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("广场订阅"),
      ),
      body: ListView(
        children: _list
            .map(
              (e) => ListTile(
                title: Text(e),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {

                    final confirmed = await showConfirmDialog(
                      context, 
                      title: "删除订阅地址", 
                      content: "确定删除该订阅地址吗？删除后，广场将不再显示其中的歌单。", 
                      confirmText: "删除", 
                      destructive: true
                    );
                    if (!confirmed) return;

                    setState(() {
                      _list.remove(e);
                    });
                    _saveHandler();
                  },
                ),
              ),
            )
            .toList(),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(20),
        child: FilledButton(
          onPressed: () {
            Navigator.of(context).push(MaterialPageRoute(
              builder: (context) {
                return Scaffold(
                  appBar: AppBar(
                    title: const Text("添加订阅地址"),
                  ),
                  bottomNavigationBar: Container(
                    padding: EdgeInsets.only(
                      left: 15,
                      right: 15,
                      top: 15,
                      bottom: MediaQuery.of(context).viewInsets.bottom + 15,
                    ),
                    child: FilledButton(
                      onPressed: () {

                        var url = _controller.text.trim();
                        final uri = Uri.tryParse(url);
                        if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
                          BotToast.showText(text: '请输入正确的地址，例如：https://example.com/list.json');
                          return;
                        }

                        if (_list.contains(url)) {
                          BotToast.showText(text: '地址已经添加过了~');
                          return;
                        }

                        setState(() {
                          _list.add(url);
                        });
                        _controller.clear();
                        Navigator.of(context).pop();
                        _saveHandler();
                      },
                      child: const Text('添加'),
                    ),
                  ),
                  body: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(15),
                        child: TextField(
                          controller: _controller,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            label: Text("URL"),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ));
          },
          child: const Text("添加订阅地址"),
        ),
      ),
    );
  }
}
