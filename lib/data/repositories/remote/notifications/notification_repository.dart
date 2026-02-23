import 'package:pet_assistant/main.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/resources/data_state.dart';
import '../../../../core/resources/error_handler.dart';
import '../../../../models/notifications_models.dart';
import '../../../../viewmodels/auth_view_model.dart';

class NotificationRepository {
  final SupabaseClient _supabase;

  NotificationRepository(this._supabase);

  int? get _userId {
    final appUser = navigatorKey.currentContext?.read<AuthViewModel>().appUser;
    return appUser?.id;
  }

  Future<DataState<List<NotificationData>>> getNotifications({
    required int limit,
    DateTime? lastCreatedAt,
  }) async {
    return await ErrorHandler.onNetworkRequest<List<NotificationData>>(
      fetch: () async {
        var query = _supabase
            .from(AppConstants.notificationsView)
            .select()
            .eq('recipient_id', _userId!);

        if (lastCreatedAt != null) {
          query = query.lt('created_at', lastCreatedAt.toIso8601String());
        }

        final response =
            await query.order('created_at', ascending: false).limit(limit);

        return (response as List)
            .map((json) =>
                NotificationData.fromJson(json as Map<String, dynamic>))
            .toList();
      },
    );
  }

  Future<DataState<void>> markAsRead(int notificationId) async {
    return await ErrorHandler.onNetworkRequest<void>(
      fetch: () async {
        await _supabase
            .from(AppConstants.notificationsTable)
            .update({'is_read': true}).eq('id', notificationId);
      },
    );
  }

  Future<DataState<void>> markAllAsRead() async {
    return await ErrorHandler.onNetworkRequest<void>(
      fetch: () async {
        await _supabase
            .from(AppConstants.notificationsTable)
            .update({'is_read': true})
            .eq('recipient_id', _userId!)
            .eq('is_read', false);
      },
    );
  }

  Future<DataState<void>> deleteNotification(int notificationId) async {
    return await ErrorHandler.onNetworkRequest<void>(
      fetch: () async {
        await _supabase
            .from(AppConstants.notificationsTable)
            .delete()
            .eq('id', notificationId)
            .eq('recipient_id', _userId!);
      },
    );
  }
}
