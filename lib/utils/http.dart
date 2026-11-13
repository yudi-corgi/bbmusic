import 'package:dio/dio.dart';

/// 创建带统一超时的 Dio 实例
///
/// connectTimeout：建立连接的最长等待时间
/// receiveTimeout：两次收到数据之间的最长间隔，不是整个请求的总时长，
///                 所以下载大文件时只要数据一直在传，就不会超时
Dio createDio() {

  return Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
  ));

}
