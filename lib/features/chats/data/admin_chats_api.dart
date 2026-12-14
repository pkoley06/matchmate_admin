import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_providers.dart';
import '../domain/admin_chat_models.dart';

final adminChatsApiProvider = Provider<AdminChatsApi>(
  (ref) => AdminChatsApi(ref.watch(apiDioProvider)),
);

/// `/api/v1/admin/chats` — the chat security log and MateEazy Team messaging.
class AdminChatsApi {
  AdminChatsApi(this._dio);

  final Dio _dio;

  static const _base = '/api/v1/admin/chats';

  /// Person-to-person conversations, or with [team] the Team inbox.
  Future<AdminPageOf<AdminChat>> list({
    String? search,
    bool team = false,
    int page = 0,
  }) async {
    try {
      final r = await _dio.get<Map<String, dynamic>>(
        _base,
        queryParameters: {
          'team': team,
          'page': page,
          'size': 20,
          if (search != null && search.isNotEmpty) 'search': search,
        },
      );
      return AdminPageOf.fromJson(r.data!, AdminChat.fromJson);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// Newest first; page 0 is the latest 50.
  Future<AdminPageOf<AdminChatMessage>> messages(
    String conversationId, {
    int page = 0,
  }) async {
    try {
      final r = await _dio.get<Map<String, dynamic>>(
        '$_base/$conversationId/messages',
        queryParameters: {'page': page, 'size': 50},
      );
      return AdminPageOf.fromJson(r.data!, AdminChatMessage.fromJson);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<AdminWelcomeTemplate>> welcome() async {
    try {
      final r = await _dio.get<List<dynamic>>('$_base/welcome');
      return (r.data ?? const [])
          .map((e) => AdminWelcomeTemplate.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<AdminWelcomeTemplate> saveWelcome(AdminWelcomeTemplate t) async {
    try {
      final r = await _dio.put<Map<String, dynamic>>(
        '$_base/welcome/${t.role}',
        data: {
          'content': t.content,
          'buttonLabel': t.buttonLabel,
          'actionRoute': t.actionRoute,
          'enabled': t.enabled,
        },
      );
      return AdminWelcomeTemplate.fromJson(r.data!);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// Sends [content] as the MateEazy Team; returns how many people get it.
  Future<int> sendAsTeam({
    required String content,
    bool all = false,
    List<String> userIds = const [],
    String? actionRoute,
    String? actionLabel,
  }) async {
    try {
      final r = await _dio.post<Map<String, dynamic>>(
        '$_base/team',
        data: {
          'content': content,
          'all': all,
          'userIds': userIds,
          'actionRoute': ?actionRoute,
          'actionLabel': ?actionLabel,
        },
      );
      return (r.data?['recipients'] as num?)?.toInt() ?? 0;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
