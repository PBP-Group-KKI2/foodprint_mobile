import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/models/article.dart';
import 'package:foodprint_mobile/screens/article_detail_page.dart';
import 'package:foodprint_mobile/screens/article_form_page.dart';
import 'package:foodprint_mobile/services/api_service.dart';
import 'package:foodprint_mobile/services/auth_service.dart';
import 'package:foodprint_mobile/theme/app_theme.dart';
import 'package:foodprint_mobile/theme/learn_theme.dart';
import 'package:foodprint_mobile/widgets/learn/article_card.dart';
import 'package:foodprint_mobile/widgets/learn/learn_badges.dart';
import 'package:foodprint_mobile/widgets/learn/learn_state_view.dart';
import 'package:foodprint_mobile/widgets/learn/sign_in.dart';
import 'package:foodprint_mobile/widgets/left_drawer.dart';

/// Educational Hub: every article (or only the saved ones), with search,
/// topic chips and "Write an article".
class ArticlesPage extends StatelessWidget {
  const ArticlesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const LearnTheme(child: _ArticlesView());
  }
}

class _ArticlesView extends StatefulWidget {
  const _ArticlesView();

  @override
  State<_ArticlesView> createState() => _ArticlesViewState();
}

class _ArticlesViewState extends State<_ArticlesView> {
  final _searchController = TextEditingController();

  /// What the list is filtered by right now (the search text only applies
  /// once the user presses Search).
  bool _showSaved = false;
  String _query = '';
  String? _category;
  late Future<List<Article>> _articles;

  bool get _hasFilters => _query.isNotEmpty || _category != null;

  @override
  void initState() {
    super.initState();
    _articles = _fetch();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<Article>> _fetch() => _showSaved
      ? ApiService.fetchSavedArticles(search: _query, category: _category)
      : ApiService.fetchArticles(search: _query, category: _category);

  void _reload() {
    setState(() {
      _articles = _fetch();
    });
  }

  Future<void> _refresh() async {
    _reload();
    try {
      await _articles;
    } catch (_) {
      // The FutureBuilder shows the error; nothing else to do here.
    }
  }

  void _search() {
    FocusScope.of(context).unfocus();
    _query = _searchController.text.trim();
    _reload();
  }

  void _selectCategory(String? category) {
    _category = category;
    _reload();
  }

  void _clearFilters() {
    _searchController.clear();
    _query = '';
    _category = null;
    _reload();
  }

  Future<void> _showTab({required bool saved}) async {
    if (saved == _showSaved) return;
    // Saved articles belong to an account.
    if (saved && !await ensureSignedIn(context)) return;
    if (!mounted) return;
    _showSaved = saved;
    _reload();
  }

  /// Called by the drawer after signing in or out.
  void _onAuthChanged() {
    if (!AuthService.isLoggedIn) _showSaved = false;
    _reload();
  }

  Future<void> _openArticle(Article article) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ArticleDetailPage(article: article),
      ),
    );
    // Likes, saves, comments or the article itself may have changed.
    if (mounted) _reload();
  }

  Future<void> _write() async {
    if (!await ensureSignedIn(context) || !mounted) return;
    final created = await Navigator.push<Article>(
      context,
      MaterialPageRoute(builder: (context) => const ArticleFormPage()),
    );
    if (!mounted) return;
    if (created == null) {
      _reload(); // the user may have just signed in
      return;
    }
    showLearnMessage(context, 'Article published.');
    await _openArticle(created);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Educational Hub')),
      drawer: LeftDrawer(onAuthChanged: _onAuthChanged),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<Article>>(
          future: _articles,
          builder: (context, snapshot) => CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                sliver: SliverToBoxAdapter(child: _buildHeader()),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                sliver: _buildResults(snapshot),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Educational Hub'),
        const SizedBox(height: 12),
        const Text(
          'Learn to see food waste differently',
          style: LearnText.pageTitle,
        ),
        const SizedBox(height: 8),
        const Text(
          'Guides from citizens, organizations, and officials on telling '
          'food waste types apart, sorting them, and wasting less in the '
          'first place.',
          style: LearnText.small,
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _write, child: const Text('Write an article')),
        const SizedBox(height: 24),
        Align(
          alignment: Alignment.centerLeft,
          child: _HubTabs(
            showSaved: _showSaved,
            onChanged: (saved) => _showTab(saved: saved),
          ),
        ),
        const SizedBox(height: 16),
        _SearchBar(
          controller: _searchController,
          onSearch: _search,
          onClear: () {
            _searchController.clear();
            if (_query.isNotEmpty) {
              _search();
            } else {
              setState(() {}); // hide the clear button
            }
          },
          onChanged: () => setState(() {}),
        ),
        const SizedBox(height: 16),
        _TopicChips(selected: _category, onSelected: _selectCategory),
        const SizedBox(height: 16),
        const Divider(),
      ],
    );
  }

  Widget _buildResults(AsyncSnapshot<List<Article>> snapshot) {
    final loading = snapshot.connectionState != ConnectionState.done;

    // While reloading, keep showing the last list instead of a spinner.
    if (loading && !snapshot.hasData) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    if (!loading && snapshot.hasError) {
      return SliverToBoxAdapter(child: _buildError(snapshot.error!));
    }

    final articles = snapshot.data!;
    if (articles.isEmpty) {
      return SliverToBoxAdapter(child: _buildEmpty());
    }
    return SliverList.list(
      children: [
        Row(
          children: [
            Text(plural(articles.length, 'article'), style: LearnText.small),
            if (loading) ...[
              const SizedBox(width: 12),
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ],
          ],
        ),
        for (final article in articles) ...[
          const SizedBox(height: 16),
          ArticleCard(article: article, onTap: () => _openArticle(article)),
        ],
      ],
    );
  }

  Widget _buildError(Object error) {
    if (error is ApiException && error.needsLogin && _showSaved) {
      return LearnStateView(
        title: 'Log in to see your saved articles',
        message: 'Saved articles are kept in your FoodPrint account.',
        actionLabel: 'Log in',
        onAction: () async {
          if (await ensureSignedIn(context) && mounted) _reload();
        },
      );
    }
    return LearnStateView.error(
      error: error,
      title: "Couldn't load articles",
      onRetry: _reload,
    );
  }

  Widget _buildEmpty() {
    if (_hasFilters) {
      return LearnStateView(
        title: 'No articles match your search',
        message: 'Try another word or topic, or clear the filters.',
        actionLabel: 'Clear filters',
        onAction: _clearFilters,
      );
    }
    if (_showSaved) {
      return LearnStateView(
        title: "You haven't saved any articles yet",
        message: 'Tap Save on an article to keep it here for later.',
        actionLabel: 'Browse articles',
        onAction: () => _showTab(saved: false),
      );
    }
    return LearnStateView(
      title: 'No articles yet',
      message: 'Share what you know about food waste with the community.',
      actionLabel: 'Write an article',
      onAction: _write,
    );
  }
}

/// "All articles | Saved" pill tabs.
class _HubTabs extends StatelessWidget {
  const _HubTabs({required this.showSaved, required this.onChanged});

  final bool showSaved;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget tab(String label, bool saved) {
      final selected = saved == showSaved;
      return Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? AppColors.green600 : Colors.transparent,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onChanged(saved),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : AppColors.inkSoft,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: const ShapeDecoration(
        color: AppColors.surface,
        shape: StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          tab('All articles', false),
          const SizedBox(width: 4),
          tab('Saved', true),
        ],
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
    required this.onSearch,
    required this.onClear,
    required this.onChanged,
  });

  final TextEditingController controller;
  final VoidCallback onSearch;
  final VoidCallback onClear;
  final VoidCallback onChanged;

  static const _pillBorder = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(999)),
    borderSide: BorderSide(color: AppColors.line),
  );

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => onSearch(),
            onChanged: (_) => onChanged(),
            style: LearnText.input,
            decoration: InputDecoration(
              hintText: 'Search articles',
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 14,
              ),
              border: _pillBorder,
              enabledBorder: _pillBorder,
              focusedBorder: _pillBorder.copyWith(
                borderSide: const BorderSide(
                  color: AppColors.green600,
                  width: 1.5,
                ),
              ),
              suffixIcon: controller.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: onClear,
                    ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        FilledButton(onPressed: onSearch, child: const Text('Search')),
      ],
    );
  }
}

/// One scrolling row of topics instead of the website's wrapping chips.
class _TopicChips extends StatelessWidget {
  const _TopicChips({required this.selected, required this.onSelected});

  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final topics = <String?, String>{null: 'All topics', ...articleCategories};
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final topic in topics.entries)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(topic.value),
                selected: topic.key == selected,
                onSelected: (_) => onSelected(topic.key),
              ),
            ),
        ],
      ),
    );
  }
}
