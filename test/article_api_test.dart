import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:foodprint_mobile/services/api_service.dart';
import 'package:foodprint_mobile/services/auth_service.dart';

import 'article_model_test.dart' show articleJson;

http.Response jsonResponse(Object? body, [int status = 200]) => http.Response(
  body == null ? '' : jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

/// Runs [body] with every `http.get/post/...` call answered by [handler],
/// and returns the requests that were sent.
Future<List<http.Request>> withServer(
  Future<http.Response> Function(http.Request request) handler,
  Future<void> Function() body,
) async {
  final sent = <http.Request>[];
  await http.runWithClient(
    body,
    () => MockClient((request) {
      sent.add(request);
      return handler(request);
    }),
  );
  return sent;
}

Future<void> signIn() async {
  await withServer(
    (request) async => jsonResponse({
      'token': 'abc123',
      'username': 'reader',
      'is_staff': false,
    }),
    () => AuthService.login('reader', 'secret'),
  );
}

void main() {
  tearDown(AuthService.clear);

  test('list sends search and topic only when they are set', () async {
    final sent = await withServer(
      (request) async => jsonResponse([articleJson()]),
      () async {
        final articles = await ApiService.fetchArticles(
          search: '  compost ',
          category: 'COMPOSTING',
        );
        expect(articles.single.title, startsWith('How to tell'));
        await ApiService.fetchArticles(search: '   ', category: '');
      },
    );

    expect(sent[0].url.path, '/api/v1/learn/articles/');
    expect(sent[0].url.queryParameters, {
      'q': 'compost',
      'category': 'COMPOSTING',
    });
    expect(sent[1].url.queryParameters, isEmpty);
    // Guests send no Authorization header.
    expect(sent[0].headers.containsKey('Authorization'), isFalse);
  });

  test('signed-in requests carry the token', () async {
    await signIn();
    final sent = await withServer(
      (request) async => jsonResponse([articleJson()]),
      () => ApiService.fetchSavedArticles(),
    );
    expect(sent.single.url.path, '/api/v1/learn/articles/saved/');
    expect(sent.single.headers['Authorization'], 'Token abc123');
  });

  test('like and save POST to their toggle endpoints', () async {
    await signIn();
    final sent = await withServer(
      (request) async => jsonResponse(articleJson({'is_favorited': true})),
      () async {
        await ApiService.toggleArticleLike(7);
        final saved = await ApiService.toggleArticleSave(7);
        expect(saved.isFavorited, isTrue);
      },
    );
    expect(sent.map((r) => '${r.method} ${r.url.path}'), [
      'POST /api/v1/learn/articles/7/like/',
      'POST /api/v1/learn/articles/7/favorite/',
    ]);
  });

  test('create, update and delete use POST, PATCH and DELETE', () async {
    await signIn();
    final data = {
      'title': 'Planning meals',
      'category': 'REDUCING',
      'summary': '',
      'content': 'x' * 60,
    };
    final sent = await withServer(
      (request) async {
        if (request.method == 'DELETE') return jsonResponse(null, 204);
        return jsonResponse(
          articleJson(),
          request.method == 'POST' ? 201 : 200,
        );
      },
      () async {
        await ApiService.createArticle(data);
        await ApiService.updateArticle(7, {'title': 'Planning meals better'});
        await ApiService.deleteArticle(7);
      },
    );

    expect(sent.map((r) => '${r.method} ${r.url.path}'), [
      'POST /api/v1/learn/articles/',
      'PATCH /api/v1/learn/articles/7/',
      'DELETE /api/v1/learn/articles/7/',
    ]);
    expect(jsonDecode(sent[0].body), data);
    expect(sent[0].headers['Content-Type'], startsWith('application/json'));
  });

  test('a validation error carries the server\'s detail message', () async {
    await withServer(
      (request) async => jsonResponse({
        'detail': 'A user with that username already exists.',
        'username': ['A user with that username already exists.'],
      }, 400),
      () async {
        await expectLater(
          ApiService.requestRegister('taken', 'a@b.co', 'compost-bin-2026'),
          throwsA(
            isA<ApiValidationException>()
                .having(
                  (e) => e.message,
                  'message',
                  'A user with that username already exists.',
                )
                .having((e) => e.fieldErrors.keys, 'fields', ['username']),
          ),
        );
      },
    );
  });

  test('comment field errors become an ApiValidationException', () async {
    await signIn();
    await withServer(
      (request) async => jsonResponse({
        'content': ['You just posted this comment.'],
      }, 400),
      () async {
        await expectLater(
          ApiService.postArticleComment(7, 'Same text'),
          throwsA(
            isA<ApiValidationException>().having(
              (e) => e.fieldErrors['content'],
              'content error',
              'You just posted this comment.',
            ),
          ),
        );
      },
    );
  });

  test('the comment cooldown comes back as a 429 with its message', () async {
    await signIn();
    await withServer(
      (request) async => jsonResponse({
        'detail': 'Please wait 10 seconds between comments.',
      }, 429),
      () async {
        await expectLater(
          ApiService.postArticleComment(7, 'Too fast'),
          throwsA(
            isA<ApiException>()
                .having((e) => e.statusCode, 'status', 429)
                .having((e) => e.message, 'message', contains('Please wait')),
          ),
        );
      },
    );
  });

  test('a guest who tries to like gets a needsLogin error', () async {
    await withServer(
      (request) async => jsonResponse({
        'detail': 'Authentication credentials were not provided.',
      }, 401),
      () async {
        await expectLater(
          ApiService.toggleArticleLike(7),
          throwsA(
            isA<ApiException>().having((e) => e.needsLogin, 'login', true),
          ),
        );
      },
    );
  });

  test('comments are read in order', () async {
    await withServer(
      (request) async => jsonResponse([
        {
          'id': 1,
          'author': 'a',
          'content': 'First',
          'created_at': '2026-10-12T07:05:00Z',
        },
        {
          'id': 2,
          'author': 'b',
          'content': 'Second',
          'created_at': '2026-10-12T08:05:00Z',
        },
      ]),
      () async {
        final comments = await ApiService.fetchArticleComments(7);
        expect(comments.map((c) => c.content), ['First', 'Second']);
      },
    );
  });
}
