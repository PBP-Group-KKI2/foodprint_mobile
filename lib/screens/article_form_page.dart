import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

import 'package:foodprint_mobile/models/article.dart';
import 'package:foodprint_mobile/services/api_service.dart';
import 'package:foodprint_mobile/services/auth_service.dart';
import 'package:foodprint_mobile/theme/app_theme.dart';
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
///
/// Two steps: Write (the form) and Preview (the article as readers will see
/// it), where it is published. Leaving with unsaved changes asks first.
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

  /// 0 = Write, 1 = Preview.
  int _step = 0;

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

  /// True when something differs from what the page opened with.
  bool get _dirty {
    final article = widget.article;
    return _title.text.trim() != (article?.title ?? '') ||
        _summary.text.trim() != (article?.summary ?? '') ||
        _content.text.trim() != (article?.content ?? '') ||
        _category != article?.category;
  }

  /// Step 1 -> 2: check every field here first, then show the preview.
  void _preview() {
    _serverErrors = {};
    setState(() => _submitted = true);
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _step = 1);
  }

  /// Back button, system back and Cancel all come here.
  Future<void> _back() async {
    if (_submitting) return;
    if (_step == 1) {
      setState(() => _step = 0);
      return;
    }
    if (_dirty) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => _DiscardDialog(editing: _editing),
      );
      if (discard != true || !mounted) return;
    }
    Navigator.pop(context);
  }

  Future<void> _submit() async {
    if (_submitting) return;
    _serverErrors = {};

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
      // Back to the form, with the server's message under each field.
      setState(() => _step = 0);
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
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _step == 1
                ? 'Preview'
                : _editing
                ? 'Edit article'
                : 'Write an article',
          ),
        ),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final side = width > 760 ? (width - 720) / 2 : 20.0;
            final padding = EdgeInsets.fromLTRB(side, 20, side, 40);
            // The form stays built on the preview step, so nothing typed is
            // lost and server errors can be shown when coming back.
            return IndexedStack(
              index: _step,
              children: [
                _buildForm(padding),
                _step == 1 ? _buildPreview(padding) : const SizedBox.shrink(),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildForm(EdgeInsets padding) {
    return Form(
      key: _formKey,
      autovalidateMode: _submitted
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      child: ListView(
        padding: padding,
        children: [
          const _Steps(step: 0),
          const SizedBox(height: 20),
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
                  DropdownMenuItem(value: entry.key, child: Text(entry.value)),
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
              FilledButton(onPressed: _preview, child: const Text('Preview')),
              OutlinedButton(onPressed: _back, child: const Text('Cancel')),
            ],
          ),
        ],
      ),
    );
  }

  /// The article as readers will see it, with Publish / Save changes.
  Widget _buildPreview(EdgeInsets padding) {
    final summary = _summary.text.trim();
    return ListView(
      padding: padding,
      children: [
        const _Steps(step: 1),
        const SizedBox(height: 20),
        Align(
          alignment: Alignment.centerLeft,
          child: LearnBadge(articleCategories[_category] ?? ''),
        ),
        const SizedBox(height: 12),
        Text(_title.text.trim(), style: LearnText.articleTitle),
        const SizedBox(height: 12),
        Text(
          'By ${widget.article?.author ?? AuthService.username ?? 'you'}',
          style: LearnText.small,
        ),
        if (summary.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            summary,
            style: const TextStyle(
              fontSize: 18,
              height: 1.5,
              color: AppColors.inkSoft,
            ),
          ),
        ],
        const SizedBox(height: 8),
        for (final paragraph in splitParagraphs(_content.text))
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(paragraph, style: LearnText.article),
          ),
        const SizedBox(height: 24),
        const Divider(),
        const SizedBox(height: 16),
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
              onPressed: _submitting ? null : _back,
              child: const Text('Back to editing'),
            ),
          ],
        ),
      ],
    );
  }
}

/// "1 Write  ›  2 Preview", with the current step highlighted.
class _Steps extends StatelessWidget {
  const _Steps({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    Widget item(int index, String label) {
      final current = index == step;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: current ? AppColors.green600 : AppColors.surface,
            child: Text(
              '${index + 1}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: current ? Colors.white : AppColors.inkSoft,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: current ? FontWeight.w700 : FontWeight.w500,
              color: current ? AppColors.ink : AppColors.inkSoft,
            ),
          ),
        ],
      );
    }

    return Semantics(
      label: 'Step ${step + 1} of 2',
      child: Row(
        children: [
          item(0, 'Write'),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Icon(
              Icons.chevron_right,
              size: 18,
              color: AppColors.inkSoft,
            ),
          ),
          item(1, 'Preview'),
        ],
      ),
    );
  }
}

/// Asked before leaving with unsaved changes.
class _DiscardDialog extends StatelessWidget {
  const _DiscardDialog({required this.editing});

  final bool editing;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(editing ? 'Discard your changes?' : 'Discard this article?'),
      content: Text(
        editing
            ? 'Your changes to this article have not been saved.'
            : 'What you have written so far will be lost.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Keep editing'),
        ),
        FilledButton(
          style: const ButtonStyle(
            backgroundColor: WidgetStatePropertyAll(LearnColors.danger),
          ),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Discard'),
        ),
      ],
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
