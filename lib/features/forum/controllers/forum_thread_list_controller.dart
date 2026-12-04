import 'dart:async';

import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:kairete/core/api/xenforo_api.dart';
import 'package:kairete/core/api/app_api.dart';
import 'package:kairete/core/utils/app_toast.dart';
import 'package:kairete/features/app_widgets/utils/app_widget_placements.dart';
import 'package:kairete/features/app_widgets/utils/app_widgets_list_mixin.dart';
import 'package:kairete/features/blog/models/blog_entry.dart';
import 'package:kairete/features/blog/pages/blog_detail_page.dart';
import 'package:kairete/features/blog/pages/blog_list_page.dart';
import 'package:kairete/features/blog/services/blog_service.dart';
import 'package:kairete/features/forum/models/forum_feed_item.dart';
import 'package:kairete/features/forum/models/forum_thread.dart';
import 'package:kairete/features/forum/pages/thread_create_page.dart';
import 'package:kairete/features/forum/pages/thread_detail_page.dart';
import 'package:kairete/features/forum/services/forum_service.dart';
import 'package:kairete/features/forum/utils/forum_react_guard.dart';

class ForumThreadListController extends GetxController with AppWidgetsListMixin {
  ForumThreadListController({
    required this.forumId,
    required this.forumTitle,
  });

  final int forumId;
  final String forumTitle;
  final ForumService _service = ForumService();
  final BlogService _blogService = BlogService();

  final items = <ForumFeedItem>[].obs;
  final isLoading = false.obs;
  final errorMessage = ''.obs;
  final reactingThreadId = Rxn<int>();
  final reactingBlogEntryId = Rxn<int>();
  final isWatched = false.obs;
  final canWatch = true.obs;
  final watchLoading = false.obs;
  int _loadGeneration = 0;
  bool _closed = false;

  @override
  void onClose() {
    _closed = true;
    _loadGeneration++;
    super.onClose();
  }

  @override
  void onInit() {
    super.onInit();
    loadThreads();
    loadWatchState();
  }

  Future<void> loadWatchState() async {
    try {
      final state = await _service
          .fetchForumWatchState(forumId)
          .timeout(const Duration(seconds: 15));
      isWatched.value = state.isWatched;
      canWatch.value = state.canWatch;
    } catch (_) {
      // Watch is optional; list still works without it.
    }
  }

  Future<void> toggleWatch() async {
    if (!canWatch.value || watchLoading.value) return;
    watchLoading.value = true;
    final stop = isWatched.value;
    try {
      final watched = await _service.watchForum(forumId, stop: stop);
      isWatched.value = watched;
      AppToast.success(watched ? 'Forum seguito.' : 'Watch rimosso.');
    } on ForumException catch (e) {
      AppToast.error(AppToast.mapApiError(e.message));
    } on DioException catch (e) {
      AppToast.error(XenforoApi.connectionMessage(e));
    } catch (_) {
      AppToast.error('Impossibile aggiornare il watch.');
    } finally {
      watchLoading.value = false;
    }
  }

  Future<void> loadThreads() async {
    final generation = ++_loadGeneration;
    bool active() => !_closed && generation == _loadGeneration;
    final sessionUser = AppApi.instance.activeUserId;
    bool valid() => active() && AppApi.instance.activeUserId == sessionUser;
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final result = await _service.fetchForumFeed(
        forumId,
        onProgress: (partial) {
          if (valid() && partial.isNotEmpty) items.value = partial;
        },
      ).timeout(const Duration(seconds: 25));
      if (!valid()) return;
      items.value = result;
      unawaited(_loadSecondaryWidgets());
    } on TimeoutException {
      if (!valid()) return;
      errorMessage.value =
          'Il caricamento impiega troppo tempo. Controlla la rete e riprova.';
    } on ForumException catch (e) {
      if (!valid()) return;
      errorMessage.value = e.message;
    } on DioException catch (e) {
      if (!valid()) return;
      errorMessage.value = XenforoApi.connectionMessage(e);
    } catch (_) {
      if (valid()) errorMessage.value = 'Impossibile caricare le discussioni.';
    } finally {
      if (active()) {
        _loadGeneration++;
        isLoading.value = false;
      }
    }
  }

  Future<void> _loadSecondaryWidgets() async {
    try {
      await loadAppWidgets(
        AppWidgetPlacements.forumThreads,
        contextId: forumId,
        forceRefresh: true,
      );
    } catch (_) {
      // Optional widgets must not fail the discussion list.
    }
  }

  Future<void> react(ForumThread thread, {int reactionId = 1}) async {
    final postId = thread.firstPostId;
    if (postId == null || postId <= 0) {
      ForumReactGuard.notifyBlocked('Post non disponibile.');
      return;
    }

    final userId = await ForumReactGuard.currentUserId();
    final blocked = ForumReactGuard.blockMessage(
      userId: userId,
      contentAuthorId: thread.author?.userId,
    );
    if (blocked != null) {
      ForumReactGuard.notifyBlocked(blocked);
      return;
    }

    if (reactingThreadId.value == thread.threadId) return;
    reactingThreadId.value = thread.threadId;
    try {
      final action = await _service.reactToPost(
        postId: postId,
        reactionId: reactionId,
      );
      await loadThreads();
      ForumReactGuard.notifySuccess(
        action == 'delete' ? 'Reazione rimossa.' : 'Reazione inviata.',
      );
    } on ForumException catch (e) {
      ForumReactGuard.notifyError(e.message);
    } on DioException catch (e) {
      ForumReactGuard.notifyError(XenforoApi.connectionMessage(e));
    } finally {
      reactingThreadId.value = null;
    }
  }

  Future<void> reactBlog(BlogEntry entry, {int reactionId = 1}) async {
    if (reactingBlogEntryId.value == entry.blogEntryId) return;
    reactingBlogEntryId.value = entry.blogEntryId;
    try {
      final action = await _blogService.react(
        blogEntryId: entry.blogEntryId,
        authorUserId: entry.author?.userId,
        reactionId: reactionId,
      );
      await loadThreads();
      ForumReactGuard.notifySuccess(
        action == 'delete' ? 'Reazione rimossa.' : 'Reazione inviata.',
      );
    } on BlogException catch (e) {
      ForumReactGuard.notifyError(e.message);
    } on DioException catch (e) {
      ForumReactGuard.notifyError(XenforoApi.connectionMessage(e));
    } finally {
      reactingBlogEntryId.value = null;
    }
  }

  void openDetail(ForumThread thread) {
    Get.to(
      () => ThreadDetailPage(
        threadId: thread.threadId,
        forumTitle: forumTitle,
      ),
    );
  }

  /// Continua / tap su card blog → articolo blog (non thread forum).
  void openBlogDetail(BlogEntry entry) {
    Get.to(() => BlogDetailPage(entryId: entry.blogEntryId));
  }

  void openBlogFilter(BlogEntry entry) {
    final blogId = entry.blog?.blogId;
    if (blogId == null || blogId <= 0) return;
    Get.to(
      () => BlogListPage(
        filterBlogId: blogId,
        pageTitle: entry.blog?.title ?? 'Blog',
      ),
    );
  }

  Future<void> openCreate() async {
    final created = await Get.to<bool>(
      () => ThreadCreatePage(
        forumId: forumId,
        forumTitle: forumTitle,
      ),
    );
    if (created == true) {
      await loadThreads();
    }
  }
}
