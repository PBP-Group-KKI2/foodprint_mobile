import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:foodprint_mobile/models/article.dart';
import 'package:foodprint_mobile/models/article_comment.dart';
import 'package:foodprint_mobile/screens/article_form_page.dart';
import 'package:foodprint_mobile/services/api_service.dart';
import 'package:foodprint_mobile/services/auth_service.dart';
import 'package:foodprint_mobile/state/article_store.dart';
import 'package:foodprint_mobile/theme/app_theme.dart';
import 'package:foodprint_mobile/theme/learn_theme.dart';
import 'package:foodprint_mobile/utils/date_format.dart';
import 'package:foodprint_mobile/widgets/learn/article_card.dart';
import 'package:foodprint_mobile/widgets/learn/comment_tile.dart';
import 'package:foodprint_mobile/widgets/learn/learn_badges.dart';
import 'package:foodprint_mobile/widgets/learn/reaction_button.dart';
import 'package:foodprint_mobile/widgets/learn/sign_in.dart';

/// Same rules as the website's CommentForm / CommentSerializer.
String? validateComment(String? value) {
  final text = (value ?? '').trim();
  if (text.length < 2) return 'Comment is too short.';
  if (text.length > 1000) return 'Comment must be 1000 characters or fewer.';
  return null;
}

/// One article: the text, Like / Save, and the comments.
/// The author (or staff) also gets Edit and Delete in the ⋮ menu.
///
/// Like and Save change on screen straight away and are put back if the
/// server refuses. Double-tapping the article likes it. When opened from the
/// list, every change is passed to the list's [ArticleStore].
class ArticleDetailPage extends StatelessWidget {
  const ArticleDetailPage({super.key, required this.article});

  /// What the list already knows; the page fetches the latest straight away.
  final Article article;

  @override
  Widget build(BuildContext context) {
    return LearnTheme(child: _ArticleDetailView(article: article));
  }
}

class _ArticleDetailView extends StatefulWidget {
  const _ArticleDetailView({required this.article});

  final Article article;

  @override
  State<_ArticleDetailView> createState() => _ArticleDetailViewState();
}

enum _MenuAction { edit, delete }

/// Text never gets wider than this on tablets.
const double _readingWidth = 720;

class _ArticleDetailViewState extends State<_ArticleDetailView>
    with SingleTickerProviderStateMixin {
  final _commentFormKey = GlobalKey<FormState>();
  final _commentController = TextEditingController();

  late Article _article;
  late Future<List<ArticleComment>> _comments;
  bool _liking = false;
  bool _saving = false;

  /// The list's store, when the page was opened from the list.
  ArticleStore? _store;

  /// The heart that pops over the article on a double tap.
  late final AnimationController _heart = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  late final Animation<double> _heartScale = TweenSequence([
    TweenSequenceItem(
      tween: Tween(
        begin: 0.4,
        end: 1.15,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 35,
    ),
    TweenSequenceItem(tween: Tween(begin: 1.15, end: 1.0), weight: 15),
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 50),
  ]).animate(_heart);
  late final Animation<double> _heartOpacity = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 20),
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 50),
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 30),
  ]).animate(_heart);
  bool _posting = false;
  bool _deleting = false;

  /// Error from the server for the comment box (duplicate, cooldown).
  String? _commentServerError;

  @override
  void initState() {
    super.initState();
    _article = widget.article;
    _store = Provider.of<ArticleStore?>(context, listen: false);
    _comments = ApiService.fetchArticleComments(_article.id);
    _loadArticle();
  }

  @override
  void dispose() {
    _commentController.dispose();
    _heart.dispose();
    super.dispose();
  }

  void _showMessage(String message) => showLearnMessage(context, message);

  /// Shows [article] here and in the list.
  void _setArticle(Article article) {
    if (mounted) setState(() => _article = article);
    _store?.update(article);
  }

  String _messageFor(Object error) =>
      error is ApiException ? error.message : 'Something went wrong: $error';

  /// Fetches the latest article (this also counts the view on the server).
  Future<void> _loadArticle() async {
    try {
      final fresh = await ApiService.fetchArticle(_article.id);
      _setArticle(fresh);
    } catch (error) {
      if (!mounted) return;
      _showMessage(_messageFor(error));
    }
  }

  void _reloadComments() {
    setState(() {
      _comments = ApiService.fetchArticleComments(_article.id);
    });
  }

  Future<void> _refresh() async {
    _reloadComments();
    await _loadArticle();
    try {
      await _comments;
    } catch (_) {
      // Shown in the comment list.
    }
  }

  /// Signs in first when needed. After signing in the article is fetched
  /// again so is_liked / is_favorited / can_manage are for this user.
  Future<bool> _signedIn() async {
    if (AuthService.isLoggedIn) return true;
    if (!await ensureSignedIn(context)) return false;
    await _loadArticle();
    return mounted;
  }

  /// Like and Save work the same way: one request that flips the state and
  /// answers with the updated article. The screen flips first (optimistic
  /// update); if the request fails, the article is put back as it was.
  Future<void> _toggle({required bool like}) async {
    // One request at a time per button.
    if (like ? _liking : _saving) return;
    final wasSignedIn = AuthService.isLoggedIn;
    if (!await _signedIn()) return;
    // A guest who just signed in may have liked or saved this article
    // before (e.g. on the website). The tap meant "like", so don't undo it.
    final alreadyDone = like ? _article.isLiked : _article.isFavorited;
    if (!wasSignedIn && alreadyDone) return;

    final before = _article;
    like ? _liking = true : _saving = true;
    _setArticle(before.withToggled(like: like));
    try {
      _setArticle(
        like
            ? await ApiService.toggleArticleLike(before.id)
            : await ApiService.toggleArticleSave(before.id),
      );
    } catch (error) {
      _setArticle(before);
      if (mounted) _showMessage(_messageFor(error));
    } finally {
      like ? _liking = false : _saving = false;
    }
  }

  /// Double tap on the article: like it (never un-like), with a heart.
  Future<void> _likeByDoubleTap() async {
    if (AuthService.isLoggedIn) _heart.forward(from: 0);
    if (AuthService.isLoggedIn && _article.isLiked) return;
    await _toggle(like: true);
  }

  Future<void> _postComment() async {
    if (_posting) return;
    _commentServerError = null;
    if (!_commentFormKey.currentState!.validate()) return;

    setState(() => _posting = true);
    try {
      await ApiService.postArticleComment(
        _article.id,
        _commentController.text.trim(),
      );
      if (!mounted) return;
      _commentController.clear();
      FocusScope.of(context).unfocus();
      _reloadComments();
      _setArticle(_article.copyWith(commentCount: _article.commentCount + 1));
      _showMessage('Comment posted.');
    } on ApiValidationException catch (error) {
      // e.g. "You just posted this comment."
      _showCommentError(error.fieldErrors['content'] ?? error.message);
    } on ApiException catch (error) {
      if (error.statusCode == 429) {
        // "Please wait 30 seconds between comments."
        _showCommentError(error.message);
      } else if (mounted) {
        _showMessage(error.message);
        if (error.needsLogin) setState(() {}); // shows the log-in notice
      }
    } catch (error) {
      if (mounted) _showMessage(_messageFor(error));
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  /// Shows a server error under the comment box, like a validator would.
  void _showCommentError(String message) {
    if (!mounted) return;
    _commentServerError = message;
    _commentFormKey.currentState!.validate();
  }

  Future<void> _edit() async {
    final updated = await Navigator.push<Article>(
      context,
      MaterialPageRoute(
        builder: (context) => ArticleFormPage(article: _article),
      ),
    );
    if (updated == null || !mounted) return;
    _setArticle(updated);
    _showMessage('Article updated.');
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _DeleteDialog(title: _article.title),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deleting = true);
    try {
      await ApiService.deleteArticle(_article.id);
      _store?.remove(_article.id);
      if (!mounted) return;
      _showMessage('Article deleted.');
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      setState(() => _deleting = false);
      _showMessage(_messageFor(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final article = _article;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Article'),
        actions: [
          if (article.canManage && AuthService.isLoggedIn)
            PopupMenuButton<_MenuAction>(
              tooltip: 'Manage article',
              enabled: !_deleting,
              onSelected: (action) =>
                  action == _MenuAction.edit ? _edit() : _delete(),
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: _MenuAction.edit,
                  child: ListTile(
                    leading: Icon(Icons.edit_outlined),
                    title: Text('Edit article'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                PopupMenuItem(
                  value: _MenuAction.delete,
                  child: ListTile(
                    leading: Icon(
                      Icons.delete_outline,
                      color: LearnColors.danger,
                    ),
                    title: Text(
                      'Delete article',
                      style: TextStyle(color: LearnColors.danger),
                    ),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
        ],
        bottom: _deleting
            ? const PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(minHeight: 2),
              )
            : null,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final side = width > _readingWidth + 40
              ? (width - _readingWidth) / 2
              : 20.0;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: EdgeInsets.fromLTRB(side, 20, side, 40),
              children: [
                _buildArticle(article),
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 12),
                _buildReactions(),
                const SizedBox(height: 12),
                const Divider(),
                const SizedBox(height: 24),
                _buildComments(),
              ],
            ),
          );
        },
      ),
    );
  }

  /// The article itself. Double-tap anywhere on it to like it.
  Widget _buildArticle(Article article) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onDoubleTap: _likeByDoubleTap,
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: LearnBadge(article.categoryLabel),
              ),
              const SizedBox(height: 12),
              ArticleTitleHero(article: article, style: LearnText.articleTitle),
              const SizedBox(height: 12),
              AuthorLine(
                prefix: 'By ',
                author: article.author,
                role: article.authorRoleLabel,
              ),
              const SizedBox(height: 4),
              Text(
                [
                  formatDate(article.createdAt),
                  plural(article.views, 'view'),
                  if (article.wasEdited) 'edited',
                ].join(' · '),
                style: LearnText.small,
              ),
              if (article.summary.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  article.summary,
                  style: const TextStyle(
                    fontSize: 18,
                    height: 1.5,
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              for (final paragraph in article.paragraphs)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(paragraph, style: LearnText.article),
                ),
            ],
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: FadeTransition(
                  opacity: _heartOpacity,
                  child: ScaleTransition(
                    scale: _heartScale,
                    child: const Icon(
                      Icons.favorite,
                      key: Key('double-tap-heart'),
                      size: 96,
                      color: AppColors.green600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReactions() {
    final article = _article;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: ReactionButton(
                icon: Icons.favorite_border,
                activeIcon: Icons.favorite,
                label: 'Like',
                activeLabel: 'Liked',
                count: article.likeCount,
                active: article.isLiked,
                loading: false,
                onPressed: () => _toggle(like: true),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ReactionButton(
                icon: Icons.bookmark_border,
                activeIcon: Icons.bookmark,
                label: 'Save',
                activeLabel: 'Saved',
                active: article.isFavorited,
                loading: false,
                onPressed: () => _toggle(like: false),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Tip: double-tap the article to like it.',
          style: LearnText.caption,
        ),
        if (!AuthService.isLoggedIn) ...[
          const SizedBox(height: 8),
          const Text(
            'Log in to like or save this article.',
            style: LearnText.caption,
          ),
        ],
      ],
    );
  }

  Widget _buildComments() {
    return FutureBuilder<List<ArticleComment>>(
      future: _comments,
      builder: (context, snapshot) {
        final comments = snapshot.data;
        final children = <Widget>[];

        if (snapshot.connectionState != ConnectionState.done &&
            comments == null) {
          children.add(
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        } else if (snapshot.hasError && comments == null) {
          children.add(
            Row(
              children: [
                Expanded(
                  child: Text(
                    "Couldn't load comments. ${_messageFor(snapshot.error!)}",
                    style: LearnText.small,
                  ),
                ),
                TextButton(
                  onPressed: _reloadComments,
                  child: const Text('Try again'),
                ),
              ],
            ),
          );
        } else if (comments!.isEmpty) {
          children.add(
            const Text(
              'No comments yet. Start the discussion.',
              style: LearnText.small,
            ),
          );
        } else {
          for (final comment in comments) {
            children.add(
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: CommentTile(
                  comment: comment,
                  isAuthor: comment.author == _article.author,
                ),
              ),
            );
          }
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Text(
                  'Comments',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: AppColors.green700,
                  ),
                ),
                const SizedBox(width: 10),
                LearnBadge(
                  '${comments?.length ?? _article.commentCount}',
                  small: true,
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...children,
            const SizedBox(height: 12),
            if (AuthService.isLoggedIn)
              _buildCommentForm()
            else
              _GuestNotice(
                onLogIn: () async {
                  if (await _signedIn()) setState(() {});
                },
              ),
          ],
        );
      },
    );
  }

  Widget _buildCommentForm() {
    return Form(
      key: _commentFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Your comment', style: LearnText.label),
          const SizedBox(height: 6),
          TextFormField(
            controller: _commentController,
            enabled: !_posting,
            minLines: 3,
            maxLines: 6,
            maxLength: 1000,
            style: LearnText.input,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Share a tip or ask a question',
              counterText: '',
            ),
            onChanged: (_) => _commentServerError = null,
            validator: (value) => _commentServerError ?? validateComment(value),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _posting ? null : _postComment,
            child: Text(_posting ? 'Posting…' : 'Post comment'),
          ),
        ],
      ),
    );
  }
}

/// Shown instead of the comment box when nobody is signed in.
class _GuestNotice extends StatelessWidget {
  const _GuestNotice({required this.onLogIn});

  final VoidCallback onLogIn;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.all(Radius.circular(10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.lock_outline, size: 18, color: AppColors.inkSoft),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Log in to join the discussion.',
                  style: TextStyle(fontSize: 14, color: AppColors.ink),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onLogIn, child: const Text('Log in')),
        ],
      ),
    );
  }
}

/// The website's delete confirmation, word for word.
class _DeleteDialog extends StatelessWidget {
  const _DeleteDialog({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      // Wide enough for both buttons side by side on a 375pt phone.
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      title: const Text('Delete this article?'),
      titleTextStyle: LearnText.cardTitle.copyWith(color: LearnColors.danger),
      content: Text.rich(
        TextSpan(
          children: [
            const TextSpan(text: '“'),
            TextSpan(
              text: title,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            const TextSpan(
              text:
                  '” will be permanently deleted, along with its comments, '
                  'likes, and saves. This cannot be undone.',
            ),
          ],
        ),
      ),
      // Same order as the website: the destructive action first.
      actionsAlignment: MainAxisAlignment.start,
      actions: [
        FilledButton(
          style: const ButtonStyle(
            backgroundColor: WidgetStatePropertyAll(LearnColors.danger),
            padding: WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: 18),
            ),
          ),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Yes, delete article'),
        ),
        OutlinedButton(
          style: const ButtonStyle(
            padding: WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: 18),
            ),
          ),
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
