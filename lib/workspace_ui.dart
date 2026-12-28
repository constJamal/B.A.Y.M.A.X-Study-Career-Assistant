import 'dart:async';
// Retain compatibility with Flutter versions before the material_ui extraction.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'workspace.dart';

class Palette {
  static const paper = Color(0xFFF4F6F8),
      ink = Color(0xFF243442),
      muted = Color(0xFF657685),
      line = Color(0xFFDDE3E9),
      blue = Color(0xFFD9E8F5),
      marker = Color(0xFFF2D56B),
      white = Colors.white;
}

class WorkspacePage extends StatefulWidget {
  const WorkspacePage({super.key, required this.workspace});
  final Workspace workspace;
  @override
  State<WorkspacePage> createState() => _WorkspacePageState();
}

class _WorkspacePageState extends State<WorkspacePage> {
  int page = 0;
  final prompt = TextEditingController();
  StreamSubscription<AuthState>? auth;
  Workspace get w => widget.workspace;
  final destinations = const [
    (Icons.space_dashboard_outlined, 'Desk'),
    (Icons.checklist_rounded, 'Planner'),
    (Icons.auto_stories_outlined, 'Notebook'),
    (Icons.history_rounded, 'History')
  ];
  @override
  void initState() {
    super.initState();
    w.addListener(refresh);
    if (hasSupabase) {
      auth = Supabase.instance.client.auth.onAuthStateChange.listen((_) {
        w.switchIdentity();
      });
    }
  }

  void refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    w.removeListener(refresh);
    prompt.dispose();
    auth?.cancel();
    super.dispose();
  }

  void toast(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(text), behavior: SnackBarBehavior.floating));
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 950;
    return Scaffold(
      body: SafeArea(
          child: Row(children: [
        if (wide) sidebar(),
        Expanded(
            child: Column(children: [
          header(wide),
          Expanded(
              child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                      wide ? 42 : 22, 24, wide ? 42 : 22, 40),
                  child: Center(
                      child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1180),
                          child: switch (page) {
                            0 => desk(wide),
                            1 => planner(),
                            2 => notebook(),
                            _ => history()
                          }))))
        ]))
      ])),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: page,
              onDestinationSelected: (i) => setState(() => page = i),
              destinations: destinations
                  .map((d) =>
                      NavigationDestination(icon: Icon(d.$1), label: d.$2))
                  .toList()),
    );
  }

  Widget sidebar() => Container(
      width: 204,
      color: Palette.ink,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Padding(
            padding: EdgeInsets.fromLTRB(24, 32, 20, 35),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              BaymaxMark(light: true),
              SizedBox(height: 18),
              Text('BAYMAX',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2,
                      fontSize: 18)),
              SizedBox(height: 5),
              Text('A place to make progress.',
                  style: TextStyle(color: Color(0xFFAFC0CF), fontSize: 11))
            ])),
        ...List.generate(
            destinations.length,
            (i) => Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                child: ListTile(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    selected: page == i,
                    selectedTileColor: const Color(0xFF3B4C5C),
                    leading: Icon(destinations[i].$1,
                        color: page == i
                            ? Palette.marker
                            : const Color(0xFFAFC0CF),
                        size: 21),
                    title: Text(destinations[i].$2,
                        style: TextStyle(
                            color: page == i
                                ? Colors.white
                                : const Color(0xFFB8C6D3),
                            fontSize: 13)),
                    onTap: () => setState(() => page = i)))),
        const Spacer(),
        Padding(
            padding: const EdgeInsets.all(24),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('One question.\nOne useful next step.',
                  style: TextStyle(
                      color: Color(0xFFB8C6D3), height: 1.8, fontSize: 13)),
              const SizedBox(height: 22),
              TextButton.icon(
                  onPressed: settings,
                  icon: const Icon(Icons.tune_rounded, size: 17),
                  label: const Text('Workspace settings'),
                  style: TextButton.styleFrom(
                      foregroundColor: Colors.white, padding: EdgeInsets.zero))
            ])),
      ]));

  Widget header(bool wide) => Container(
      padding: EdgeInsets.symmetric(horizontal: wide ? 42 : 20, vertical: 18),
      decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Palette.line))),
      child: Row(children: [
        if (!wide) ...[const BaymaxMark(), const SizedBox(width: 12)],
        Text(wide ? 'Your workspace' : 'BAYMAX',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const Spacer(),
        Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: w.serverMode == 'Live'
                    ? const Color(0xFF4F7D61)
                    : Palette.muted)),
        const SizedBox(width: 8),
        Text(w.serverMode == null ? 'Local workspace' : '${w.serverMode} agent',
            style: const TextStyle(fontSize: 11, color: Palette.muted)),
        const SizedBox(width: 14),
        IconButton(
            tooltip: 'Workspace settings',
            onPressed: settings,
            icon: const Icon(Icons.tune_rounded, size: 21))
      ]));

  Widget desk(bool wide) {
    final main =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Make room for\nyour next idea.',
          style: TextStyle(
              fontSize: 42,
              height: 1.08,
              letterSpacing: -1.8,
              fontWeight: FontWeight.w600)),
      const SizedBox(height: 18),
      const Text('Understand a concept. Make a plan. Build a little momentum.',
          style: TextStyle(color: Palette.muted, fontSize: 14)),
      const SizedBox(height: 30),
      Wrap(spacing: 7, runSpacing: 8, children: [
        modeButton('tutor', 'Understand', Icons.lightbulb_outline),
        modeButton('plan', 'Make a plan', Icons.view_timeline_outlined),
        modeButton('quiz', 'Self-check', Icons.fact_check_outlined),
        modeButton('career', 'Find direction', Icons.explore_outlined)
      ]),
      const SizedBox(height: 15),
      Container(
          padding: const EdgeInsets.all(19),
          decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: Palette.line),
              borderRadius: BorderRadius.circular(16)),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextField(
                controller: prompt,
                minLines: 3,
                maxLines: 6,
                maxLength: 6000,
                decoration: InputDecoration(
                    hintText: switch (w.mode) {
                      'plan' =>
                        'I have 5 days to understand SQL joins. I know basic SELECT queries…',
                      'quiz' =>
                        'Quiz me on what I saved about retrieval-augmented generation…',
                      'career' =>
                        'I build web apps and enjoy Python. Help me choose a focused next project…',
                      _ =>
                        'What are you trying to understand? Add what you already know…'
                    },
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    filled: false,
                    counterText: '',
                    contentPadding: EdgeInsets.zero)),
            const SizedBox(height: 15),
            if (w.mode == 'plan') ...[
              Wrap(
                  spacing: 18,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text('Daily time',
                        style: TextStyle(fontSize: 11, color: Palette.muted)),
                    DropdownButton<int>(
                        value: w.minutes,
                        items: [15, 30, 45, 60, 90, 120]
                            .map((n) => DropdownMenuItem(
                                value: n,
                                child: Text('$n min',
                                    style: const TextStyle(fontSize: 12))))
                            .toList(),
                        onChanged: (n) => w.setBudget(n!)),
                    const Text('For',
                        style: TextStyle(fontSize: 11, color: Palette.muted)),
                    DropdownButton<int>(
                        value: w.days,
                        items: [3, 5, 7, 10, 14]
                            .map((n) => DropdownMenuItem(
                                value: n,
                                child: Text('$n days',
                                    style: const TextStyle(fontSize: 12))))
                            .toList(),
                        onChanged: (n) => w.setDays(n!))
                  ]),
              const Divider(),
            ],
            Row(children: [
              Expanded(
                  child: Text(
                      w.notes.isEmpty
                          ? 'Add notes to give BAYMAX context.'
                          : '${w.notes.length} saved notes available for retrieval',
                      style:
                          const TextStyle(fontSize: 11, color: Palette.muted))),
              const SizedBox(width: 10),
              FilledButton(
                  onPressed: w.busy ? null : () => w.run(prompt.text),
                  style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 19, vertical: 16)),
                  child: w.busy
                      ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Row(mainAxisSize: MainAxisSize.min, children: [
                          Text('Let’s work'),
                          SizedBox(width: 12),
                          Icon(Icons.north_east, size: 16)
                        ]))
            ]),
          ])),
      const SizedBox(height: 10),
      Wrap(spacing: 8, children: [
        TextButton(
            onPressed: () {
              w.chooseMode('tutor');
              prompt.text =
                  'Explain retrieval-augmented generation with a small example.';
            },
            child: const Text('Explain RAG', style: TextStyle(fontSize: 11))),
        TextButton(
            onPressed: () {
              w.chooseMode('plan');
              prompt.text =
                  'Build a 5-day SQL study plan for someone who knows basic SELECT queries.';
            },
            child:
                const Text('Plan a study week', style: TextStyle(fontSize: 11)))
      ]),
      if (w.busy)
        const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Row(children: [
              Icon(Icons.route_outlined, size: 18),
              SizedBox(width: 10),
              Expanded(
                  child: Text(
                      'Working through context, the specialist, and a final review…',
                      style: TextStyle(fontSize: 12, color: Palette.muted)))
            ])),
      if (w.error.isNotEmpty)
        Container(
            margin: const EdgeInsets.symmetric(vertical: 15),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: const Color(0xFFFFEDE7),
                borderRadius: BorderRadius.circular(10)),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(w.error, style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 8),
              TextButton(
                  onPressed: settings, child: const Text('Check connection'))
            ])),
      if (w.result != null) resultView(w.result!),
    ]);
    return wide
        ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: main),
            const SizedBox(width: 38),
            SizedBox(width: 265, child: deskAside())
          ])
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [main, const SizedBox(height: 30), deskAside()]);
  }

  Widget modeButton(String value, String label, IconData icon) =>
      OutlinedButton.icon(
          onPressed: () => w.chooseMode(value),
          icon: Icon(icon, size: 16),
          label: Text(label, style: const TextStyle(fontSize: 12)),
          style: OutlinedButton.styleFrom(
              backgroundColor:
                  w.mode == value ? Palette.ink : Colors.transparent,
              foregroundColor: w.mode == value ? Colors.white : Palette.muted,
              side: BorderSide(
                  color: w.mode == value ? Palette.ink : Palette.line),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9)),
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 13)));

  Widget deskAside() =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
                color: Palette.blue, borderRadius: BorderRadius.circular(14)),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Row(children: [
                Icon(Icons.bookmark_border, size: 17),
                SizedBox(width: 8),
                Text('A little, consistently.',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600))
              ]),
              const SizedBox(height: 27),
              Text(
                  '${w.done.toString().padLeft(2, '0')} / ${w.tasks.length.toString().padLeft(2, '0')}',
                  style: const TextStyle(
                      fontSize: 32,
                      letterSpacing: -1,
                      fontWeight: FontWeight.w500)),
              const Text('sessions checked off',
                  style: TextStyle(color: Palette.muted, fontSize: 12)),
              const SizedBox(height: 18),
              LinearProgressIndicator(
                  value: w.tasks.isEmpty ? 0 : w.done / w.tasks.length,
                  backgroundColor: Colors.white,
                  minHeight: 4),
              const SizedBox(height: 16),
              Text('${w.plannedMinutes} minutes in your open plan',
                  style: const TextStyle(fontSize: 11, color: Palette.muted))
            ])),
        const SizedBox(height: 28),
        sectionHeader('Up next',
            action: 'Open planner', onTap: () => setState(() => page = 1)),
        const SizedBox(height: 9),
        if (w.tasks.where((t) => !t.done).isEmpty)
          const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Text(
                  'A clear next step belongs here.\nMake a plan or add a task.',
                  style: TextStyle(
                      fontSize: 13, height: 1.8, color: Palette.muted))),
        ...w.tasks
            .where((t) => !t.done)
            .take(3)
            .map((t) => taskTile(t, compact: true)),
        const SizedBox(height: 24),
        const Divider(),
        const SizedBox(height: 16),
        const Text('Your notes, in the loop.',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        const SizedBox(height: 8),
        const Text(
            'Save material in your notebook. Matching notes can be retrieved when you ask a question.',
            style: TextStyle(fontSize: 12, color: Palette.muted, height: 1.8)),
        TextButton(
            onPressed: () => setState(() => page = 2),
            child: const Text('Open notebook', style: TextStyle(fontSize: 12))),
      ]);

  Widget resultView(Map<String, dynamic> r) {
    final tasks = (r['proposed_tasks'] as List? ?? []);
    final takeaways = (r['takeaways'] as List? ?? []);
    final trace = (r['trace'] as List? ?? []);
    final citations = (r['citations'] as List? ?? []);
    return Container(
        margin: const EdgeInsets.only(top: 24),
        padding: const EdgeInsets.only(top: 26),
        decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Palette.line))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const BaymaxMark(),
            const SizedBox(width: 10),
            const Text('BAYMAX',
                style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w700)),
            const Spacer(),
            if (r['demo'] == true)
              const Text('Preview • no model called',
                  style: TextStyle(fontSize: 10, color: Palette.muted)),
            IconButton(
                tooltip: 'Copy response',
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: r['answer'] ?? ''));
                  toast('Response copied.');
                },
                icon: const Icon(Icons.copy_outlined, size: 16))
          ]),
          const SizedBox(height: 20),
          Text(r['title'] ?? 'Your next step',
              style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -.6)),
          const SizedBox(height: 15),
          SelectableText(r['answer'] ?? '',
              style: const TextStyle(fontSize: 15, height: 1.85)),
          if (takeaways.isNotEmpty) ...[
            const SizedBox(height: 20),
            ...takeaways.map((t) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                          padding: EdgeInsets.only(top: 7),
                          child: Icon(Icons.subdirectory_arrow_right,
                              size: 15, color: Palette.muted)),
                      const SizedBox(width: 10),
                      Expanded(
                          child: Text('$t',
                              style:
                                  const TextStyle(fontSize: 13, height: 1.8)))
                    ])))
          ],
          if (citations.isNotEmpty) ...[
            const SizedBox(height: 18),
            const Text('Notes retrieved',
                style: TextStyle(fontSize: 11, color: Palette.muted)),
            const SizedBox(height: 8),
            Wrap(
                spacing: 8,
                runSpacing: 6,
                children: citations
                    .map((c) => ActionChip(
                        avatar:
                            const Icon(Icons.description_outlined, size: 14),
                        label: Text(c['title'],
                            style: const TextStyle(fontSize: 11)),
                        onPressed: () {
                          final found =
                              w.notes.where((n) => n.remoteId == c['id']);
                          if (found.isNotEmpty) showNote(found.first);
                        }))
                    .toList())
          ],
          if (tasks.isNotEmpty) ...[
            const SizedBox(height: 25),
            sectionHeader('Suggested sessions'),
            const SizedBox(height: 10),
            ...tasks.map((t) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(children: [
                  Container(
                      width: 31,
                      height: 31,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          color: Palette.marker.withValues(alpha: .35),
                          borderRadius: BorderRadius.circular(6)),
                      child: Text('${t['day']}',
                          style: const TextStyle(fontSize: 12))),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Text(t['title'],
                          style: const TextStyle(fontSize: 13))),
                  const SizedBox(width: 10),
                  Text('${t['minutes']} min',
                      style:
                          const TextStyle(fontSize: 11, color: Palette.muted))
                ]))),
            const SizedBox(height: 13),
            FilledButton.tonalIcon(
                onPressed: () {
                  final n = w.approveTasks();
                  toast(n == 0
                      ? 'These sessions are already in your planner.'
                      : 'Added $n sessions to your planner.');
                },
                icon: const Icon(Icons.add_task, size: 17),
                label: const Text('Add these to my planner')),
            const SizedBox(height: 7),
            const Text('Nothing is added until you approve it.',
                style: TextStyle(fontSize: 10, color: Palette.muted))
          ],
          if ((r['follow_up'] ?? '').toString().isNotEmpty) ...[
            const SizedBox(height: 25),
            InkWell(
                onTap: () {
                  prompt.text = r['follow_up'];
                },
                borderRadius: BorderRadius.circular(10),
                child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                        color: Palette.blue.withValues(alpha: .5),
                        borderRadius: BorderRadius.circular(10)),
                    child: Text(r['follow_up'],
                        style: const TextStyle(fontSize: 13, height: 1.7))))
          ],
          const SizedBox(height: 18),
          ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 15),
              title: const Text('How this response was assembled',
                  style: TextStyle(fontSize: 11, color: Palette.muted)),
              children: trace
                  .map((t) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.check_circle_outline, size: 17),
                      title: Text(t['node'] ?? '',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600)),
                      subtitle: Text(t['detail'] ?? '',
                          style: const TextStyle(fontSize: 11))))
                  .toList()),
        ]));
  }

  Widget planner() =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        pageTitle('A plan you can actually follow.',
            'Keep the next session small enough to start.'),
        const SizedBox(height: 24),
        Row(children: [
          Expanded(
              child: Text('${w.done} of ${w.tasks.length} completed',
                  style: const TextStyle(color: Palette.muted, fontSize: 12))),
          FilledButton.icon(
              onPressed: addTask,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add session'))
        ]),
        const SizedBox(height: 24),
        if (w.tasks.isEmpty)
          emptyState(
              Icons.view_timeline_outlined,
              'Start with one session.',
              'Add a task or ask BAYMAX to plan a few days of learning.',
              () => setState(() => page = 0),
              'Make a plan'),
        ...({for (final t in w.tasks) t.day}.toList()..sort()).map((day) =>
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                  padding: const EdgeInsets.only(top: 20, bottom: 8),
                  child: Text('Day ${day.toString().padLeft(2, '0')}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 13))),
              ...w.tasks.where((t) => t.day == day).map((t) => taskTile(t)),
              const SizedBox(height: 8)
            ]))
      ]);

  Widget taskTile(StudyTask t, {bool compact = false}) => Container(
      padding: EdgeInsets.symmetric(vertical: compact ? 4 : 10),
      decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Palette.line))),
      child: Row(children: [
        Checkbox(
            value: t.done,
            onChanged: (_) => w.toggleTask(t),
            visualDensity: VisualDensity.compact),
        const SizedBox(width: 4),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t.title,
              style: TextStyle(
                  fontSize: compact ? 12 : 14,
                  decoration: t.done ? TextDecoration.lineThrough : null,
                  color: t.done ? Palette.muted : Palette.ink)),
          Text('${t.minutes} minutes',
              style: const TextStyle(fontSize: 10, color: Palette.muted))
        ])),
        if (!compact)
          IconButton(
              tooltip: 'Edit session',
              onPressed: () => addTask(t),
              icon: const Icon(Icons.edit_outlined,
                  size: 16, color: Palette.muted)),
        if (!compact)
          IconButton(
              tooltip: 'Remove session',
              onPressed: () => w.removeTask(t),
              icon: const Icon(Icons.close, size: 16, color: Palette.muted))
      ]));

  Widget notebook() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          pageTitle('Keep the useful bits.',
              'Notes are stored on this device and sent to your configured agent API when you ask a question.'),
          const SizedBox(height: 24),
          FilledButton.icon(
              onPressed: addNote,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('New note')),
          const SizedBox(height: 24),
          if (w.notes.isEmpty)
            emptyState(
                Icons.menu_book_outlined,
                'Give your tutor some context.',
                'Save a definition, your class notes, or the bit you keep getting stuck on.',
                addNote,
                'Write a note'),
          ...w.notes.map((n) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: InkWell(
                  onTap: () => showNote(n),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(23),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: Palette.line),
                        borderRadius: BorderRadius.circular(12)),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            const Icon(Icons.article_outlined,
                                size: 18, color: Palette.muted),
                            const SizedBox(width: 12),
                            Expanded(
                                child: Text(n.title,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 16))),
                            IconButton(
                                tooltip: 'Delete note',
                                onPressed: () async {
                                  final ok = await confirm('Delete this note?',
                                      'This removes it from this workspace and from the agent on the next sync.');
                                  if (ok) w.removeNote(n);
                                },
                                icon: const Icon(Icons.delete_outline,
                                    size: 18, color: Palette.muted)),
                          ]),
                          const SizedBox(height: 12),
                          Text(n.content,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Palette.muted,
                                  fontSize: 13,
                                  height: 1.8)),
                        ]),
                  ),
                ),
              )),
        ],
      );

  Widget history() =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        pageTitle('Good questions leave a trail.',
            'Reopen a response and pick up where you left off.'),
        const SizedBox(height: 28),
        if (w.runs.isEmpty)
          emptyState(
              Icons.history,
              'Nothing here yet.',
              'Your completed conversations appear here after an agent request.',
              () => setState(() => page = 0),
              'Ask a question'),
        ...w.runs.map((r) => ListTile(
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            leading: const Icon(Icons.subdirectory_arrow_right),
            title: Text(r['title'] ?? 'Saved response'),
            subtitle: Text(r['prompt'] ?? r['mode'] ?? '',
                maxLines: 2, overflow: TextOverflow.ellipsis),
            trailing: const Icon(Icons.arrow_outward, size: 17),
            onTap: () {
              w.viewRun(r);
              setState(() => page = 0);
            })),
        const SizedBox(height: 20),
        OutlinedButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: w.exportMarkdown()));
              toast('Plan and notes copied as Markdown.');
            },
            icon: const Icon(Icons.file_download_outlined, size: 18),
            label: const Text('Copy workspace as Markdown'))
      ]);

  Widget pageTitle(String title, String subtitle) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title,
            style: const TextStyle(
                fontSize: 34,
                height: 1.15,
                letterSpacing: -1.2,
                fontWeight: FontWeight.w600)),
        const SizedBox(height: 14),
        Text(subtitle,
            style: const TextStyle(
                fontSize: 13, color: Palette.muted, height: 1.8))
      ]);
  Widget sectionHeader(String title, {String? action, VoidCallback? onTap}) =>
      Row(children: [
        Expanded(
            child: Text(title,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600))),
        if (action != null)
          TextButton(
              onPressed: onTap,
              child: Text(action, style: const TextStyle(fontSize: 10)))
      ]);
  Widget emptyState(IconData icon, String title, String subtitle,
          VoidCallback action, String label) =>
      Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 46, horizontal: 20),
          child: Column(children: [
            Icon(icon, size: 32, color: Palette.muted),
            const SizedBox(height: 19),
            Text(title,
                style:
                    const TextStyle(fontSize: 19, fontWeight: FontWeight.w500)),
            const SizedBox(height: 10),
            Text(subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: Palette.muted)),
            const SizedBox(height: 20),
            OutlinedButton(onPressed: action, child: Text(label))
          ]));

  Future<bool> confirm(String title, String body) async =>
      await showDialog<bool>(
          context: context,
          builder: (c) =>
              AlertDialog(title: Text(title), content: Text(body), actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: const Text('Cancel')),
                TextButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: const Text('Delete'))
              ])) ??
      false;

  Future<T?> managedDialog<T>(
      List<TextEditingController> controllers, WidgetBuilder builder) async {
    final route = DialogRoute<T>(context: context, builder: builder);
    final result = await Navigator.of(context).push(route);
    await route.completed;
    for (final controller in controllers) {
      controller.dispose();
    }
    return result;
  }

  Future<void> addTask([StudyTask? existing]) async {
    final title = TextEditingController(text: existing?.title ?? '');
    int duration = existing?.minutes ?? 25;
    int day = existing?.day ?? 1;
    await managedDialog(
        [title],
        (c) => StatefulBuilder(
            builder: (c, update) => AlertDialog(
                    title: const Text('One useful next step'),
                    content: Column(mainAxisSize: MainAxisSize.min, children: [
                      TextField(
                          controller: title,
                          autofocus: true,
                          maxLength: 180,
                          decoration: const InputDecoration(
                              labelText: 'What will you work on?')),
                      const SizedBox(height: 15),
                      Row(children: [
                        const Text('Minutes '),
                        DropdownButton<int>(
                            value: duration,
                            items: ({15, 25, 30, 45, 60, 90, 120, duration}
                                    .toList()
                                  ..sort())
                                .map((n) => DropdownMenuItem(
                                    value: n, child: Text('$n')))
                                .toList(),
                            onChanged: (n) => update(() => duration = n!)),
                        const Spacer(),
                        const Text('Day '),
                        DropdownButton<int>(
                            value: day,
                            items: List.generate(
                                14,
                                (i) => DropdownMenuItem(
                                    value: i + 1, child: Text('${i + 1}'))),
                            onChanged: (n) => update(() => day = n!))
                      ])
                    ]),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(c),
                          child: const Text('Cancel')),
                      FilledButton(
                          onPressed: () {
                            if (title.text.trim().isEmpty) return;
                            if (existing == null) {
                              w.addTask(title.text.trim(),
                                  duration: duration, day: day);
                            } else {
                              w.updateTask(
                                  existing, title.text.trim(), duration, day);
                            }
                            Navigator.pop(c);
                          },
                          child: Text(existing == null
                              ? 'Add session'
                              : 'Save changes'))
                    ])));
    // Controllers stay alive through the route's dismissal animation.
  }

  Future<void> addNote() async {
    final title = TextEditingController(), content = TextEditingController();
    await managedDialog(
        [title, content],
        (c) => AlertDialog(
                title: const Text('Save a useful bit'),
                content: SizedBox(
                    width: 520,
                    child: SingleChildScrollView(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                      TextField(
                          controller: title,
                          maxLength: 180,
                          decoration:
                              const InputDecoration(labelText: 'Note title')),
                      const SizedBox(height: 14),
                      TextField(
                          controller: content,
                          minLines: 5,
                          maxLines: 10,
                          maxLength: 20000,
                          decoration: const InputDecoration(
                              labelText: 'Your reference material',
                              alignLabelWithHint: true)),
                      const SizedBox(height: 10),
                      const Text(
                          'Only save material you are comfortable sending to your configured AI provider.',
                          style: TextStyle(fontSize: 11, color: Palette.muted))
                    ]))),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () {
                        if (title.text.trim().isEmpty ||
                            content.text.trim().isEmpty) {
                          return;
                        }
                        if (w.notes.length >= 50) {
                          toast('Keep up to 50 notes in this workspace.');
                          return;
                        }
                        w.addNote(title.text.trim(), content.text.trim());
                        Navigator.pop(c);
                      },
                      child: const Text('Save note'))
                ]));
  }

  void showNote(StudyNote n) => showDialog(
      context: context,
      builder: (c) => AlertDialog(
              title: Text(n.title),
              content: SizedBox(
                  width: 520,
                  child:
                      SingleChildScrollView(child: SelectableText(n.content))),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c),
                    child: const Text('Close')),
                TextButton(
                    onPressed: () {
                      prompt.text =
                          'Help me understand ${n.title} using my saved notes.';
                      w.chooseMode('tutor');
                      setState(() => page = 0);
                      Navigator.pop(c);
                    },
                    child: const Text('Ask about this'))
              ]));

  Future<void> settings() async {
    final url = TextEditingController(text: w.apiUrl);
    String localError = '';
    bool checking = false;
    await managedDialog(
        [url],
        (c) => StatefulBuilder(
            builder: (c, update) => AlertDialog(
                    title: const Text('Connect your workspace'),
                    content: SizedBox(
                        width: 500,
                        child: SingleChildScrollView(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                              const Text(
                                  'Notes and plans work on this device. Connect the API to use the learning agent.',
                                  style: TextStyle(fontSize: 13, height: 1.7)),
                              const SizedBox(height: 20),
                              TextField(
                                  controller: url,
                                  decoration: const InputDecoration(
                                      labelText: 'BAYMAX API address',
                                      hintText:
                                          'https://your-api.example.com')),
                              const SizedBox(height: 10),
                              const Text(
                                  'For an Android emulator use http://10.0.2.2:8000. On a phone use your computer’s network address or a hosted HTTPS API. Local HTTP is for development only.',
                                  style: TextStyle(
                                      fontSize: 11,
                                      height: 1.7,
                                      color: Palette.muted)),
                              const SizedBox(height: 14),
                              const Text(
                                  'Your model API key stays in backend/.env. Never paste it into the app.',
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600)),
                              const Divider(height: 35),
                              if (hasSupabase) ...[
                                Text(
                                    Supabase.instance.client.auth.currentUser ==
                                            null
                                        ? 'Supabase sign-in is available.'
                                        : 'Signed in to your Supabase account.',
                                    style: const TextStyle(fontSize: 12)),
                                const SizedBox(height: 8),
                                TextButton(
                                    onPressed: () {
                                      Navigator.pop(c);
                                      authDialog();
                                    },
                                    child: Text(Supabase.instance.client.auth
                                                .currentUser ==
                                            null
                                        ? 'Sign in / Create account'
                                        : 'Account settings'))
                              ] else
                                const Text(
                                    'Device workspace • Supabase login is not configured in this build. Add your project URL and public anon key to config/app.local.json to enable it.',
                                    style: TextStyle(
                                        fontSize: 12,
                                        height: 1.7,
                                        color: Palette.muted)),
                              if (localError.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Text(localError,
                                    style: const TextStyle(
                                        color: Colors.red, fontSize: 12))
                              ]
                            ]))),
                    actions: [
                      TextButton(
                          onPressed: checking ? null : () => Navigator.pop(c),
                          child: const Text('Close')),
                      FilledButton(
                          onPressed: checking
                              ? null
                              : () async {
                                  update(() => checking = true);
                                  try {
                                    await w.configure(url.text);
                                    if (c.mounted) {
                                      Navigator.pop(c);
                                      toast(
                                          'Connected to ${w.serverMode?.toLowerCase()} agent.');
                                    }
                                  } catch (e) {
                                    if (c.mounted) {
                                      update(() => localError = e
                                          .toString()
                                          .replaceFirst('Exception: ', ''));
                                    }
                                  } finally {
                                    if (c.mounted) {
                                      update(() => checking = false);
                                    }
                                  }
                                },
                          child: Text(checking
                              ? 'Checking…'
                              : 'Save & test connection'))
                    ])));
  }

  Future<void> authDialog() async {
    if (Supabase.instance.client.auth.currentUser != null) {
      await Supabase.instance.client.auth.signOut();
      return;
    }
    final email = TextEditingController(), password = TextEditingController();
    bool signup = false, loading = false;
    String message = '';
    await managedDialog(
        [email, password],
        (c) => StatefulBuilder(
            builder: (c, update) => AlertDialog(
                    title:
                        Text(signup ? 'Create your account' : 'Welcome back'),
                    content: Column(mainAxisSize: MainAxisSize.min, children: [
                      TextField(
                          controller: email,
                          keyboardType: TextInputType.emailAddress,
                          decoration:
                              const InputDecoration(labelText: 'Email')),
                      const SizedBox(height: 12),
                      TextField(
                          controller: password,
                          obscureText: true,
                          decoration:
                              const InputDecoration(labelText: 'Password')),
                      if (message.isNotEmpty)
                        Padding(
                            padding: const EdgeInsets.only(top: 15),
                            child: Text(message,
                                style: const TextStyle(fontSize: 12)))
                    ]),
                    actions: [
                      TextButton(
                          onPressed: loading
                              ? null
                              : () => update(() => signup = !signup),
                          child: Text(
                              signup ? 'I have an account' : 'Create account')),
                      FilledButton(
                          onPressed: loading
                              ? null
                              : () async {
                                  update(() => loading = true);
                                  try {
                                    if (signup) {
                                      final r = await Supabase
                                          .instance.client.auth
                                          .signUp(
                                              email: email.text.trim(),
                                              password: password.text);
                                      if (r.session == null) {
                                        if (c.mounted) {
                                          update(() => message =
                                              'Check your email to confirm your account.');
                                        }
                                        return;
                                      }
                                    } else {
                                      await Supabase.instance.client.auth
                                          .signInWithPassword(
                                              email: email.text.trim(),
                                              password: password.text);
                                    }
                                    if (c.mounted) Navigator.pop(c);
                                  } on AuthException catch (e) {
                                    if (c.mounted) {
                                      update(() => message = e.message);
                                    }
                                  } catch (_) {
                                    if (c.mounted) {
                                      update(() => message =
                                          'Could not reach sign-in. Please try again.');
                                    }
                                  } finally {
                                    if (c.mounted) {
                                      update(() => loading = false);
                                    }
                                  }
                                },
                          child: Text(loading
                              ? 'Please wait…'
                              : signup
                                  ? 'Create account'
                                  : 'Sign in'))
                    ])));
  }
}

class BaymaxMark extends StatelessWidget {
  const BaymaxMark({super.key, this.light = false});
  final bool light;
  @override
  Widget build(BuildContext context) => Semantics(
      label: 'BAYMAX',
      child: Container(
          width: 37,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: light ? Palette.marker : Palette.ink,
              borderRadius: BorderRadius.circular(20)),
          child: Text('●—●',
              style: TextStyle(
                  color: light ? Palette.ink : Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -1))));
}
