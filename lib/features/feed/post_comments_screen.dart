import 'package:flutter/material.dart';

import 'workout_post.dart';

class PostCommentsScreen extends StatefulWidget {
  const PostCommentsScreen({
    super.key,
    required this.engagement,
    required this.displayName,
    required this.onSubmit,
  });

  final WorkoutPostEngagement engagement;
  final String displayName;
  final Future<bool> Function(String body) onSubmit;

  @override
  State<PostCommentsScreen> createState() => _PostCommentsScreenState();
}

class _PostCommentsScreenState extends State<PostCommentsScreen> {
  final _comment = TextEditingController();
  final _scroll = ScrollController();

  bool _isSubmitting = false;

  @override
  void dispose() {
    _comment.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _postComment() async {
    if (_isSubmitting) return;

    final message = _comment.text.trim();
    if (message.isEmpty) return;

    setState(() => _isSubmitting = true);

    bool saved = false;

    try {
      saved = await widget.onSubmit(message);
    } catch (e) {
      saved = false;
    }

    if (!mounted) return;

    setState(() => _isSubmitting = false);

    if (!saved) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not save comment.')));
      return;
    }

    widget.engagement.addComment(author: widget.displayName, body: message);

    _comment.clear();
    setState(() {});

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final comments = widget.engagement.comments;

    return Scaffold(
      appBar: AppBar(title: const Text('Comments')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                Expanded(
                  child: comments.isEmpty
                      ? const Center(child: Text('No comments yet.'))
                      : ListView.separated(
                          controller: _scroll,
                          padding: const EdgeInsets.all(16),
                          itemCount: comments.length,
                          separatorBuilder: (_, _) => const Divider(),
                          itemBuilder: (context, index) {
                            final comment = comments[index];

                            return ListTile(
                              leading: const CircleAvatar(
                                child: Icon(Icons.person_outline),
                              ),
                              title: Text(comment.author),
                              subtitle: Text(comment.body),
                            );
                          },
                        ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _comment,
                          decoration: const InputDecoration(
                            labelText: 'Write a comment',
                            border: OutlineInputBorder(),
                          ),
                          maxLength: 280,
                          maxLines: 3,
                          minLines: 1,
                          textCapitalization: TextCapitalization.sentences,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _postComment(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _comment,
                        builder: (context, value, child) => IconButton.filled(
                          tooltip: 'Post comment',
                          onPressed: value.text.trim().isEmpty || _isSubmitting
                              ? null
                              : _postComment,
                          icon: const Icon(Icons.send_outlined),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
