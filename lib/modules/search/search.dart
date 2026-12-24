import 'dart:async';

import 'package:bbmusic/components/sheet/bottom_sheet.dart';
import 'package:bbmusic/database/database.dart';
import 'package:bbmusic/modules/download/model.dart';
import 'package:bbmusic/modules/music_order/utils.dart';
import 'package:bbmusic/utils/clear_html_tags.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:bbmusic/components/text_tags/tags.dart';
import 'package:bbmusic/modules/music_order/detail.dart';
import 'package:bbmusic/modules/player/player.dart';
import 'package:bbmusic/modules/player/model.dart';
import 'package:bbmusic/origin_sdk/origin_types.dart';
import 'package:bbmusic/origin_sdk/service.dart';
import 'package:bbmusic/utils/utils.dart';
import 'package:provider/provider.dart';

class SearchView extends StatefulWidget {
  const SearchView({super.key});

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  final ScrollController _scrollController = ScrollController();
  final _keywordController = TextEditingController(text: "");
  final _focusNode = FocusNode();
  int _current = 1;
  bool _loading = false;   // 是否在加载中
  bool _hasMore = true;    // 是否有下一页
  bool _loadFailed = false;  // 加载下一页是否失败：失败后不再自动加载，等用户点击重试
  String? _openingId;      // 记录当前正在加载的搜索结果（歌曲）ID
  final List<SearchItem> _searchItemList = [];  // 搜索结果
  List<String> _searchHistory = [];
  List<SearchSuggestItem> _searchSuggest = [];
  final db = AppDatabase.instance;

  // 搜索事件
  void _searchHandler(bool clean) async {
    var keyword = _keywordController.text;
    if (keyword.isEmpty) {
      setState(() {
        _searchItemList.clear();
        _loading = false;
      });
      return;
    }

    // 非重新搜索、且正在加载中或没有更多数据，则直接返回
    if (!clean && (_loading || !_hasMore)) return;

    // 若需要清空已搜索到的记录，说明搜索关键词发生变化，需要从第一页开始新查询
    final page = clean ? 1 : _current + 1;
    final p = SearchParams(keyword: keyword, page: page);

    // 刷新 UI，并设置当前正在加载中
    setState(() {
      _loading = true;
      _loadFailed = false;
    });

    // 搜索失败也记录，方便从搜索历史里重新搜索
    if (clean) updateSearchHistory(keyword);

    try {
      var value = await service.search(p);

      // 若当前组件已不再组件树上，则直接返回
      if (!mounted) return;

      setState(() {
        if (clean) _searchItemList.clear();
        _searchItemList.addAll(value.data);
        _current = page;      // 更新当前页码
        _hasMore = value.current * value.pageSize < value.total;  // 若页码 * 页数 < 总量，说明还有数据可请求
      });

      // 等这一帧布局完成后，再检查内容是否填满了屏幕
      // 本质就是在下一帧完成后执行回调函数
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkLoadMore());
    } catch (e) {
      if (!mounted) return;
      // DIO 的异常不用提示，拦截器已经弹窗提示了
      if (e is! DioException) BotToast.showText(text: "搜索失败，请稍后重试");
      setState(() {
        // 重新搜索失败：清空上一次关键词的结果；加载下一页失败：保留已有结果，点击底部重试
        if (clean) _searchItemList.clear();
        _loadFailed = true;
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;     // 请求结束，恢复加载状态
        });
      }
    }
  }

  // 检查是否加载下一页，同时解决边界问题：当搜索结果不足一屏时，主动触发一次滚动事件去查询下一页数据来填充页面内容
  void _checkLoadMore() {
    if (_loadFailed) return;  // 失败后（如触发风控）不自动重试，避免越请求越容易被拦
    if (!_scrollController.hasClients) return;  // ListView 还没显示出来时，没有滚动位置可以读取
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      _searchHandler(false);
    }
  }

  // 单个歌曲点击
  void _onMusicClickHandler(SearchItem detail) {
    final player = Provider.of<PlayerModel>(context, listen: false);
    final downloader = Provider.of<DownloadModel>(context, listen: false);
    final colorScheme = Theme.of(context).colorScheme;

    final music = MusicItem(
      id: detail.id,
      cover: detail.cover,
      name: detail.name,
      duration: detail.duration,
      author: detail.author,
      origin: detail.origin,
    );
    openBottomSheet(context, [
      SheetItem(
        title: Text(
          music.name,
          style: TextStyle(
            color: colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.bold,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
      SheetItem(
        title: const Text('播放'),
        icon: Icon(Icons.music_note, color: colorScheme.primary),
        onPressed: () {
          player.play(music: music);
        },
      ),
      SheetItem(
        title: const Text('下载'),
        icon: Icon(Icons.download, color: colorScheme.primary),
        onPressed: () {
          downloader.download([music]);
        },
      ),
      SheetItem(
        title: const Text('添加到歌单'),
        icon: const Icon(Icons.favorite_border, color: Colors.deepOrange),
        onPressed: () {
          collectToMusicOrder(context, [music]);
        },
      ),
      SheetItem(
        title: const Text('添加到播放列表'),
        icon: Icon(Icons.playlist_add, color: colorScheme.primary),
        onPressed: () {
          player.addPlayerList([music]);
        },
      ),
      SheetItem(
        title: const Text('下一首播放'),
        icon: Icon(Icons.queue_play_next_rounded, color: colorScheme.primary),
        onPressed: () {
          player.addPlayerListToNextPlay([music]);
        },
      ),
    ]);
  }

  @override
  void initState() {
    super.initState();

    // 添加滚动监听器
    _scrollController.addListener(_checkLoadMore);

    getSearchHistory();
    // 输入框选中
    _focusNode.requestFocus();
  }

  // 获取搜索历史
  getSearchHistory() async {
    final list = await getSearchHistoryData();
    if (!mounted) return;
    setState(() {
      _searchHistory = list;
    });
  }

  // 更新搜索历史
  updateSearchHistory(String keyword, {bool isDelete = false}) async {
    await db.managers.searchHistoryEntity
        .filter((f) => f.name.equals(keyword))
        .delete();
    if (!isDelete) {
      await db.managers.searchHistoryEntity.create((o) {
        return o(
          name: keyword,
          createdAt: Value(DateTime.now()),
        );
      });
    }
    await getSearchHistory();
  }

  // 清空搜索历史
  clearSearchHistory() async {
    await db.managers.searchHistoryEntity.delete();
    await getSearchHistory();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _scrollController.dispose();
    _keywordController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Timer? _debounceTimer;
  _onInputChange(String value) {
    // 防抖
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 500), () {
      service.searchSuggest(_keywordController.text).then((list) {
        setState(() {
          _searchSuggest = list;
        });
      });
    });
  }

  // 构建搜索历史
  Widget buildSearchHistory() {

    if (_searchHistory.isEmpty) {
      return const SizedBox();
    }

    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 标题和清空按钮：放在滚动区域外面，滚动时固定不动
        Padding(
          padding: const EdgeInsets.only(left: 10, right: 10, top: 10),
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Text(
                    '搜索历史',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 20),
                tooltip: '删除历史',
                color: colorScheme.onSurfaceVariant,
                onPressed: clearSearchHistory,
              ),
            ],
          ),
        ),
        // 历史关键词：占满剩下的高度，只有这一块滚动
        Expanded(
          child: SingleChildScrollView(
            // 底部留出播放条的高度，最后几行才能滚动到播放条上方
            padding: const EdgeInsets.only(left: 10, right: 10, bottom: 100),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _searchHistory.map((keyword) {
                return InkWell(
                  borderRadius: const BorderRadius.all(Radius.circular(4)),
                  onTap: () {
                    _keywordController.text = keyword;
                    _searchHandler(true);
                  },
                  onLongPress: () {
                    openBottomSheet(
                      context,
                      [
                        SheetItem(
                          title: const Text("删除"),
                          onPressed: () {
                            updateSearchHistory(keyword, isDelete: true);
                          },
                        ),
                      ],
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.only(
                      top: 6,
                      bottom: 6,
                      left: 12,
                      right: 12,
                    ),
                    child: Text(keyword),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );

  }

  // 构建搜索建议
  Widget buildSearchSuggest() {
    return ListView(
      padding: const EdgeInsets.only(bottom: 100),
      children: _searchSuggest.map((item) {
        // 渲染 html
        return ListTile(
          title: Text(item.value),
          onTap: () {
            _keywordController.text = item.value;
            _searchHandler(true);
            _focusNode.unfocus();
          },
        );
      }).toList(),
    );
  }

  Widget buildBody(BuildContext context) {

    if (_focusNode.hasFocus && _searchSuggest.isNotEmpty) {
      return buildSearchSuggest();
    }

    if (_searchItemList.isEmpty) {
      return buildSearchHistory();
    }

    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (notification) {
        _checkLoadMore();
        return false;
      },
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.only(bottom: 100),
        itemCount: _searchItemList.length + 1,
        itemBuilder: (ctx, index) {
          if (_searchItemList.isEmpty) {
            return null;
          }
          if (index == _searchItemList.length) {
            return SizedBox(
              height: 40,
              child: Center(
                child: _loading
                    ? const Text("加载中")
                    : _loadFailed
                        ? TextButton(
                            onPressed: () => _searchHandler(false),
                            child: const Text("加载失败，点击重试"),
                          )
                        : _hasMore
                            ? const SizedBox()
                            : const Text("到底了"),
              ),
            );
          }
          final item = _searchItemList[index];
          String cover = item.cover;
          String name = item.name;
          final List<String> tags = [item.origin.name, item.author, seconds2duration(item.duration)];
          if (cover.startsWith("//")) {
            cover = "http:$cover";
          }

          return ListTile(
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(4.0),
              child: CachedNetworkImage(
                imageUrl: thumbUrl(cover),
                width: 50,
                height: 50,
                fit: BoxFit.cover,
                errorWidget: (context, url, error) => Container(
                  width: 50,
                  height: 50,
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                ),
              ),
            ),
            title: Text(
              name,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
            subtitle: TextTags(tags: tags),
            trailing: _openingId == item.id 
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) 
                : null,
            onTap: () => _onItemTap(item),
          );
        },
      )
    );
  }

  // 点击搜索结果 - 歌曲
  Future<void> _onItemTap(SearchItem item) async {

    // 不为空，说明已经有一条歌曲在加载中，忽略其它点击
    if (_openingId != null) {
      return; 
    }

    // 保存点击的歌曲 ID
    setState(() => _openingId = item.id);

    try {
      final detail = await service.searchDetail(item.id);
      if (!mounted) return;

      // 歌单，则打开歌曲列表页
      if (detail.type == SearchType.order) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => MusicOrderDetail(
              data: MusicOrderItem(
                id: detail.id,
                cover: detail.cover,
                name: detail.name,
                author: detail.author,
                desc: "",
                musicList: detail.musicList ?? [],
              ),
            ),
          ),
        );
      } else {
        _onMusicClickHandler(detail);
      }
    } on DioException {
      // 网络错误：DIO 拦截器已提示，此处不重复处理
    } catch (e) {
      if (!mounted) return;
      BotToast.showText(text: "获取详情失败，请稍后重试");
    } finally {
      if (mounted) setState(() => _openingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: _SearchForm(
          keywordController: _keywordController,
          onSearch: () {
            _searchHandler(true);
          },
          onInput: _onInputChange,
          focusNode: _focusNode,
        ),
        toolbarHeight: 70,
      ),
      body: buildBody(context),
      floatingActionButton: const PlayerView(),
    );
  }
}

class _SearchForm extends StatefulWidget {
  final TextEditingController keywordController;
  final Function() onSearch;
  final Function(String value) onInput;
  final FocusNode focusNode;

  const _SearchForm({
    required this.keywordController,
    required this.onSearch,
    required this.onInput,
    required this.focusNode,
  });

  @override
  State<_SearchForm> createState() => _SearchFormState();
}

class _SearchFormState extends State<_SearchForm> {
  @override
  Widget build(BuildContext context) {
    var navigator = Navigator.of(context);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: widget.keywordController,
              onSubmitted: (value) => widget.onSearch(),
              focusNode: widget.focusNode,
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: "请输入歌曲/歌单名",
                contentPadding: EdgeInsets.only(left: 25, right: 10),
              ),
              onChanged: (value) {
                widget.onInput(value);
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.only(right: 10),
            child: FilledButton(
              child: const Text('取消'),
              onPressed: () {
                navigator.pop();
              },
            ),
          )
        ],
      ),
    );
  }
}

Future<List<String>> getSearchHistoryData() async {
  final db = AppDatabase.instance;
  final list = await db.managers.searchHistoryEntity
      .orderBy((o) => o.createdAt.desc())
      .get();
  return list.map((e) => e.name).toList();
}
