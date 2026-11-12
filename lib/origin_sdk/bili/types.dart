import 'package:bbmusic/origin_sdk/bili/utils.dart';
import 'package:bbmusic/origin_sdk/origin_types.dart';
import 'package:bbmusic/utils/clear_html_tags.dart';

/// 签名秘钥
class SignData {
  final String imgKey;
  final String subKey;

  const SignData({required this.imgKey, required this.subKey});

  factory SignData.fromJson(Map<String, dynamic> json) {
    String imgUrl = json['data']['wbi_img']['img_url'];
    String subUrl = json['data']['wbi_img']['sub_url'];
    String imgKey =
        imgUrl.substring(imgUrl.lastIndexOf('/') + 1, imgUrl.lastIndexOf('.'));
    String subKey =
        subUrl.substring(subUrl.lastIndexOf('/') + 1, subUrl.lastIndexOf('.'));
    return SignData(
      imgKey: imgKey,
      subKey: subKey,
    );
  }
}

/// Bilibili 网站 Cookie 中的 b_nut 字段
class BiliBNut {
  final String bNut;
  final String b3;

  const BiliBNut({required this.bNut, required this.b3});
}

/// 签名秘钥
class SpiData {
  final String b3;
  final String b4;

  const SpiData({required this.b3, required this.b4});

  factory SpiData.fromJson(Map<String, dynamic> json) {
    return SpiData(
      b3: json['data']['b_3'],
      b4: json['data']['b_4'],
    );
  }
}

/// 搜索结果
class BiliSearchResponse extends SearchResponse {
  BiliSearchResponse({
    required super.current,
    required super.total,
    required super.pageSize,
    required super.data,
  });
  factory BiliSearchResponse.fromJson(Map<String, dynamic> json) {

    var data = json['data'];
    if (data['v_voucher'] != null) {
       throw Exception('触发了风控，请稍后再试');
    }
    
    var result = data['result'].toList();
    List<BiliSearchItem> itemList = [];
    for (var j in result) {
      if (j['type'] != 'ketang') {
        itemList.add(BiliSearchItem.fromSearchJson(j));
      }
    }
    return BiliSearchResponse(
      current: data['page'],
      total: data['numResults'],
      pageSize: data['pagesize'],
      data: itemList,
    );
  }
}

/// 搜索条目
class BiliSearchItem extends SearchItem {
  const BiliSearchItem({
    required super.id,
    required super.cover,
    required super.name,
    required super.duration,
    required super.author,
    required super.origin,
    super.musicList,
    super.type,
  });
  
  /// 此方法不再使用，原本是用于对搜索结果、结果分 P 列表的解析转化，现在拆分成两个方法：fromSearchJson、fromDetailJson
  factory BiliSearchItem.fromJson(Map<String, dynamic> json) {
    final String aid = json['aid'].toString();
    final String bvid = json['bvid'];
    String id = BiliId(aid: aid, bvid: bvid).decode();

    SearchType? type;
    List<MusicItem> musicList = [];

    // 判断是否为歌单
    if (json['videos'] != null) {
      type = SearchType.order;
      final pages = json['pages'].toList();

      for (var j in pages) {
        final mid = BiliId(
          aid: aid,
          bvid: bvid,
          cid: j['cid']?.toString(),
        ).decode();

        final item = MusicItem(
          id: mid,
          cover: j['first_frame'] ?? "",
          name: j['part'],
          duration: j['duration'],
          author: '',
          origin: OriginType.bili,
        );
        musicList.add(item);
      }
    }
    if (musicList.isNotEmpty) {
      if (json['videos'] > 1) {
        type = SearchType.order;
      } else {
        type = SearchType.music;
        id = musicList[0].id;
      }
    }

    return BiliSearchItem(
      id: id,
      cover: json['pic'],
      name: clearHtmlTags(json['title']),
      duration: json['duration'] is String
          ? duration2seconds(json['duration'])
          : json['duration'],
      author: json['author'] ?? "",
      origin: OriginType.bili,
      type: type,
      musicList: musicList,
    );
  }

  /// 解析「搜索列表」接口里的一项：只有基本信息，没有分 P 列表
  factory BiliSearchItem.fromSearchJson(Map<String, dynamic> json) {
    final String aid = json['aid'].toString();
    final String bvid = json['bvid'];

    return BiliSearchItem(
      id: BiliId(aid: aid, bvid: bvid).decode(),
      cover: json['pic'],
      // 标题里带有关键词高亮用的 HTML 标签
      name: clearHtmlTags(json['title']),
      // 搜索接口的时长是 "分:秒" 格式的字符串
      duration: json['duration'] is String
          ? duration2seconds(json['duration'])
          : json['duration'],
      author: json['author'] ?? "",
      origin: OriginType.bili,
      musicList: [],
    );
  }

  /// 解析「视频详情」接口：带分 P 列表，据此判断是单曲还是歌单
  factory BiliSearchItem.fromDetailJson(Map<String, dynamic> json) {
    final String aid = json['aid'].toString();
    final String bvid = json['bvid'];

    // 每个分 P 是一首歌，歌曲 ID 里要带上这一 P 的 cid
    final List<MusicItem> musicList = [
      for (final p in json['pages'] ?? [])
        MusicItem(
          id: BiliId(aid: aid, bvid: bvid, cid: p['cid']?.toString()).decode(),
          cover: p['first_frame'] ?? "",
          name: p['part'],
          duration: p['duration'],
          author: '',
          origin: OriginType.bili,
        ),
    ];

    // 只有一个分 P 的是单曲，ID 用这一 P 的（带 cid，才能取到播放地址）；
    // 多个分 P 的是歌单，ID 用视频本身的
    final isSingle = musicList.isNotEmpty && json['videos'] <= 1;

    return BiliSearchItem(
      id: isSingle
          ? musicList.first.id
          : BiliId(aid: aid, bvid: bvid).decode(),
      cover: json['pic'],
      name: clearHtmlTags(json['title']),
      duration: json['duration'],
      author: json['author'] ?? "",
      origin: OriginType.bili,
      type: isSingle ? SearchType.music : SearchType.order,
      musicList: musicList,
    );
  }

}

class BiliMusicDetail extends MusicDetail {
  BiliMusicDetail({
    required super.id,
    required super.cover,
    required super.name,
    required super.duration,
    required super.author,
    required super.origin,
    required super.url,
  });

  factory BiliMusicDetail.fromJson(
    String id,
    Map<String, dynamic> json,
  ) {
    return BiliMusicDetail(
      id: id,
      cover: json['first_frame'],
      name: json['part'],
      duration: json['duration'],
      author: '',
      origin: OriginType.bili,
      url: '',
    );
  }
}
