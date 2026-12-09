import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:foodprint_mobile/models/article.dart';
import 'package:foodprint_mobile/services/api_service.dart';
import 'package:foodprint_mobile/services/auth_service.dart';

/// The Educational Hub's shared state: the article list, its filters, and
/// every change made to an article on another screen.
///
/// The list page creates it; the article page gets the same store
/// (through `ChangeNotifierProvider.value`) and reports likes, saves,
/// comments and deletes back, so the list is already up to date when the
/// user goes back, without fetching it again.
class ArticleStore extends ChangeNotifier {
  ArticleStore({this.searchDelay = const Duration(milliseconds: 400)});

  /// How long typing has to pause before the search is sent.
  final Duration searchDelay;

  List<Article>? _articles;
  Object? _error;
  bool _loading = false;
  bool _showSaved = false;
  String _query = '';
  String? _category;

  Timer? _searchTimer;

  /// Increases with every request; an answer for an older number is
  /// out of date (the user has typed or tapped since) and is dropped.
  int _latestRequest = 0;
  bool _disposed = false;

  /// The last list that loaded, kept while a newer one is loading.
  List<Article>? get articles => _articles;
  Object? get error => _error;
  bool get loading => _loading;
  bool get showSaved => _showSaved;
  String get query => _query;
  String? get category => _category;
  bool get hasFilters => _query.isNotEmpty || _category != null;

  Future<void> load() async {
    _searchTimer?.cancel();
    final request = ++_latestRequest;
    _loading = true;
    _error = null;
    _notify();
    try {
      final articles = _showSaved
          ? await ApiService.fetchSavedArticles(
              search: _query,
              category: _category,
            )
          : await ApiService.fetchArticles(search: _query, category: _category);
      if (request != _latestRequest) return;
      _articles = articles;
    } catch (error) {
      if (request != _latestRequest) return;
      _error = error;
    }
    _loading = false;
    _notify();
  }

  /// Called on every keystroke: searches once typing pauses.
  void searchAsYouType(String text) {
    _searchTimer?.cancel();
    _searchTimer = Timer(searchDelay, () => search(text));
  }

  /// Searches straight away (Search button or the keyboard's search key).
  Future<void> search(String text) {
    _query = text.trim();
    return load();
  }

  Future<void> selectCategory(String? category) {
    _category = category;
    return load();
  }

  Future<void> clearFilters() {
    _query = '';
    _category = null;
    return load();
  }

  Future<void> showTab({required bool saved}) {
    _showSaved = saved;
    return load();
  }

  /// After signing in or out: saved articles need an account.
  Future<void> onAuthChanged() {
    if (!AuthService.isLoggedIn) _showSaved = false;
    return load();
  }

  /// Puts the newest copy of [article] into the list.
  void update(Article article) {
    final articles = _articles;
    if (articles == null) return;
    final index = articles.indexWhere((a) => a.id == article.id);
    if (index == -1) return;
    final copy = [...articles];
    // An article un-saved on the Saved tab no longer belongs there.
    if (_showSaved && !article.isFavorited) {
      copy.removeAt(index);
    } else {
      copy[index] = article;
    }
    _articles = copy;
    _notify();
  }

  void remove(int id) {
    final articles = _articles;
    if (articles == null) return;
    _articles = articles.where((a) => a.id != id).toList();
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _searchTimer?.cancel();
    super.dispose();
  }
}
