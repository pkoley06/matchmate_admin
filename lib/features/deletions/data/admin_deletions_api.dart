import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_providers.dart';

DateTime? _date(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

/// One row of GET /api/v1/admin/deletions/pending.
class PendingDeletion {
  const PendingDeletion({
    required this.userId,
    required this.fullName,
    this.avatarUrl,
    this.email,
    this.phoneNumber,
    this.requestedAt,
    this.purgeAt,
    this.held = false,
    this.holdReason,
    this.suspended = false,
  });

  final String userId;
  final String fullName;
  final String? avatarUrl;
  final String? email;
  final String? phoneNumber;
  final DateTime? requestedAt;
  final DateTime? purgeAt;

  /// Kept by an admin: the nightly purge skips it.
  final bool held;
  final String? holdReason;

  /// A suspended account is never purged either.
  final bool suspended;

  /// "12 days left", "Less than a day left" or "Grace period over".
  String remaining([DateTime? now]) {
    final at = purgeAt;
    if (at == null) return 'No purge date';
    final left = at.difference(now ?? DateTime.now());
    if (left.isNegative) return 'Grace period over';
    if (left.inDays == 0) return 'Less than a day left';
    return left.inDays == 1 ? '1 day left' : '${left.inDays} days left';
  }

  factory PendingDeletion.fromJson(Map<String, dynamic> json) =>
      PendingDeletion(
        userId: json['userId'] as String,
        fullName: (json['fullName'] as String?) ?? 'Unnamed',
        avatarUrl: json['avatarUrl'] as String?,
        email: json['email'] as String?,
        phoneNumber: json['phoneNumber'] as String?,
        requestedAt: _date(json['deletionRequestedAt']),
        purgeAt: _date(json['scheduledPurgeAt']),
        held: json['held'] as bool? ?? false,
        holdReason: json['holdReason'] as String?,
        suspended: json['suspended'] as bool? ?? false,
      );
}

/// One row of GET /api/v1/admin/deletions/deleted. No personal details are
/// kept after a purge.
class DeletedAccount {
  const DeletedAccount({
    required this.userId,
    this.signInMethod,
    this.joinedAt,
    this.requestedAt,
    this.purgedAt,
  });

  final String userId;
  final String? signInMethod;
  final DateTime? joinedAt;
  final DateTime? requestedAt;
  final DateTime? purgedAt;

  factory DeletedAccount.fromJson(Map<String, dynamic> json) => DeletedAccount(
    userId: json['userId'] as String,
    signInMethod: json['primaryAuthProvider'] as String?,
    joinedAt: _date(json['accountCreatedAt']),
    requestedAt: _date(json['deletionRequestedAt']),
    purgedAt: _date(json['purgedAt']),
  );
}

typedef DeletionPage<T> = ({List<T> content, int totalPages});

final adminDeletionsApiProvider = Provider<AdminDeletionsApi>(
  (ref) => AdminDeletionsApi(ref.watch(apiDioProvider)),
);

class AdminDeletionsApi {
  AdminDeletionsApi(this._dio);

  final Dio _dio;

  Future<DeletionPage<PendingDeletion>> pending(int page) =>
      _page('pending', page, PendingDeletion.fromJson);

  Future<DeletionPage<DeletedAccount>> deleted(int page) =>
      _page('deleted', page, DeletedAccount.fromJson);

  Future<void> setHold(
    String userId, {
    required bool held,
    String? reason,
  }) async {
    try {
      await _dio.patch<void>(
        '/api/v1/admin/deletions/$userId/hold',
        data: {'held': held, 'reason': ?reason},
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<DeletionPage<T>> _page<T>(
    String list,
    int page,
    T Function(Map<String, dynamic>) parse,
  ) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/v1/admin/deletions/$list',
        queryParameters: {'page': page, 'size': 20},
      );
      final data = response.data!;
      return (
        content: (data['content'] as List<dynamic>? ?? const [])
            .map((e) => parse(e as Map<String, dynamic>))
            .toList(),
        totalPages: (data['totalPages'] as num?)?.toInt() ?? 1,
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
