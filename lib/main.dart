import 'package:flutter/material.dart';

import 'data/thread_repository.dart';
import 'models/category.dart';
import 'models/post.dart';
import 'models/reply.dart';

const _kBg = Color(0xFF000000);
const _kSurface = Color(0xFF1A1A1A);
const _kDivider = Color(0xFF2A2A2A);
const _kWhite = Colors.white;
const _kGrey = Color(0xFF777777);

const _kAvatarPalette = [
  Color(0xFF5851DB),
  Color(0xFFE1306C),
  Color(0xFFF77737),
  Color(0xFF405DE6),
  Color(0xFF833AB4),
  Color(0xFF20C997),
];

Color _avatarColor(String id) =>
    _kAvatarPalette[id.hashCode.abs() % _kAvatarPalette.length];

String _avatarInitial(String id) => id.isNotEmpty ? id[0].toUpperCase() : '?';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ThreadLikeApp());
}

class ThreadLikeApp extends StatelessWidget {
  const ThreadLikeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Threadlike',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: _kBg,
        colorScheme: const ColorScheme.dark(surface: _kBg, primary: _kWhite),
        appBarTheme: const AppBarTheme(
          backgroundColor: _kBg,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          foregroundColor: _kWhite,
        ),
        dividerTheme: const DividerThemeData(
          color: _kDivider,
          thickness: 0.5,
          space: 0,
        ),
        useMaterial3: true,
      ),
      home: const MainShell(),
    );
  }
}

// ── Shell ──────────────────────────────────────────────────────────
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;
  final _homeKey = GlobalKey<_HomePageState>();
  static const _realTabs = [0, 1, 3, 4];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: IndexedStack(
        index: _realTabs.indexOf(_tab),
        children: [
          HomePage(key: _homeKey),
          const _PlaceholderPage(icon: Icons.search, label: '검색'),
          const _PlaceholderPage(icon: Icons.favorite_border, label: '활동'),
          const _PlaceholderPage(icon: Icons.person_outline, label: '프로필'),
        ],
      ),
      bottomNavigationBar: _BottomNav(
        currentTab: _tab,
        onTap: (i) {
          if (i == 2) {
            _openCompose();
          } else {
            setState(() => _tab = i);
          }
        },
      ),
    );
  }

  void _openCompose() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _kSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) =>
          ComposeSheet(onPosted: () => _homeKey.currentState?.refresh()),
    );
  }
}

// ── Bottom Nav ─────────────────────────────────────────────────────
class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.currentTab, required this.onTap});

  final int currentTab;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: _kDivider, width: 0.5)),
        color: _kBg,
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 54,
          child: Row(
            children: [
              _NavItem(
                icon: Icons.home_outlined,
                activeIcon: Icons.home,
                index: 0,
                current: currentTab,
                onTap: onTap,
              ),
              _NavItem(
                icon: Icons.search,
                activeIcon: Icons.search,
                index: 1,
                current: currentTab,
                onTap: onTap,
              ),
              _NavItem(
                icon: Icons.edit_square,
                activeIcon: Icons.edit_square,
                index: 2,
                current: currentTab,
                onTap: onTap,
              ),
              _NavItem(
                icon: Icons.favorite_border,
                activeIcon: Icons.favorite,
                index: 3,
                current: currentTab,
                onTap: onTap,
              ),
              _NavItem(
                icon: Icons.person_outline,
                activeIcon: Icons.person,
                index: 4,
                current: currentTab,
                onTap: onTap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.index,
    required this.current,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final int index;
  final int current;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final active = current == index;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onTap(index),
        child: Center(
          child: Icon(
            active ? activeIcon : icon,
            color: active ? _kWhite : _kGrey,
            size: 26,
          ),
        ),
      ),
    );
  }
}

// ── Home ───────────────────────────────────────────────────────────
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _repo = ThreadRepository();
  late Future<List<Post>> _postsFuture;
  List<Category> _categories = [];
  String? _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    _postsFuture = _load();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final cats = await _repo.getCategories();
    if (mounted) setState(() => _categories = cats);
  }

  Future<List<Post>> _load() async {
    await _repo.seedIfEmpty();
    return _repo.getPosts(categoryId: _selectedCategoryId);
  }

  void _selectCategory(String? id) {
    setState(() {
      _selectedCategoryId = id;
      _postsFuture = _load();
    });
  }

  void refresh() {
    setState(() {
      _postsFuture = _load();
    });
    _loadCategories();
  }

  String? _categoryName(String? categoryId) {
    if (categoryId == null) return null;
    for (final c in _categories) {
      if (c.id == categoryId) return c.name;
    }
    return null;
  }

  Future<void> _deletePost(BuildContext ctx, String postId) async {
    await _showDeleteSheet(
      ctx,
      title: '글 삭제',
      onConfirm: () async {
        await _repo.deletePost(postId);
        refresh();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        title: const Text(
          '@ threadlike',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: _kWhite,
          ),
        ),
      ),
      body: Column(
        children: [
          if (_categories.isNotEmpty) ...[
            SizedBox(
              height: 48,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                itemCount: _categories.length + 1,
                separatorBuilder: (_, i) => const SizedBox(width: 8),
                itemBuilder: (ctx, i) {
                  if (i == 0) {
                    return _CategoryChip(
                      label: '전체',
                      selected: _selectedCategoryId == null,
                      onTap: () => _selectCategory(null),
                    );
                  }
                  final cat = _categories[i - 1];
                  return _CategoryChip(
                    label: cat.name,
                    selected: _selectedCategoryId == cat.id,
                    onTap: () => _selectCategory(cat.id),
                  );
                },
              ),
            ),
            const Divider(color: _kDivider),
          ],
          Expanded(
            child: FutureBuilder<List<Post>>(
              future: _postsFuture,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(color: _kWhite),
                  );
                }
                final posts = snap.data ?? [];
                if (posts.isEmpty) {
                  return const Center(
                    child: Text(
                      '첫 스레드를 작성해보세요.',
                      style: TextStyle(color: _kGrey),
                    ),
                  );
                }
                return ListView.separated(
                  itemCount: posts.length,
                  separatorBuilder: (context, i) =>
                      const Divider(color: _kDivider),
                  itemBuilder: (context, i) {
                    final post = posts[i];
                    return _PostCard(
                      post: post,
                      categoryName: _categoryName(post.categoryId),
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => PostPage(
                              post: post,
                              repository: _repo,
                              categoryName: _categoryName(post.categoryId),
                            ),
                          ),
                        );
                        refresh();
                      },
                      onDelete: post.authorId == 'hyunsoo'
                          ? () => _deletePost(context, post.id)
                          : null,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ── Post Card ──────────────────────────────────────────────────────
class _PostCard extends StatelessWidget {
  const _PostCard({
    required this.post,
    required this.onTap,
    this.categoryName,
    this.onDelete,
  });

  final Post post;
  final VoidCallback onTap;
  final String? categoryName;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      onLongPress: onDelete != null
          ? () => _showDeleteSheet(context, title: '글 삭제', onConfirm: onDelete!)
          : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                _Avatar(authorId: post.authorId, size: 42),
                const SizedBox(height: 6),
                Container(
                  width: 2,
                  height: 26,
                  decoration: BoxDecoration(
                    color: _kDivider,
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        post.authorId,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: _kWhite,
                        ),
                      ),
                      if (categoryName != null) ...[
                        const SizedBox(width: 8),
                        _CategoryBadge(name: categoryName!),
                      ],
                      const Spacer(),
                      Text(
                        _formatTime(post.createdAt),
                        style: const TextStyle(color: _kGrey, fontSize: 13),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.more_horiz, color: _kGrey, size: 20),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    post.content,
                    style: const TextStyle(
                      color: _kWhite,
                      fontSize: 15,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _ActionRow(targetId: post.id, targetType: 'post'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Category Badge ─────────────────────────────────────────────────
class _CategoryBadge extends StatelessWidget {
  const _CategoryBadge({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2A2A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF3A3A3A)),
      ),
      child: Text(
        '# $name',
        style: const TextStyle(
          color: Color(0xFFAAAAAA),
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

// ── Category Chip ──────────────────────────────────────────────────
class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? _kWhite : Colors.transparent,
          border: Border.all(color: selected ? _kWhite : _kGrey, width: 1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? _kBg : _kGrey,
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

// ── Action Row ─────────────────────────────────────────────────────
class _ActionRow extends StatefulWidget {
  const _ActionRow({
    required this.targetId,
    required this.targetType,
    this.compact = false,
  });

  final String targetId;
  final String targetType; // 'post' | 'reply'
  final bool compact;

  @override
  State<_ActionRow> createState() => _ActionRowState();
}

class _ActionRowState extends State<_ActionRow> {
  final _repo = ThreadRepository();
  bool _liked = false;
  int _likeCount = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadLikeState();
  }

  Future<void> _loadLikeState() async {
    final results = await Future.wait([
      _repo.isLiked(widget.targetId, 'hyunsoo'),
      _repo.getLikeCount(widget.targetId),
    ]);
    if (!mounted) return;
    setState(() {
      _liked = results[0] as bool;
      _likeCount = results[1] as int;
      _loading = false;
    });
  }

  Future<void> _toggle() async {
    // 낙관적 UI 업데이트
    setState(() {
      _liked = !_liked;
      _likeCount += _liked ? 1 : -1;
    });
    final actual = await _repo.toggleLike(
      targetId: widget.targetId,
      targetType: widget.targetType,
      userId: 'hyunsoo',
    );
    if (!mounted) return;
    // 실제 결과와 다르면 보정
    if (actual != _liked) {
      setState(() {
        _liked = actual;
        _likeCount += actual ? 1 : -1;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final iconSize = widget.compact ? 18.0 : 22.0;
    final gap = widget.compact ? 10.0 : 16.0;

    return Row(
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _loading ? null : _toggle,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (child, anim) =>
                    ScaleTransition(scale: anim, child: child),
                child: Icon(
                  _liked ? Icons.favorite : Icons.favorite_border,
                  key: ValueKey(_liked),
                  color: _liked ? Colors.redAccent : _kGrey,
                  size: iconSize,
                ),
              ),
              if (_likeCount > 0) ...[
                const SizedBox(width: 4),
                Text(
                  '$_likeCount',
                  style: TextStyle(
                    color: _liked ? Colors.redAccent : _kGrey,
                    fontSize: widget.compact ? 11 : 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ),
        SizedBox(width: gap),
        Icon(
          Icons.chat_bubble_outline,
          color: _kGrey,
          size: widget.compact ? 17.0 : 20.0,
        ),
        if (!widget.compact) ...[
          SizedBox(width: gap),
          const Icon(Icons.repeat_rounded, color: _kGrey, size: 22),
          SizedBox(width: gap),
          const Icon(Icons.send_outlined, color: _kGrey, size: 20),
        ],
      ],
    );
  }
}

// ── Avatar ─────────────────────────────────────────────────────────
class _Avatar extends StatelessWidget {
  const _Avatar({required this.authorId, this.size = 40});

  final String authorId;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: _avatarColor(authorId),
      child: Text(
        _avatarInitial(authorId),
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: size * 0.4,
        ),
      ),
    );
  }
}

// ── Post Page ──────────────────────────────────────────────────────
class PostPage extends StatefulWidget {
  const PostPage({
    super.key,
    required this.post,
    required this.repository,
    this.categoryName,
  });

  final Post post;
  final ThreadRepository repository;
  final String? categoryName;

  @override
  State<PostPage> createState() => _PostPageState();
}

class _PostPageState extends State<PostPage> {
  final TextEditingController _replyCtrl = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  String? _parentReplyId;
  String? _parentReplyAuthorId;
  late Future<List<Reply>> _repliesFuture;

  @override
  void initState() {
    super.initState();
    _repliesFuture = widget.repository.getRepliesByPostId(widget.post.id);
  }

  void _refresh() => setState(() {
    _repliesFuture = widget.repository.getRepliesByPostId(widget.post.id);
  });

  void _replyTo(Reply reply) {
    setState(() {
      _parentReplyId = reply.id;
      _parentReplyAuthorId = reply.authorId;
    });
    _focusNode.requestFocus();
  }

  Future<void> _submit() async {
    final content = _replyCtrl.text.trim();
    if (content.isEmpty) return;
    await widget.repository.createReply(
      postId: widget.post.id,
      content: content,
      authorId: 'hyunsoo',
      parentReplyId: _parentReplyId,
    );
    _replyCtrl.clear();
    setState(() {
      _parentReplyId = null;
      _parentReplyAuthorId = null;
    });
    _refresh();
  }

  Future<void> _deletePost() async {
    await _showDeleteSheet(
      context,
      title: '글 삭제',
      onConfirm: () async {
        await widget.repository.deletePost(widget.post.id);
        if (!mounted) return;
        Navigator.of(context).pop();
      },
    );
  }

  Future<void> _deleteReply(String replyId) async {
    await _showDeleteSheet(
      context,
      title: '댓글 삭제',
      onConfirm: () async {
        await widget.repository.deleteReply(replyId);
        _refresh();
      },
    );
  }

  @override
  void dispose() {
    _replyCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20, color: _kWhite),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          '스레드',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 17,
            color: _kWhite,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: FutureBuilder<List<Reply>>(
              future: _repliesFuture,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(color: _kWhite),
                  );
                }
                final replies = snap.data ?? [];
                final byParent = <String?, List<Reply>>{};
                for (final r in replies) {
                  byParent.putIfAbsent(r.parentReplyId, () => []).add(r);
                }
                final flattened = _flattenReplies(byParent, null, 0);
                return ListView.builder(
                  padding: EdgeInsets.zero,
                  itemCount: flattened.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return _ThreadOriginalPost(
                        post: widget.post,
                        hasReplies: replies.isNotEmpty,
                        categoryName: widget.categoryName,
                        onDelete: widget.post.authorId == 'hyunsoo'
                            ? _deletePost
                            : null,
                      );
                    }
                    final item = flattened[index - 1];
                    final hasChildren =
                        byParent.containsKey(item.reply.id) &&
                        (byParent[item.reply.id]?.isNotEmpty ?? false);
                    return _ThreadReplyItem(
                      item: item,
                      showLineBelow: hasChildren,
                      onTap: () => _replyTo(item.reply),
                      onDelete:
                          !item.reply.isDeleted &&
                              item.reply.authorId == 'hyunsoo'
                          ? () => _deleteReply(item.reply.id)
                          : null,
                    );
                  },
                );
              },
            ),
          ),
          _ReplyInput(
            controller: _replyCtrl,
            focusNode: _focusNode,
            parentAuthorId: _parentReplyAuthorId,
            onClearParent: () => setState(() {
              _parentReplyId = null;
              _parentReplyAuthorId = null;
            }),
            onSubmit: _submit,
          ),
        ],
      ),
    );
  }
}

// ── Thread Original Post ───────────────────────────────────────────
class _ThreadOriginalPost extends StatelessWidget {
  const _ThreadOriginalPost({
    required this.post,
    required this.hasReplies,
    this.categoryName,
    this.onDelete,
  });

  final Post post;
  final bool hasReplies;
  final String? categoryName;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              _Avatar(authorId: post.authorId, size: 44),
              if (hasReplies) ...[
                const SizedBox(height: 6),
                Container(
                  width: 2,
                  height: 56,
                  decoration: BoxDecoration(
                    color: _kDivider,
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      post.authorId,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: _kWhite,
                      ),
                    ),
                    if (categoryName != null) ...[
                      const SizedBox(width: 8),
                      _CategoryBadge(name: categoryName!),
                    ],
                    const Spacer(),
                    Text(
                      _formatTime(post.createdAt),
                      style: const TextStyle(color: _kGrey, fontSize: 13),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: onDelete != null
                          ? () => _showDeleteSheet(
                              context,
                              title: '글 삭제',
                              onConfirm: onDelete!,
                            )
                          : null,
                      child: const Icon(
                        Icons.more_horiz,
                        color: _kGrey,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  post.content,
                  style: const TextStyle(
                    color: _kWhite,
                    fontSize: 16,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                _ActionRow(targetId: post.id, targetType: 'post'),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Thread Reply Item ──────────────────────────────────────────────
class _ThreadReplyItem extends StatelessWidget {
  const _ThreadReplyItem({
    required this.item,
    required this.showLineBelow,
    required this.onTap,
    this.onDelete,
  });

  final ReplyWithDepth item;
  final bool showLineBelow;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    // 삭제된 댓글 placeholder
    if (item.reply.isDeleted) {
      return Padding(
        padding: EdgeInsets.only(
          left: 16.0 + (item.depth * 28),
          right: 16,
          top: 10,
          bottom: 10,
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: _kDivider,
              child: const Icon(
                Icons.person_off_outlined,
                color: _kGrey,
                size: 16,
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              '삭제된 댓글입니다.',
              style: TextStyle(
                color: _kGrey,
                fontSize: 13,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      );
    }

    return InkWell(
      onTap: onTap,
      onLongPress: onDelete != null ? () => onDelete!() : null,
      child: Padding(
        padding: EdgeInsets.only(
          left: 16.0 + (item.depth * 28),
          right: 16,
          top: 10,
          bottom: 4,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                _Avatar(authorId: item.reply.authorId, size: 36),
                if (showLineBelow) ...[
                  const SizedBox(height: 4),
                  Container(
                    width: 2,
                    height: 52,
                    decoration: BoxDecoration(
                      color: _kDivider,
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        item.reply.authorId,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: _kWhite,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        _formatTime(item.reply.createdAt),
                        style: const TextStyle(color: _kGrey, fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.reply.content,
                    style: const TextStyle(
                      color: _kWhite,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _ActionRow(
                    targetId: item.reply.id,
                    targetType: 'reply',
                    compact: true,
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Reply Input ────────────────────────────────────────────────────
class _ReplyInput extends StatelessWidget {
  const _ReplyInput({
    required this.controller,
    required this.focusNode,
    required this.parentAuthorId,
    required this.onClearParent,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String? parentAuthorId;
  final VoidCallback onClearParent;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Divider(color: _kDivider),
        if (parentAuthorId != null)
          Container(
            width: double.infinity,
            color: _kSurface,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                Text(
                  '$parentAuthorId 님에게 답글 달기',
                  style: const TextStyle(color: _kGrey, fontSize: 13),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: onClearParent,
                  child: const Icon(Icons.close, color: _kGrey, size: 16),
                ),
              ],
            ),
          ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            child: Row(
              children: [
                const _Avatar(authorId: 'hyunsoo', size: 34),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    style: const TextStyle(color: _kWhite, fontSize: 15),
                    decoration: const InputDecoration(
                      hintText: '답글 달기...',
                      hintStyle: TextStyle(color: _kGrey),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => onSubmit(),
                  ),
                ),
                TextButton(
                  onPressed: onSubmit,
                  child: const Text(
                    '게시',
                    style: TextStyle(
                      color: _kWhite,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ── Compose Sheet ──────────────────────────────────────────────────
class ComposeSheet extends StatefulWidget {
  const ComposeSheet({super.key, required this.onPosted});

  final VoidCallback onPosted;

  @override
  State<ComposeSheet> createState() => _ComposeSheetState();
}

class _ComposeSheetState extends State<ComposeSheet> {
  final TextEditingController _ctrl = TextEditingController();
  final _repo = ThreadRepository();
  bool _canPost = false;
  List<Category> _categories = [];
  String? _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(() {
      final canPost = _ctrl.text.trim().isNotEmpty;
      if (canPost != _canPost) setState(() => _canPost = canPost);
    });
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final cats = await _repo.getCategories();
    if (mounted) setState(() => _categories = cats);
  }

  Future<void> _showCreateCategoryDialog() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _kSurface,
        title: const Text(
          '새 카테고리',
          style: TextStyle(color: _kWhite, fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: const TextStyle(color: _kWhite),
          decoration: const InputDecoration(
            hintText: '카테고리 이름 입력',
            hintStyle: TextStyle(color: _kGrey),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: _kGrey),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: _kWhite),
            ),
          ),
          onSubmitted: (v) => Navigator.of(ctx).pop(v.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('취소', style: TextStyle(color: _kGrey)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: const Text(
              '만들기',
              style: TextStyle(color: _kWhite, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      final cat = await _repo.createCategory(name: name);
      if (mounted) {
        setState(() {
          _categories = [..._categories, cat];
          _selectedCategoryId = cat.id;
        });
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    final content = _ctrl.text.trim();
    if (content.isEmpty) return;
    await _repo.createPost(
      content: content,
      authorId: 'hyunsoo',
      categoryId: _selectedCategoryId,
    );
    if (!mounted) return;
    Navigator.of(context).pop();
    widget.onPosted();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 6),
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: _kGrey,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(
                    '취소',
                    style: TextStyle(color: _kWhite, fontSize: 16),
                  ),
                ),
                const Spacer(),
                const Text(
                  '새 스레드',
                  style: TextStyle(
                    color: _kWhite,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                const Spacer(),
                const SizedBox(width: 60),
              ],
            ),
          ),
          const Divider(color: _kDivider),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _Avatar(authorId: 'hyunsoo', size: 42),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'hyunsoo',
                        style: TextStyle(
                          color: _kWhite,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      TextField(
                        controller: _ctrl,
                        autofocus: true,
                        maxLines: null,
                        style: const TextStyle(color: _kWhite, fontSize: 15),
                        decoration: const InputDecoration(
                          hintText: '무슨 생각을 하고 있나요?',
                          hintStyle: TextStyle(color: _kGrey),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(vertical: 4),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '카테고리',
                  style: TextStyle(color: _kGrey, fontSize: 12),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _CategoryChip(
                        label: '없음',
                        selected: _selectedCategoryId == null,
                        onTap: () => setState(() => _selectedCategoryId = null),
                      ),
                      ..._categories.map(
                        (c) => Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: _CategoryChip(
                            label: c.name,
                            selected: _selectedCategoryId == c.id,
                            onTap: () =>
                                setState(() => _selectedCategoryId = c.id),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: GestureDetector(
                          onTap: _showCreateCategoryDialog,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              border: Border.all(color: _kGrey),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.add, color: _kGrey, size: 14),
                                SizedBox(width: 4),
                                Text(
                                  '새 카테고리',
                                  style: TextStyle(color: _kGrey, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                FilledButton(
                  onPressed: _canPost ? _post : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: _canPost
                        ? _kWhite
                        : const Color(0x4D777777),
                    foregroundColor: _kBg,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 12,
                    ),
                  ),
                  child: const Text(
                    '게시',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Placeholder Page ───────────────────────────────────────────────
class _PlaceholderPage extends StatelessWidget {
  const _PlaceholderPage({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: _kGrey, size: 48),
            const SizedBox(height: 12),
            Text(label, style: const TextStyle(color: _kGrey, fontSize: 16)),
          ],
        ),
      ),
    );
  }
}

// ── Utils ──────────────────────────────────────────────────────────
Future<void> _showDeleteSheet(
  BuildContext context, {
  required String title,
  required VoidCallback onConfirm,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: _kSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (sheetCtx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 4),
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: _kGrey,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
            title: Text(
              title,
              style: const TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            onTap: () {
              Navigator.of(sheetCtx).pop();
              onConfirm();
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

List<ReplyWithDepth> _flattenReplies(
  Map<String?, List<Reply>> byParent,
  String? parentId,
  int depth,
) {
  final children = byParent[parentId] ?? [];
  final result = <ReplyWithDepth>[];
  for (final child in children) {
    result.add(ReplyWithDepth(reply: child, depth: depth));
    result.addAll(_flattenReplies(byParent, child.id, depth + 1));
  }
  return result;
}

class ReplyWithDepth {
  const ReplyWithDepth({required this.reply, required this.depth});
  final Reply reply;
  final int depth;
}

String _formatTime(int millis) {
  final dt = DateTime.fromMillisecondsSinceEpoch(millis);
  final diff = DateTime.now().difference(dt);
  if (diff.inMinutes < 1) return '방금 전';
  if (diff.inHours < 1) return '${diff.inMinutes}분 전';
  if (diff.inDays < 1) return '${diff.inHours}시간 전';
  return '${dt.month}/${dt.day}';
}
