import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter/material.dart';

import 'package:foodprint_mobile/models/article.dart';
import 'package:foodprint_mobile/screens/article_detail_page.dart';
import 'package:foodprint_mobile/screens/article_form_page.dart';
import 'package:foodprint_mobile/screens/articles_page.dart';
import 'package:foodprint_mobile/screens/login_page.dart';
import 'package:foodprint_mobile/services/auth_service.dart';
import 'package:foodprint_mobile/state/article_store.dart';
import 'package:foodprint_mobile/theme/app_theme.dart';
import 'package:foodprint_mobile/widgets/learn/learn_state_view.dart';

import 'article_api_test.dart' show jsonResponse, signIn;
import 'article_model_test.dart' show articleJson;

const _articles = '/api/v1/learn/articles/';

/// A tiny in-memory Educational Hub API for the screens to talk to.
class FakeHub {
  final requests = <http.Request>[];
  Map<String, dynamic> article = articleJson({
    'is_liked': false,
    'like_count': 3,
    'can_manage': false,
  });
  final comments = <Map<String, dynamic>>[
    {
      'id': 1,
      'author': 'sample_org',
      'content': 'Happy to answer questions here.',
      'created_at': '2026-10-12T07:05:00Z',
    },
  ];

  /// How the article looks to the user once they sign in.
  Map<String, dynamic> afterSignIn = const {};

  /// Lets a test answer one kind of request differently.
  http.Response? Function(http.Request request)? override;

  /// When set, answers wait for it: lets a test look at the screen while a
  /// request is still on its way.
  Future<void>? gate;

  Iterable<http.Request> sent(String method, String path) => requests.where(
    (request) => request.method == method && request.url.path == path,
  );

  Future<http.Response> handle(http.Request request) async {
    requests.add(request);
    if (gate != null) await gate;
    final custom = override?.call(request);
    if (custom != null) return custom;

    final path = request.url.path;
    switch ((request.method, path)) {
      case ('GET', _articles):
        return jsonResponse([article]);
      case ('GET', '${_articles}7/'):
        return jsonResponse(article);
      case ('POST', '${_articles}7/like/'):
        final liked = !(article['is_liked'] as bool);
        article = {
          ...article,
          'is_liked': liked,
          'like_count': (article['like_count'] as int) + (liked ? 1 : -1),
        };
        return jsonResponse(article);
      case ('GET', '${_articles}7/comments/'):
        return jsonResponse(comments);
      case ('POST', '${_articles}7/comments/'):
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final comment = {
          'id': comments.length + 1,
          'author': AuthService.username,
          'content': body['content'],
          'created_at': DateTime.now().toUtc().toIso8601String(),
        };
        comments.add(comment);
        return jsonResponse(comment, 201);
      case ('DELETE', '${_articles}7/'):
        return jsonResponse(null, 204);
      case ('POST', '/api/v1/auth/login/'):
        // After signing in, the article is fetched again for this user.
        article = {...article, ...afterSignIn};
        return jsonResponse({
          'token': 'abc123',
          'username': 'reader',
          'is_staff': false,
        });
    }
    return jsonResponse({'detail': 'Not found.'}, 404);
  }
}

/// A widget test whose HTTP calls all go to a [FakeHub].
void hubTest(
  String description,
  Future<void> Function(WidgetTester tester, FakeHub hub) body,
) {
  testWidgets(description, (tester) async {
    // A tall phone, so whole pages are built without scrolling.
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(AuthService.clear);

    final hub = FakeHub();
    await http.runWithClient(
      () => body(tester, hub),
      () => MockClient(hub.handle),
    );
  });
}

Future<void> show(WidgetTester tester, Widget page) async {
  await tester.pumpWidget(MaterialApp(theme: appTheme, home: page));
  await tester.pumpAndSettle();
}

Future<void> openDetail(WidgetTester tester, FakeHub hub) =>
    show(tester, ArticleDetailPage(article: Article.fromJson(hub.article)));

/// Shows [page] on top of an empty page, so it can be left with Back.
Future<void> pushPage(WidgetTester tester, Widget page) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: appTheme,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => page),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<void> doubleTap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 50));
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Fills the article form with a valid title, topic and text.
Future<void> fillArticleForm(WidgetTester tester) async {
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.first, 'Composting rice at home');
  await tester.enterText(
    fields.last,
    'Cooked rice can go in a hot compost bin.\n\n'
    'Keep it covered so it does not attract pests.',
  );
  await tester.tap(find.byType(DropdownButtonFormField<String>));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Composting').last);
  await tester.pumpAndSettle();
}

void main() {
  group('article list', () {
    hubTest('shows the articles from the API', (tester, hub) async {
      await show(tester, const ArticlesPage());

      expect(find.text('Learn to see food waste differently'), findsOneWidget);
      expect(find.text('1 article'), findsOneWidget);
      expect(find.text('How to tell compostable scraps apart'), findsOneWidget);
      expect(find.text('12 Oct 2026 · 3 likes · 2 comments'), findsOneWidget);
    });

    hubTest('topic chips and search filter the list', (tester, hub) async {
      await show(tester, const ArticlesPage());

      // The topics scroll sideways; swipe until Composting is on screen.
      final composting = find.widgetWithText(ChoiceChip, 'Composting');
      await tester.dragUntilVisible(
        composting,
        find.byWidgetPredicate(
          (w) => w is ListView && w.scrollDirection == Axis.horizontal,
        ),
        const Offset(-150, 0),
      );
      await tester.tap(composting);
      await tester.pumpAndSettle();
      expect(hub.requests.last.url.queryParameters, {'category': 'COMPOSTING'});

      await tester.enterText(find.byType(TextField), 'rice');
      await tester.tap(find.widgetWithText(FilledButton, 'Search'));
      await tester.pumpAndSettle();
      expect(hub.requests.last.url.queryParameters, {
        'q': 'rice',
        'category': 'COMPOSTING',
      });
    });

    hubTest('says when nothing matches and can clear the filters', (
      tester,
      hub,
    ) async {
      hub.override = (request) => request.url.queryParameters.containsKey('q')
          ? jsonResponse([])
          : null;
      await show(tester, const ArticlesPage());

      await tester.enterText(find.byType(TextField), 'nothing');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('No articles match your search'), findsOneWidget);

      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();
      expect(find.text('1 article'), findsOneWidget);
    });

    hubTest('shows an error with Try again', (tester, hub) async {
      var fail = true;
      hub.override = (request) =>
          fail ? jsonResponse({'detail': 'Server is down.'}, 500) : null;
      await show(tester, const ArticlesPage());

      expect(find.byType(LearnStateView), findsOneWidget);
      expect(find.text("Couldn't load articles"), findsOneWidget);
      expect(find.text('Server is down.'), findsOneWidget);

      fail = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('1 article'), findsOneWidget);
    });

    hubTest('searches as you type, once typing pauses', (tester, hub) async {
      await show(tester, const ArticlesPage());
      final loaded = hub.sent('GET', _articles).length;

      for (final text in ['r', 'ri', 'ric', 'rice']) {
        await tester.enterText(find.byType(TextField), text);
        await tester.pump(const Duration(milliseconds: 100));
      }
      // Still typing: nothing sent yet.
      expect(hub.sent('GET', _articles), hasLength(loaded));

      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      final searches = hub.sent('GET', _articles).skip(loaded);
      expect(searches.map((request) => request.url.queryParameters['q']), [
        'rice',
      ]);
    });

    hubTest('likes on the article page show in the list without reloading', (
      tester,
      hub,
    ) async {
      await tester.runAsync(signIn);
      await show(tester, const ArticlesPage());
      expect(find.text('12 Oct 2026 · 3 likes · 2 comments'), findsOneWidget);

      await tester.tap(find.text('How to tell compostable scraps apart'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Like'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('12 Oct 2026 · 4 likes · 2 comments'), findsOneWidget);
      expect(hub.sent('GET', _articles), hasLength(1));
    });

    hubTest('shows two columns of cards on a tablet', (tester, hub) async {
      tester.view.physicalSize = const Size(1024, 1600);
      hub.override = (request) =>
          request.method == 'GET' && request.url.path == _articles
          ? jsonResponse([
              hub.article,
              {...hub.article, 'id': 8, 'title': 'Sorting at the market'},
            ])
          : null;
      await show(tester, const ArticlesPage());

      final first = tester.getTopLeft(
        find.text('How to tell compostable scraps apart'),
      );
      final second = tester.getTopLeft(find.text('Sorting at the market'));
      expect(second.dy, first.dy);
      expect(second.dx, greaterThan(first.dx));
    });

    hubTest('Saved and Write ask a guest to log in', (tester, hub) async {
      await show(tester, const ArticlesPage());

      await tester.tap(find.text('Saved'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Write an article'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
    });
  });

  group('article detail', () {
    hubTest('guest sees the article and log-in prompts', (tester, hub) async {
      await openDetail(tester, hub);

      expect(find.text('Second paragraph.'), findsOneWidget);
      expect(find.text('Log in to like or save this article.'), findsOneWidget);
      expect(find.text('Log in to join the discussion.'), findsOneWidget);
      expect(find.text('Happy to answer questions here.'), findsOneWidget);
      expect(find.text('Author'), findsOneWidget);
      expect(find.byTooltip('Manage article'), findsNothing);
      // Opening the page asks for the article, which counts a view.
      expect(hub.sent('GET', '${_articles}7/'), hasLength(1));

      await tester.tap(find.text('Like'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(hub.sent('POST', '${_articles}7/like/'), isEmpty);
    });

    hubTest('signing in to like keeps an earlier like', (tester, hub) async {
      // This account already liked the article on the website.
      hub.afterSignIn = {'is_liked': true, 'like_count': 4};
      await openDetail(tester, hub);

      await tester.tap(find.text('Like'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'reader');
      await tester.enterText(find.byType(TextFormField).last, 'secret');
      await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsNothing);
      expect(hub.sent('POST', '${_articles}7/like/'), isEmpty);
      expect(find.text('Liked'), findsOneWidget);
    });

    hubTest('signed-in user can like an article', (tester, hub) async {
      await tester.runAsync(signIn);
      await openDetail(tester, hub);

      await tester.tap(find.text('Like'));
      await tester.pumpAndSettle();

      expect(hub.sent('POST', '${_articles}7/like/'), hasLength(1));
      expect(find.text('Liked'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
    });

    hubTest('a like shows at once and is put back if the server refuses', (
      tester,
      hub,
    ) async {
      await tester.runAsync(signIn);
      await openDetail(tester, hub);
      final answer = Completer<void>();
      hub.gate = answer.future;
      hub.override = (request) => request.method == 'POST'
          ? jsonResponse({'detail': 'Server is down.'}, 500)
          : null;

      await tester.tap(find.text('Like'));
      await tester.pump();
      await tester.pump();
      // The server hasn't answered yet, but the like is already shown.
      expect(find.text('Liked'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);

      answer.complete();
      await tester.pumpAndSettle();
      expect(find.text('Liked'), findsNothing);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('Server is down.'), findsOneWidget);
    });

    hubTest('double-tapping the article likes it, but never un-likes', (
      tester,
      hub,
    ) async {
      await tester.runAsync(signIn);
      await openDetail(tester, hub);

      await doubleTap(tester, find.text('Second paragraph.'));
      expect(hub.sent('POST', '${_articles}7/like/'), hasLength(1));
      expect(find.text('Liked'), findsOneWidget);

      await doubleTap(tester, find.text('Second paragraph.'));
      expect(hub.sent('POST', '${_articles}7/like/'), hasLength(1));
      expect(find.text('Liked'), findsOneWidget);
    });

    hubTest('comment box checks length, cooldown and posts', (
      tester,
      hub,
    ) async {
      await tester.runAsync(signIn);
      await openDetail(tester, hub);
      final box = find.byType(TextFormField);
      final post = find.text('Post comment');

      await tester.enterText(box, 'a');
      await tester.tap(post);
      await tester.pumpAndSettle();
      expect(find.text('Comment is too short.'), findsOneWidget);
      expect(hub.sent('POST', '${_articles}7/comments/'), isEmpty);

      hub.override = (request) => request.method == 'POST'
          ? jsonResponse({
              'detail': 'Please wait 30 seconds between comments.',
            }, 429)
          : null;
      await tester.enterText(box, 'Can I compost rice?');
      await tester.tap(post);
      await tester.pumpAndSettle();
      expect(
        find.text('Please wait 30 seconds between comments.'),
        findsOneWidget,
      );

      hub.override = null;
      await tester.tap(post);
      await tester.pumpAndSettle();
      expect(find.text('Comment posted.'), findsOneWidget);
      expect(find.text('Can I compost rice?'), findsOneWidget);
      expect(find.text('just now'), findsOneWidget);
    });

    hubTest('owner can delete after confirming', (tester, hub) async {
      hub.article = {...hub.article, 'can_manage': true};
      await tester.runAsync(signIn);
      // A page underneath, like the article list, to go back to.
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ArticleDetailPage(
                      article: Article.fromJson(hub.article),
                    ),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Manage article'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete article'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this article?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(hub.sent('DELETE', '${_articles}7/'), isEmpty);

      await tester.tap(find.byTooltip('Manage article'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete article'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yes, delete article'));
      await tester.pumpAndSettle();

      expect(hub.sent('DELETE', '${_articles}7/'), hasLength(1));
      expect(find.byType(ArticleDetailPage), findsNothing);
      expect(find.text('Article deleted.'), findsOneWidget);
    });
  });

  group('article form', () {
    hubTest('checks the fields before sending', (tester, hub) async {
      await show(tester, const ArticleFormPage());

      await tester.tap(find.widgetWithText(FilledButton, 'Preview'));
      await tester.pumpAndSettle();

      expect(find.text('Enter a title.'), findsOneWidget);
      expect(find.text('Choose a topic.'), findsOneWidget);
      expect(
        find.text('Article must be at least 50 characters.'),
        findsOneWidget,
      );
      expect(hub.requests, isEmpty);
    });

    hubTest('shows server errors under the field', (tester, hub) async {
      hub.override = (request) => jsonResponse({
        'title': ['You already published an article with this title.'],
      }, 400);
      final article = Article.fromJson(hub.article);
      await show(tester, ArticleFormPage(article: article));

      expect(find.text('Edit article'), findsOneWidget);
      // Make the content long enough to pass the local check.
      await tester.enterText(
        find.byType(TextFormField).last,
        'Fruit peels and coffee grounds are fine in a home compost bin.',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Preview'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();

      final patch = hub.sent('PATCH', '${_articles}7/').single;
      expect(jsonDecode(patch.body), containsPair('category', 'COMPOSTING'));
      expect(
        find.text('You already published an article with this title.'),
        findsOneWidget,
      );
    });

    hubTest('previews the article, then publishes it', (tester, hub) async {
      await tester.runAsync(signIn);
      hub.override = (request) =>
          request.method == 'POST' && request.url.path == _articles
          ? jsonResponse(hub.article, 201)
          : null;
      await pushPage(tester, const ArticleFormPage());
      await fillArticleForm(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'Preview'));
      await tester.pumpAndSettle();
      // The article as readers will see it; nothing sent yet.
      expect(find.text('Composting rice at home'), findsOneWidget);
      expect(
        find.text('Keep it covered so it does not attract pests.'),
        findsOneWidget,
      );
      expect(find.text('By reader'), findsOneWidget);
      expect(hub.requests, isEmpty);

      await tester.tap(find.text('Publish article'));
      await tester.pumpAndSettle();
      final post = hub.sent('POST', _articles).single;
      expect(jsonDecode(post.body), {
        'title': 'Composting rice at home',
        'category': 'COMPOSTING',
        'summary': '',
        'content':
            'Cooked rice can go in a hot compost bin.\n\n'
            'Keep it covered so it does not attract pests.',
      });
      expect(find.byType(ArticleFormPage), findsNothing);
    });

    hubTest('asks before throwing away what was written', (tester, hub) async {
      await pushPage(tester, const ArticleFormPage());

      // Nothing written yet: Back just leaves.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(ArticleFormPage), findsNothing);

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await fillArticleForm(tester);

      // Back from the preview returns to the form.
      await tester.tap(find.widgetWithText(FilledButton, 'Preview'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Write an article'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Discard this article?'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.byType(ArticleFormPage), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.byType(ArticleFormPage), findsNothing);
      expect(hub.requests, isEmpty);
    });
  });

  group('article store', () {
    test('drops an answer that arrives after a newer one', () async {
      final slow = Completer<void>();
      await http.runWithClient(
        () async {
          final store = ArticleStore();
          final first = store.search('old');
          final second = store.search('new');
          await second;
          slow.complete();
          await first;

          expect(store.query, 'new');
          expect(store.articles!.single.title, 'new');
          store.dispose();
        },
        () => MockClient((request) async {
          final query = request.url.queryParameters['q']!;
          if (query == 'old') await slow.future;
          return jsonResponse([
            articleJson({'title': query}),
          ]);
        }),
      );
    });
  });
}
