import 'style.dart';
import 'model.dart';
import 'entry_row.dart';
import 'compose.dart';
import 'settings.dart';

enum Collection {
  all('全部记录', LucideIcons.notebookText),
  starred('星标收藏', LucideIcons.star),
  pending('待办任务', LucideIcons.square),
  future('未来计划', LucideIcons.calendarClock),
  done('已完成', LucideIcons.circleCheck),
  previous('过去的待办', LucideIcons.history);

  const Collection(this.title, this.icon);
  final String title;
  final IconData icon;
  bool matches(Entry e, DateTime today) {
    final open = e.kind == Kind.task && !e.done && e.movedTo == null;
    return switch (this) {
      Collection.all => true,
      Collection.starred => e.starred && e.movedTo == null,
      Collection.pending => open,
      Collection.future => e.day.isAfter(today) && !e.done && e.movedTo == null,
      Collection.done => e.done,
      Collection.previous => open && e.day.isBefore(today),
    };
  }
}

Future<void> openLibrary(
  BuildContext context,
  Journal journal,
  OpenDay go, {
  Collection? filter,
  String? tag,
}) async {
  final result = await Navigator.push<DateTime>(
    context,
    MaterialPageRoute(
      builder: (_) => _Results(journal: journal, filter: filter, tag: tag),
    ),
  );
  if (result != null && context.mounted) go(result);
}

class LibraryPage extends StatelessWidget {
  final Journal journal;
  final DateTime today;
  final OpenDay go;
  const LibraryPage({
    super.key,
    required this.journal,
    required this.go,
    required this.today,
  });
  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    final colors = [p.accent, p.gold, p.orange, p.violet, p.accent];
    final tags = <String, int>{};
    for (final e in journal.entries) {
      for (final t in e.tags) {
        tags[t] = (tags[t] ?? 0) + 1;
      }
    }
    final names = tags.keys.toList()
      ..sort((a, b) => tags[b]!.compareTo(tags[a]!));
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 32),
        children: [
          Row(
            children: [
              Expanded(child: heading(context, '索引')),
              IconButton(
                tooltip: '设置',
                icon: const Icon(LucideIcons.settings),
                onPressed: () => openSettings(context, journal),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Material(
            color: p.card,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => openLibrary(context, journal, go),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 15,
                ),
                child: Row(
                  children: [
                    Icon(LucideIcons.search, size: 19, color: p.sub),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        '搜索记录或标签',
                        style: TextStyle(fontSize: 15, color: p.sub),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 15),
          for (final c in Collection.values.take(5)) ...[
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              minTileHeight: 63,
              leading: Icon(c.icon, size: 21, color: colors[c.index]),
              title: Text(
                c.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    journal.entries
                        .where((e) => c.matches(e, today))
                        .length
                        .toString(),
                    style: TextStyle(color: p.sub, fontSize: 15),
                  ),
                  const SizedBox(width: 9),
                  Icon(LucideIcons.chevronRight, size: 16, color: p.sub),
                ],
              ),
              onTap: () => openLibrary(context, journal, go, filter: c),
            ),
            const Divider(),
          ],
          const SizedBox(height: 27),
          heading(context, '标签', size: 21),
          const SizedBox(height: 16),
          if (names.isEmpty)
            Text(
              '在记录里输入 #读书 或 #旅行，就能在这里按主题回看。',
              style: TextStyle(color: p.sub, fontSize: 15, height: 1.75),
            )
          else
            Wrap(
              spacing: 9,
              runSpacing: 10,
              children: [
                for (final name in names)
                  ActionChip(
                    label: Text(
                      '#$name   ${tags[name]}',
                      overflow: TextOverflow.ellipsis,
                    ),
                    side: BorderSide.none,
                    backgroundColor: p.soft,
                    labelStyle: TextStyle(fontSize: 14, color: p.accent),
                    onPressed: () =>
                        openLibrary(context, journal, go, tag: name),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Results extends StatefulWidget {
  final Journal journal;
  final Collection? filter;
  final String? tag;
  const _Results({required this.journal, this.filter, this.tag});
  @override
  State<_Results> createState() => _ResultsState();
}

class _ResultsState extends State<_Results> {
  String query = '';
  Kind? type;
  final controller = TextEditingController();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void go(DateTime date) => Navigator.pop(context, date);
  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    final j = widget.journal;
    final today = dayOnly(DateTime.now());
    final search = widget.filter == null && widget.tag == null;
    final title = widget.tag != null
        ? '#${widget.tag}'
        : widget.filter?.title ?? '搜索';
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => Navigator.pop(context)),
        title: Text(
          title,
          style: widget.tag == null
              ? song(22, p.ink)
              : TextStyle(
                  color: p.ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (widget.tag != null)
            IconButton(
              tooltip: '在这个标签下新建',
              icon: const Icon(LucideIcons.plus),
              onPressed: () async {
                final saved = await compose(context, j, today, tag: widget.tag);
                if (saved != null && mounted) {
                  setState(() {
                    query = '';
                    controller.clear();
                    type = null;
                  });
                }
              },
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
              child: TextField(
                controller: controller,
                autofocus: search,
                onChanged: (v) => setState(() => query = v),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: '搜索记录或标签',
                  prefixIcon: const Icon(LucideIcons.search, size: 20),
                  suffixIcon: query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: '清空',
                          icon: const Icon(LucideIcons.x),
                          onPressed: () => setState(() {
                            controller.clear();
                            query = '';
                          }),
                        ),
                ),
              ),
            ),
            if (![
              Collection.pending,
              Collection.previous,
              Collection.done,
            ].contains(widget.filter))
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 17),
                child: Row(
                  children: [
                    for (final k in <Kind?>[null, ...Kind.values])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(k?.title ?? '全部'),
                          showCheckmark: false,
                          selected: k == type,
                          selectedColor: p.accent,
                          side: BorderSide.none,
                          backgroundColor: p.card,
                          labelStyle: TextStyle(
                            color: k == type ? p.onAccent : p.sub,
                          ),
                          onSelected: (_) => setState(() => type = k),
                        ),
                      ),
                  ],
                ),
              ),
            Expanded(
              child: ListenableBuilder(
                listenable: j,
                builder: (context, _) {
                  final text = query.trim().toLowerCase();
                  final items = j.entries
                      .where(
                        (e) =>
                            (type == null || type == e.kind) &&
                            (widget.filter ?? Collection.all).matches(
                              e,
                              today,
                            ) &&
                            (widget.tag == null ||
                                e.tags.contains(widget.tag)) &&
                            (text.isEmpty ||
                                e.text.toLowerCase().contains(text) ||
                                dayKey(e.day).contains(text)),
                      )
                      .toList();
                  final asc = widget.filter == Collection.future;
                  items.sort((a, b) {
                    final cmp = (asc ? 1 : -1) * a.day.compareTo(b.day);
                    return cmp != 0
                        ? cmp
                        : (a.minute ?? 1440).compareTo(b.minute ?? 1440);
                  });
                  if (items.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(25),
                        child: Text(
                          text.isNotEmpty
                              ? '没有找到相关记录'
                              : widget.filter == Collection.previous
                              ? '过去的待办都处理好了'
                              : '这里还没有记录',
                          style: TextStyle(color: p.sub, fontSize: 15),
                        ),
                      ),
                    );
                  }
                  return ListView.builder(
                    key: ValueKey((query, type)),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    itemCount: items.length,
                    itemBuilder: (ctx, i) => EntryRow(
                      key: ValueKey(items[i].id),
                      journal: j,
                      entry: items[i],
                      go: go,
                      dated: true,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
