import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/models/article.dart';
import 'package:foodprint_mobile/services/api_service.dart';
import 'package:foodprint_mobile/theme/learn_theme.dart';
import 'package:foodprint_mobile/widgets/learn/learn_badges.dart';
import 'package:foodprint_mobile/widgets/learn/sign_in.dart';

/// The same rules as the website's ArticleForm and the API serializer, so
/// most mistakes are caught before anything is sent.
class ArticleRules {
  static const titleMax = 150;
  static const summaryMax = 300;

  static String? title(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Enter a title.';
    if (text.length < 5) return 'Title must be at least 5 characters.';
    if (text.length > titleMax) {
      return 'Title must be $titleMax characters or fewer.';
    }
    return null;
  }

  static String? category(String? value) =>
      articleCategories.containsKey(value) ? null : 'Choose a topic.';

  static String? summary(String? value) =>
      (value ?? '').trim().length > summaryMax
      ? 'Summary must be $summaryMax characters or fewer.'
      : null;

  static String? content(String? value) => (value ?? '').trim().length < 50
      ? 'Article must be at least 50 characters.'
      : null;
}

/// Write a new article, or edit one when [article] is given.
/// Pops with the saved [Article].
class ArticleFormPage extends StatelessWidget {
  const ArticleFormPage({super.key, this.article});

  final Article? article;

  @override
  Widget build(BuildContext context) {
    return LearnTheme(child: _ArticleFormView(article: article));
  }
}

class _ArticleFormView extends StatefulWidget {
  const _ArticleFormView({this.article});

  final Article? article;

  @override
  State<_ArticleFormView> createState() => _ArticleFormViewState();
}

class _ArticleFormViewState extends State<_ArticleFormView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _summary;
  late final TextEditingController _content;
  String? _category;
  bool _submitting = false;
  bool _submitted = false;

  /// Errors the server sent back, by field name ("title", "content", …).
  Map<String, String> _serverErrors = {};

  bool get _editing => widget.article != null;

  @override
  void initState() {
    super.initState();
    final article = widget.article;
    _title = TextEditingController(text: article?.title);
    _summary = TextEditingController(text: article?.summary);
    _content = TextEditingController(text: article?.content);
    _category = article?.category;
  }

  @override
  void dispose() {
    _title.dispose();
    _summary.dispose();
    _content.dispose();
    super.dispose();
  }

  /// A field's own rule, unless the server rejected it last time.
  FormFieldValidator<String> _check(
    String field,
    FormFieldValidator<String> rule,
  ) =>
      (value) => _serverErrors[field] ?? rule(value);

  void _forget(String field) => _serverErrors.remove(field);

  Future<void> _submit() async {
    if (_submitting) return;
    _serverErrors = {};
    setState(() => _submitted = true);
    if (!_formKey.currentState!.validate()) return;

    final data = {
      'title': _title.text.trim(),
      'category': _category,
      'summary': _summary.text.trim(),
      'content': _content.text.trim(),
    };
    setState(() => _submitting = true);
    try {
      final saved = _editing
          ? await ApiService.updateArticle(widget.article!.id, data)
          : await ApiService.createArticle(data);
      if (!mounted) return;
      Navigator.pop(context, saved);
    } on ApiValidationException catch (error) {
      if (!mounted) return;
      _serverErrors = error.fieldErrors;
      _formKey.currentState!.validate();
      // Errors that don't belong to a field (rate limit, etc.).
      final known = {'title', 'category', 'summary', 'content'};
      if (!error.fieldErrors.keys.any(known.contains)) {
        showLearnMessage(context, error.message);
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      showLearnMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Edit article' : 'Write an article'),
      ),
      body: Form(
        key: _formKey,
        autovalidateMode: _submitted
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
          children: [
            const SectionLabel('Educational Hub'),
            const SizedBox(height: 8),
            const Text(
              'Plain text only. Leave a blank line between paragraphs. '
              "You'll be listed as the author.",
              style: LearnText.small,
            ),
            const SizedBox(height: 20),
            _Field(
              label: 'Title',
              child: TextFormField(
                controller: _title,
                enabled: !_submitting,
                style: LearnText.input,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.sentences,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(ArticleRules.titleMax),
                ],
                decoration: const InputDecoration(
                  hintText: 'e.g. How to tell compostable scraps apart',
                ),
                onChanged: (_) => _forget('title'),
                validator: _check('title', ArticleRules.title),
              ),
            ),
            _Field(
              label: 'Category',
              child: DropdownButtonFormField<String>(
                initialValue: _category,
                isExpanded: true,
                style: LearnText.input,
                hint: const Text('Choose a topic'),
                icon: const Icon(Icons.expand_more),
                borderRadius: const BorderRadius.all(Radius.circular(10)),
                dropdownColor: Colors.white,
                items: [
                  for (final entry in articleCategories.entries)
                    DropdownMenuItem(
                      value: entry.key,
                      child: Text(entry.value),
                    ),
                ],
                onChanged: _submitting
                    ? null
                    : (value) {
                        _forget('category');
                        setState(() => _category = value);
                      },
                validator: _check('category', ArticleRules.category),
              ),
            ),
            _Field(
              label: 'Summary',
              optional: true,
              child: TextFormField(
                controller: _summary,
                enabled: !_submitting,
                style: LearnText.input,
                minLines: 2,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(ArticleRules.summaryMax),
                ],
                decoration: const InputDecoration(
                  hintText: 'One or two sentences shown on the article card',
                ),
                onChanged: (_) => _forget('summary'),
                validator: _check('summary', ArticleRules.summary),
              ),
            ),
            _Field(
              label: 'Article',
              child: TextFormField(
                controller: _content,
                enabled: !_submitting,
                style: LearnText.input,
                minLines: 4,
                maxLines: null,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Write your guide here.',
                ),
                onChanged: (_) => _forget('content'),
                validator: _check('content', ArticleRules.content),
              ),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                FilledButton(
                  onPressed: _submitting ? null : _submit,
                  child: Text(
                    _submitting
                        ? 'Saving…'
                        : _editing
                        ? 'Save changes'
                        : 'Publish article',
                  ),
                ),
                OutlinedButton(
                  onPressed: _submitting ? null : () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Label above the input, as on the website (not a floating label).
class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.child,
    this.optional = false,
  });

  final String label;
  final Widget child;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text.rich(
            TextSpan(
              text: label,
              children: [
                if (optional)
                  const TextSpan(
                    text: '  (optional)',
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      color: LearnColors.inkMute,
                    ),
                  ),
              ],
            ),
            style: LearnText.label,
          ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}
