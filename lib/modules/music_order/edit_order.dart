import 'package:bbmusic/modules/setting/music_order_origin/model.dart';
import 'package:bbmusic/utils/cover_image.dart';
import 'package:bbmusic/utils/logs.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:bbmusic/modules/user_music_order/common.dart';
import 'package:bbmusic/origin_sdk/origin_types.dart';
import 'package:provider/provider.dart';

// 编辑/创建歌单
class EditMusicOrder extends StatefulWidget {
  final MusicOrderItem? data;
  final UserMusicOrderOrigin service;
  String? originSettingId; // 歌单源配置 ID

  EditMusicOrder({
    super.key,
    this.data,
    this.originSettingId,
    required this.service,
  });

  @override
  State<EditMusicOrder> createState() => _EditMusicOrderState();
}

class _EditMusicOrderState extends State<EditMusicOrder> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _coverController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  String? _coverImage; // 从本地选择的封面，为空时使用输入框里的网络地址

  String get _cover => _coverImage ?? _coverController.text.trim();

  bool get _isCreate => (widget.data?.id == "" || widget.data == null);

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.data?.name ?? '';
    _descController.text = widget.data?.desc ?? '';
    final cover = widget.data?.cover ?? '';
    if (isEmbeddedCover(cover)) {
      _coverImage = cover;
    } else {
      _coverController.text = cover;
    }
  }

  // 从相册（桌面端为文件夹）选择封面
  Future<void> _pickCover() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
        compressionQuality: 0, // 不用插件的压缩：它会在手机里多存一张图片
      );
      final bytes = result?.files.single.bytes;
      if (bytes == null) return;
      final cover = await embedCover(bytes);
      if (!mounted) return;
      setState(() => _coverImage = cover);
    } catch (e) {
      logs.e('选择封面失败', error: e);
      BotToast.showText(text: '无法使用这张图片，请换一张');
    }
  }

  // 放大查看封面：可双指（桌面端滚轮）缩放，点击关闭
  void _viewCover() {
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (context) => GestureDetector(
        onTap: () => Navigator.of(context).pop(),
        child: InteractiveViewer(
          maxScale: 5,
          child: Image.memory(
            embeddedCoverBytes(_coverImage!),
            width: double.infinity,
            height: double.infinity,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const SizedBox.expand(),
          ),
        ),
      ),
    );
  }

  // 封面：没有选择图片时是网络地址输入框，选择后显示预览
  Widget _buildCover() {
    if (_coverImage == null) {
      return TextField(
        controller: _coverController,
        decoration: InputDecoration(
          border: const OutlineInputBorder(),
          label: const Text("歌单封面"),
          hintText: '图片网址，或点右侧选择图片',
          suffixIcon: IconButton(
            tooltip: '选择图片',
            icon: const Icon(Icons.image_outlined),
            onPressed: _pickCover,
          ),
        ),
      );
    }
    return Row(
      children: [
        GestureDetector(
          onTap: _viewCover,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Image.memory(
              embeddedCoverBytes(_coverImage!),
              width: 80,
              height: 80,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox(width: 80, height: 80),
            ),
          ),
        ),
        const SizedBox(width: 10),
        TextButton(onPressed: _pickCover, child: const Text('更换图片')),
        TextButton(
          onPressed: () => setState(() => _coverImage = null),
          child: const Text('清除'),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _coverController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _isCreate ? const Text('创建歌单') : const Text('修改歌单'),
      ),
      body: Container(
        padding: const EdgeInsets.all(15),
        child: Column(
          children: [
            _buildCover(),
            const SizedBox(height: 20),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                label: Text("歌单名称"),
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _descController,
              maxLines: 3,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                label: Text("歌单描述"),
              ),
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () async {

                  // 先判断名称是否为空，避免没有歌单封面时无法默认获取名称首字符
                  var name = _nameController.text.trim();
                  if (name.isEmpty) {
                    BotToast.showText(text: "请输入歌单名称");
                    return;
                  }

                  final cancel = BotToast.showLoading();
                  try {
                    if (_isCreate) {
                      final music = MusicOrderItem(
                        id: '',
                        author: '',
                        name: name,
                        desc: _descController.text,
                        cover: _cover,
                        musicList: [],
                      );
                      await widget.service.create(music);
                    } else {
                      final music = MusicOrderItem(
                        id: widget.data!.id,
                        name: name,
                        desc: _descController.text,
                        cover: _cover,
                        author: widget.data!.author,
                        musicList: widget.data!.musicList,
                      );
                      await widget.service.update(music);
                    }
                    if (context.mounted) {
                      if (widget.originSettingId != null) {
                        Provider.of<MusicOrderOriginSettingModel>(
                          context,
                          listen: false,
                        ).loadSignal(widget.originSettingId!);
                      }
                      Navigator.of(context).pop();
                    }
                  } catch (e) {
                    BotToast.showText(
                      text: "${_isCreate ? "创建" : "更新"}失败 ${e.toString()}",
                    );
                  }
                  cancel();
                },
                child: const Text('确 认'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
