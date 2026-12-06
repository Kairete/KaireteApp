import 'package:kairete/features/blog/utils/blog_change_signal.dart';
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:kairete/core/api/xenforo_api.dart';
import 'package:kairete/core/utils/app_toast.dart';
import 'package:kairete/core/utils/content_edit_helper.dart';
import 'package:kairete/features/app_widgets/utils/app_widget_placements.dart';
import 'package:kairete/features/app_widgets/utils/app_widgets_list_mixin.dart';
import 'package:kairete/features/blog/models/blog_entry.dart';
import 'package:kairete/features/blog/models/blog_profile.dart';
import 'package:kairete/features/blog/pages/blog_compose_page.dart';
import 'package:kairete/features/blog/pages/blog_detail_page.dart';
import 'package:kairete/features/blog/pages/blog_list_page.dart';
import 'package:kairete/features/blog/services/blog_service.dart';
import 'package:kairete/features/omnifeed/models/omnifeed_item.dart';
import 'package:kairete/features/omnifeed/services/omnifeed_service.dart';

class BlogListController extends GetxController with AppWidgetsListMixin {
  BlogListController({
    this.filterBlogId,
    this.filterCategoryId,
  });

  final int? filterBlogId;
  final int? filterCategoryId;
  final BlogService _service = BlogService();

  final items = <BlogEntry>[].obs;
  final isLoading = false.obs;
  final errorMessage = ''.obs;
  final blogProfile = Rxn<BlogProfile>();
  final isWatched = false.obs;
  final canWatch = true.obs;
  final watchLoading = false.obs;

  Worker? _blogChangeWorker;

  @override
  void onClose() {
    _blogChangeWorker?.dispose();
    super.onClose();
  }

  @override
  void onInit() {
    super.onInit();
    _blogChangeWorker = ever(BlogChangeSignal.revision, (_) => loadEntries());
    loadEntries();
    if (filterBlogId != null) {
      loadBlogProfile();
    }
  }

  Future<void> loadBlogProfile() async {
    final blogId = filterBlogId;
    if (blogId == null) return;
    try {
      final profile = await _service
          .fetchBlogProfile(blogId)
          .timeout(const Duration(seconds: 15));
      blogProfile.value = profile;
      isWatched.value = profile.isWatched;
      canWatch.value = profile.canWatch;
    } catch (_) {
      canWatch.value = false;
    }
  }

  Future<void> toggleWatch() async {
    final blogId = filterBlogId;
    if (blogId == null || !canWatch.value || watchLoading.value) return;
    watchLoading.value = true;
    final stop = isWatched.value;
    try {
      final watched = await _service.watchBlog(blogId, stop: stop);
      isWatched.value = watched;
      AppToast.success(watched ? 'Blog seguito.' : 'Watch rimosso.');
    } on BlogException catch (e) {
      AppToast.error(AppToast.mapApiError(e.message));
    } on DioException catch (e) {
      AppToast.error(XenforoApi.connectionMessage(e));
    } catch (_) {
      AppToast.error('Impossibile aggiornare il watch.');
    } finally {
      watchLoading.value = false;
    }
  }

  Future<void> loadEntries() async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final list = await _service
          .fetchEntries(
            blogId: filterBlogId,
            categoryId: filterCategoryId,
          )
          .timeout(const Duration(seconds: 25));
      items.value = list;
      await loadAppWidgets(
        AppWidgetPlacements.blogEntries,
        contextId: filterBlogId,
        forceRefresh: true,
      );
    } on TimeoutException {
      errorMessage.value =
          'Il blog impiega troppo tempo. Controlla la rete e riprova.';
    } on BlogException catch (e) {
      errorMessage.value = e.message;
    } on DioException catch (e) {
      errorMessage.value = XenforoApi.connectionMessage(e);
    } catch (_) {
      errorMessage.value = 'Impossibile caricare i blog.';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> refreshAll() async {
    await Future.wait([
      loadEntries(),
      if (filterBlogId != null) loadBlogProfile(),
    ]);
  }

  Future<void> react(BlogEntry entry, {int reactionId = 1}) async {
    try {
      final action = await _service.react(
        blogEntryId: entry.blogEntryId,
        authorUserId: entry.author?.userId,
        reactionId: reactionId,
      );
      _bumpScore(entry.blogEntryId, action);
      AppToast.success(
        action == 'delete' ? 'Reazione rimossa.' : 'Reazione inviata.',
      );
      await loadEntries();
    } on BlogException catch (e) {
      AppToast.error(AppToast.mapApiError(e.message));
    }
  }

  void _bumpScore(int entryId, String action) {
    final index = items.indexWhere((entry) => entry.blogEntryId == entryId);
    if (index < 0) return;
    final delta = action == 'delete' ? -1 : 1;
    final current = items[index];
    final next = current.reactionScore + delta;
    items[index] = current.copyWith(reactionScore: next < 0 ? 0 : next);
    items.refresh();
  }

  void openDetail(BlogEntry entry) {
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

  void openCategoryFilter(BlogEntry entry) {
    final categoryId = entry.category?.categoryId;
    if (categoryId == null || categoryId <= 0) return;
    Get.to(
      () => BlogListPage(
        filterCategoryId: categoryId,
        pageTitle: entry.category?.title ?? 'Categoria',
      ),
    );
  }

  Future<void> editEntry(BlogEntry entry) async {
    if (!entry.canEdit) return;
    final updated = await Get.to<bool>(() => BlogComposePage(editEntryId: entry.blogEntryId));
    if (updated == true) await refreshAll();
  }

  Future<void> deleteEntry(BlogEntry entry) async {
    if (!entry.canDelete) return;
    final context = Get.context;
    if (context == null) return;
    if (!await confirmDeleteContent(context)) return;
    try {
      await _service.deleteEntry(entry.blogEntryId);
      AppToast.success('Articolo eliminato.');
      await refreshAll();
    } on BlogException catch (e) {
      AppToast.error(AppToast.mapApiError(e.message));
    } on DioException catch (e) {
      AppToast.error(XenforoApi.connectionMessage(e));
    } catch (_) {
      AppToast.error('Impossibile eliminare l\'articolo.');
    }
  }

  Future<void> toggleHighlight(BlogEntry entry) async {
    final blogId = entry.blog?.blogId ?? filterBlogId ?? 0;
    final scope = (entry.highlightScope ?? '').trim().isNotEmpty
        ? entry.highlightScope!.trim()
        : (blogId > 0 ? 'owner:blog:$blogId' : 'admin:blog');
    try {
      final item = OmnifeedItem(
        itemId: OmnifeedItemId.encode(
          OmnifeedItemId.typeBlogPost,
          entry.blogEntryId,
        ),
        contentType: 'ubs_blog_entry',
        contentId: entry.blogEntryId,
        canHighlight: true,
        isHighlighted: entry.isHighlighted,
        highlightScope: scope,
      );
      final highlighted = await OmnifeedService().toggleHighlight(item);
      final index = items.indexWhere((e) => e.blogEntryId == entry.blogEntryId);
      if (index >= 0) {
        items[index] = items[index].copyWith(
          isHighlighted: highlighted,
          canHighlight: true,
          highlightScope: scope,
        );
        final pinned = items.where((e) => e.isHighlighted).toList();
        final rest = items.where((e) => !e.isHighlighted).toList();
        items.assignAll([...pinned, ...rest]);
      }
      AppToast.success(
        highlighted ? 'Fissato in alto sul blog.' : 'Tolto dall\'alto.',
      );
    } on OmnifeedException catch (e) {
      AppToast.error(AppToast.mapApiError(e.message));
    } on DioException catch (e) {
      AppToast.error(XenforoApi.connectionMessage(e));
    } catch (_) {
      AppToast.error('Impossibile aggiornare il pin.');
    }
  }
}
