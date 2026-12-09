import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:foodprint_mobile/models/article.dart';
import 'package:foodprint_mobile/screens/article_detail_page.dart';
import 'package:foodprint_mobile/screens/article_form_page.dart';
import 'package:foodprint_mobile/services/api_service.dart';
import 'package:foodprint_mobile/state/article_store.dart';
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
    return LearnTheme(
      child: ChangeNotifierProvider(
        create: (context) => ArticleStore()..load(),
        child: const _ArticlesView(),
      ),
    );
  }
}

/// From this width (tablets, phones in landscape) the cards sit in two
/// columns.
const double _twoColumnWidth = 720;

/// The content never gets wider than this, so lines stay readable.
const double _maxContentWidth = 1100;

class _ArticlesView extends StatefulWidget {
  const _ArticlesView();

  @override
  State<_ArticlesView> createState() => _ArticlesViewState();
}

class _ArticlesViewState extends State<_ArticlesView> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  ArticleStore get _store => context.read<ArticleStore>();

  void _search() {
    FocusScope.of(context).unfocus();
    _store.search(_searchController.text);
  }

  void _clearFilters() {
    _searchController.clear();
    _store.clearFilters();
  }

  Future<void> _showTab({required bool saved}) async {
    if (saved == _store.showSaved) return;
    // Saved articles belong to an account.
    if (saved && !await ensureSignedIn(context)) return;
    if (!mounted) return;
    _store.showTab(saved: saved);
  }

  Future<void> _openArticle(Article article) async {
    final store = _store;
    await Navigator.push(
      context,
      MaterialPageRoute(
        // The article page shares this store, so likes, saves, comments and
        // deletes show up in the list without loading it again.
        builder: (context) => ChangeNotifierProvider.value(
          value: store,
          child: ArticleDetailPage(article: article),
        ),
      ),
    );
  }

  Future<void> _write() async {
    if (!await ensureSignedIn(context) || !mounted) return;
    final created = await Navigator.push<Article>(
      context,
      MaterialPageRoute(builder: (context) => const ArticleFormPage()),
    );
    if (!mounted) return;
    // A new article, or the user may have just signed in.
    _store.load();
    if (created == null) return;
    showLearnMessage(context, 'Article published.');
    await _openArticle(created);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ArticleStore>();
    return Scaffold(
      appBar: AppBar(title: const Text('Educational Hub')),
      drawer: LeftDrawer(onAuthChanged: store.onAuthChanged),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final columns = width >= _twoColumnWidth ? 2 : 1;
          final side = width > _maxContentWidth + 40
              ? (width - _maxContentWidth) / 2
              : 20.0;
          return RefreshIndicator(
            onRefresh: store.load,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(side, 20, side, 0),
                  sliver: SliverToBoxAdapter(
                    child: _buildHeader(store, wide: columns > 1),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(side, 16, side, 32),
                  sliver: _buildResults(store, columns),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(ArticleStore store, {required bool wide}) {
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
        // Full width on phones, like the website's mobile layout.
        Align(
          alignment: Alignment.centerLeft,
          widthFactor: wide ? null : 1,
          child: SizedBox(
            width: wide ? null : double.infinity,
            child: FilledButton(
              onPressed: _write,
              child: const Text('Write an article'),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Align(
          alignment: Alignment.centerLeft,
          child: _HubTabs(
            showSaved: store.showSaved,
            onChanged: (saved) => _showTab(saved: saved),
          ),
        ),
        const SizedBox(height: 16),
        _SearchBar(
          controller: _searchController,
          onSearch: _search,
          onClear: () {
            _searchController.clear();
            if (store.query.isNotEmpty) {
              _search();
            } else {
              setState(() {}); // hide the clear button
            }
          },
          onChanged: (text) {
            setState(() {}); // show or hide the clear button
            store.searchAsYouType(text);
          },
        ),
        const SizedBox(height: 16),
        _TopicChips(selected: store.category, onSelected: store.selectCategory),
        const SizedBox(height: 16),
        const Divider(),
      ],
    );
  }

  Widget _buildResults(ArticleStore store, int columns) {
    final articles = store.articles;

    // While reloading, keep showing the last list instead of a spinner.
    if (articles == null && store.error == null) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    if (!store.loading && store.error != null) {
      return SliverToBoxAdapter(child: _buildError(store));
    }
    if (articles == null) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }
    if (articles.isEmpty) {
      return SliverToBoxAdapter(child: _buildEmpty(store));
    }

    Widget card(Article article) =>
        ArticleCard(article: article, onTap: () => _openArticle(article));

    return SliverList.list(
      children: [
        Row(
          children: [
            Text(plural(articles.length, 'article'), style: LearnText.small),
            if (store.loading) ...[
              const SizedBox(width: 12),
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ],
          ],
        ),
        for (var i = 0; i < articles.length; i += columns) ...[
          const SizedBox(height: 16),
          if (columns == 1)
            card(articles[i])
          else
            // Two cards side by side, as tall as the taller one.
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: card(articles[i])),
                  const SizedBox(width: 16),
                  Expanded(
                    child: i + 1 < articles.length
                        ? card(articles[i + 1])
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildError(ArticleStore store) {
    final error = store.error!;
    if (error is ApiException && error.needsLogin && store.showSaved) {
      return LearnStateView(
        title: 'Log in to see your saved articles',
        message: 'Saved articles are kept in your FoodPrint account.',
        actionLabel: 'Log in',
        onAction: () async {
          if (await ensureSignedIn(context) && mounted) store.load();
        },
      );
    }
    return LearnStateView.error(
      error: error,
      title: "Couldn't load articles",
      onRetry: store.load,
    );
  }

  Widget _buildEmpty(ArticleStore store) {
    if (store.hasFilters) {
      return LearnStateView(
        title: 'No articles match your search',
        message: 'Try another word or topic, or clear the filters.',
        actionLabel: 'Clear filters',
        onAction: _clearFilters,
      );
    }
    if (store.showSaved) {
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
  final ValueChanged<String> onChanged;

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
            onChanged: onChanged,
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
