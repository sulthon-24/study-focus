import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const ink = Color(0xFF142445);
const blue = Color(0xFF315FAD);
const sky = Color(0xFFEAF1FF);
const canvas = Color(0xFFF7F8FC);
const muted = Color(0xFF7C879C);

void main() => runApp(const StudyFocusApp());

class StudyFocusApp extends StatefulWidget {
  const StudyFocusApp({super.key});
  @override
  State<StudyFocusApp> createState() => _StudyFocusAppState();
}

class _StudyFocusAppState extends State<StudyFocusApp> {
  bool _ready = false;
  bool _signedIn = false;
  bool _onboarded = false;
  String _name = 'Student';
  final List<StudyTask> _tasks = [];
  int _sessions = 0;
  int _focusMinutes = 0;
  int _streak = 1;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('tasks');
    if (raw != null) {
      try {
        _tasks.addAll(
            (jsonDecode(raw) as List).map((e) => StudyTask.fromJson(e)));
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _signedIn = p.getBool('signedIn') ?? false;
      _onboarded = p.getBool('onboarded') ?? false;
      _name = p.getString('name') ?? 'Student';
      _sessions = p.getInt('sessions') ?? 0;
      _focusMinutes = p.getInt('focusMinutes') ?? 0;
      _streak = p.getInt('streak') ?? 1;
      _ready = true;
    });
  }

  Future<void> _saveTasks() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
        'tasks', jsonEncode(_tasks.map((e) => e.toJson()).toList()));
  }

  Future<void> _updateTask(StudyTask task) async {
    final i = _tasks.indexWhere((e) => e.id == task.id);
    if (i < 0) {
      _tasks.insert(0, task);
    } else {
      _tasks[i] = task;
    }
    await _saveTasks();
    if (mounted) setState(() {});
  }

  Future<void> _deleteTask(StudyTask task) async {
    _tasks.removeWhere((e) => e.id == task.id);
    await _saveTasks();
    if (mounted) setState(() {});
  }

  Future<void> _completeSession() async {
    _sessions++;
    _focusMinutes += 25;
    final p = await SharedPreferences.getInstance();
    final today = DateUtils.dateOnly(DateTime.now());
    final lastFocus = DateTime.tryParse(p.getString('lastFocusDate') ?? '');
    if (lastFocus == null || DateUtils.dateOnly(lastFocus) != today) {
      if (lastFocus != null &&
          DateUtils.dateOnly(today.subtract(const Duration(days: 1))) ==
              DateUtils.dateOnly(lastFocus)) {
        _streak++;
      } else {
        _streak = 1;
      }
      await p.setString('lastFocusDate', today.toIso8601String());
      await p.setInt('streak', _streak);
    }
    await p.setInt('sessions', _sessions);
    await p.setInt('focusMinutes', _focusMinutes);
    if (mounted) setState(() {});
  }

  Future<void> _signIn(String name) async {
    _name = name.trim().isEmpty ? 'Student' : name.trim().split(' ').first;
    _signedIn = true;
    final p = await SharedPreferences.getInstance();
    await p.setString('name', _name);
    await p.setBool('signedIn', true);
    if (mounted) setState(() {});
  }

  Future<void> _finishOnboarding() async {
    _onboarded = true;
    final p = await SharedPreferences.getInstance();
    await p.setBool('onboarded', true);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Study Focus',
      theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: canvas,
          colorScheme: ColorScheme.fromSeed(
              seedColor: blue, primary: blue, surface: canvas),
          fontFamily: 'Roboto',
          appBarTheme:
              const AppBarTheme(backgroundColor: canvas, foregroundColor: ink)),
      home: !_ready
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : !_signedIn
              ? WelcomeScreen(onLogin: _signIn)
              : !_onboarded
                  ? OnboardingScreen(onDone: _finishOnboarding)
                  : Dashboard(
                      name: _name,
                      tasks: _tasks,
                      sessions: _sessions,
                      focusMinutes: _focusMinutes,
                      streak: _streak,
                      onSave: _updateTask,
                      onDelete: _deleteTask,
                      onSession: _completeSession,
                      onLogout: () async {
                        final p = await SharedPreferences.getInstance();
                        await p.setBool('signedIn', false);
                        setState(() => _signedIn = false);
                      }),
    );
  }
}

class StudyTask {
  StudyTask(
      {required this.id,
      required this.title,
      required this.subject,
      required this.note,
      required this.due,
      this.done = false});
  final String id, title, subject, note;
  final DateTime due;
  bool done;
  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subject': subject,
        'note': note,
        'due': due.toIso8601String(),
        'done': done
      };
  factory StudyTask.fromJson(Map<String, dynamic> j) => StudyTask(
      id: j['id'],
      title: j['title'],
      subject: j['subject'],
      note: j['note'] ?? '',
      due: DateTime.parse(j['due']),
      done: j['done'] ?? false);
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, required this.onLogin});
  final ValueChanged<String> onLogin;
  @override
  Widget build(BuildContext context) => Scaffold(
      body: SafeArea(
          child: Padding(
              padding: const EdgeInsets.all(26),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Spacer(),
                    const CircleAvatar(
                        radius: 58,
                        backgroundColor: sky,
                        child: Text('🐻‍❄️', style: TextStyle(fontSize: 60))),
                    const SizedBox(height: 24),
                    const Text('Study Focus',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: ink)),
                    const SizedBox(height: 8),
                    const Text('Plan your tasks. Focus on what matters.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: muted, fontSize: 16)),
                    const Spacer(),
                    FilledButton(
                        onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => LoginScreen(onLogin: onLogin))),
                        child: const Text('Get started')),
                    const SizedBox(height: 12),
                    const Text('A little progress every day adds up.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: muted, fontSize: 12)),
                    const SizedBox(height: 18),
                  ]))));
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onLogin});
  final ValueChanged<String> onLogin;
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _name = TextEditingController();
  bool _register = false;
  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(),
      body: SafeArea(
          child: Form(
              key: _form,
              child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
                  children: [
                    const Text('Welcome back!',
                        style: TextStyle(
                            fontSize: 29,
                            fontWeight: FontWeight.w800,
                            color: ink)),
                    const SizedBox(height: 8),
                    Text(
                        _register
                            ? 'Create an account to get started.'
                            : 'Sign in and pick up where you left off.',
                        style: const TextStyle(color: muted)),
                    const SizedBox(height: 26),
                    if (_register) ...[
                      const Text('Your name'),
                      const SizedBox(height: 7),
                      TextFormField(
                          controller: _name,
                          decoration: _dec('Name', Icons.person_outline),
                          validator: (v) => (v ?? '').trim().isEmpty
                              ? 'Enter your name'
                              : null),
                      const SizedBox(height: 16)
                    ],
                    const Text('Email'),
                    const SizedBox(height: 7),
                    TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        decoration: _dec('you@example.com', Icons.mail_outline),
                        validator: (v) => (v ?? '').contains('@')
                            ? null
                            : 'Enter a valid email'),
                    const SizedBox(height: 16),
                    const Text('Password'),
                    const SizedBox(height: 7),
                    TextFormField(
                        controller: _pass,
                        obscureText: true,
                        decoration:
                            _dec('At least 6 characters', Icons.lock_outline),
                        validator: (v) => (v ?? '').length >= 6
                            ? null
                            : 'Use at least 6 characters'),
                    const SizedBox(height: 24),
                    FilledButton(
                        onPressed: () {
                          if (_form.currentState!.validate())
                            widget.onLogin(_register
                                ? _name.text
                                : _email.text.split('@').first);
                        },
                        child: Text(_register ? 'Create account' : 'Log in')),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                        onPressed: () => widget.onLogin(_email.text.isEmpty
                            ? 'Student'
                            : _email.text.split('@').first),
                        icon: const Icon(Icons.g_mobiledata, size: 24),
                        label: const Text('Continue with Google')),
                    TextButton(
                        onPressed: () => setState(() => _register = !_register),
                        child: Text(_register
                            ? 'Already have an account? Log in'
                            : 'Don’t have an account? Sign up')),
                  ]))));
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int step = 0;
  final titles = [
    'Plan your week',
    'Focus on one thing',
    'Celebrate your progress'
  ];
  final desc = [
    'Add assignments and deadlines so nothing slips through the cracks.',
    'Use a simple focus timer to give your studies your full attention.',
    'Build a steady study habit, one completed task at a time.'
  ];
  final icons = [
    Icons.event_note_rounded,
    Icons.timer_rounded,
    Icons.emoji_events_rounded
  ];
  @override
  Widget build(BuildContext context) => Scaffold(
      body: SafeArea(
          child: Padding(
              padding: const EdgeInsets.all(26),
              child: Column(children: [
                const Spacer(),
                CircleAvatar(
                    radius: 58,
                    backgroundColor: sky,
                    child: Icon(icons[step], size: 52, color: blue)),
                const SizedBox(height: 34),
                Text(titles[step],
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 29, fontWeight: FontWeight.w800, color: ink)),
                const SizedBox(height: 12),
                Text(desc[step],
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: muted, fontSize: 16, height: 1.5)),
                const Spacer(),
                Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                        3,
                        (i) => Container(
                            margin: const EdgeInsets.all(4),
                            width: i == step ? 20 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                                color:
                                    i == step ? blue : const Color(0xFFD9DFEA),
                                borderRadius: BorderRadius.circular(9))))),
                const SizedBox(height: 20),
                SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                        onPressed: () =>
                            step < 2 ? setState(() => step++) : widget.onDone(),
                        child: Text(step < 2 ? 'Next' : 'Let’s go'))),
                TextButton(onPressed: widget.onDone, child: const Text('Skip')),
              ]))));
}

class Dashboard extends StatefulWidget {
  const Dashboard(
      {super.key,
      required this.name,
      required this.tasks,
      required this.sessions,
      required this.focusMinutes,
      required this.streak,
      required this.onSave,
      required this.onDelete,
      required this.onSession,
      required this.onLogout});
  final String name;
  final List<StudyTask> tasks;
  final int sessions, focusMinutes, streak;
  final Future<void> Function(StudyTask) onSave;
  final Future<void> Function(StudyTask) onDelete;
  final Future<void> Function() onSession;
  final VoidCallback onLogout;
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  int tab = 0;
  StudyTask? focusTask;
  @override
  Widget build(BuildContext context) {
    final pages = [
      home(),
      taskPage(),
      FocusPage(tasks: widget.tasks, onDone: widget.onSession),
      progress(),
      profile()
    ];
    return Scaffold(
        body: SafeArea(child: IndexedStack(index: tab, children: pages)),
        bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (v) => setState(() => tab = v),
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Home'),
              NavigationDestination(
                  icon: Icon(Icons.checklist_outlined),
                  selectedIcon: Icon(Icons.checklist),
                  label: 'Tasks'),
              NavigationDestination(
                  icon: Icon(Icons.timer_outlined),
                  selectedIcon: Icon(Icons.timer),
                  label: 'Focus'),
              NavigationDestination(
                  icon: Icon(Icons.bar_chart_outlined),
                  selectedIcon: Icon(Icons.bar_chart),
                  label: 'Progress'),
              NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: 'Profile')
            ]));
  }

  int get done => widget.tasks.where((t) => t.done).length;
  Widget home() {
    final today = DateUtils.dateOnly(DateTime.now());
    final todays =
        widget.tasks.where((t) => DateUtils.dateOnly(t.due) == today).toList();
    final upcoming = widget.tasks.where((t) => !t.done).take(4).toList();
    return ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
        children: [
          Row(children: [
            const CircleAvatar(backgroundColor: sky, child: Text('🐻‍❄️')),
            const SizedBox(width: 10),
            Expanded(
                child: Text('Hi, ${widget.name} 👋',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                        color: ink))),
            const Icon(Icons.local_fire_department, color: Color(0xFFE88342)),
            Text('${widget.streak}',
                style: const TextStyle(fontWeight: FontWeight.bold, color: ink))
          ]),
          const SizedBox(height: 24),
          const Text('Make today count.',
              style: TextStyle(
                  fontSize: 28, fontWeight: FontWeight.w800, color: ink)),
          const SizedBox(height: 5),
          Text(DateFormatText(DateTime.now()),
              style: const TextStyle(color: muted)),
          const SizedBox(height: 20),
          _goalCard(done, widget.tasks.length),
          const SizedBox(height: 22),
          Row(children: [
            const Expanded(
                child: Text('Today’s tasks',
                    style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: ink))),
            IconButton.filled(
                onPressed: () => _showTask(), icon: const Icon(Icons.add))
          ]),
          if (todays.isEmpty) ...[
            const SizedBox(height: 8),
            _empty('Nothing due today', 'Add a task and set its deadline.')
          ],
          ...todays.map((t) => TaskTile(
              task: t,
              onToggle: () => _toggle(t),
              onEdit: () => _showTask(task: t),
              onDelete: () => widget.onDelete(t))),
          const SizedBox(height: 12),
          Row(children: [
            const Expanded(
                child: Text('Coming up',
                    style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: ink))),
            TextButton(
                onPressed: () => setState(() => tab = 1),
                child: const Text('See all'))
          ]),
          if (upcoming.isEmpty)
            _empty('You’re all caught up', 'Take a well-earned break.'),
          ...upcoming.map((t) => TaskTile(
              task: t,
              onToggle: () => _toggle(t),
              onEdit: () => _showTask(task: t),
              onDelete: () => widget.onDelete(t)))
        ]);
  }

  Widget taskPage() =>
      ListView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 22), children: [
        const Text('My tasks',
            style: TextStyle(
                fontSize: 28, fontWeight: FontWeight.w800, color: ink)),
        const SizedBox(height: 5),
        const Text('Keep your next steps in view.',
            style: TextStyle(color: muted)),
        const SizedBox(height: 18),
        SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
                onPressed: () => _showTask(),
                icon: const Icon(Icons.add),
                label: const Text('Add a task'))),
        const SizedBox(height: 10),
        if (widget.tasks.isEmpty)
          _empty('Your task list is clear',
              'Add your first assignment to get started.'),
        ...widget.tasks.map((t) => TaskTile(
            task: t,
            onToggle: () => _toggle(t),
            onEdit: () => _showTask(task: t),
            onDelete: () => widget.onDelete(t)))
      ]);
  Widget progress() {
    final total = widget.tasks.length;
    final completed = done;
    final level = (widget.sessions ~/ 3) + 1;
    final xp = (widget.sessions % 3) * 100;
    return ListView(padding: const EdgeInsets.all(20), children: [
      const Text('Your progress',
          style:
              TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: ink)),
      const SizedBox(height: 5),
      const Text('Every focused minute counts.',
          style: TextStyle(color: muted)),
      const SizedBox(height: 20),
      Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
              color: ink, borderRadius: BorderRadius.circular(22)),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.shield, color: Color(0xFFFFD56A), size: 30),
              const SizedBox(width: 10),
              Text('Level $level',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold))
            ]),
            const SizedBox(height: 12),
            ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: LinearProgressIndicator(
                    value: xp / 300,
                    minHeight: 9,
                    backgroundColor: Colors.white24,
                    color: const Color(0xFFFFD56A))),
            const SizedBox(height: 7),
            Text('$xp / 300 XP to next level',
                style: const TextStyle(color: Colors.white70))
          ])),
      const SizedBox(height: 18),
      Row(children: [
        _stat('$completed', 'Tasks done', Icons.task_alt),
        const SizedBox(width: 10),
        _stat(_duration(widget.focusMinutes), 'Focus time', Icons.timer),
        const SizedBox(width: 10),
        _stat('${widget.streak}', 'Day streak', Icons.local_fire_department)
      ]),
      const SizedBox(height: 22),
      const Text('Rewards',
          style:
              TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: ink)),
      const SizedBox(height: 12),
      Wrap(spacing: 10, runSpacing: 10, children: [
        _badge('First focus', widget.sessions >= 1, Icons.star),
        _badge('Task finisher', completed >= 3, Icons.bolt),
        _badge('Study streak', widget.streak >= 3, Icons.workspace_premium),
        _badge('Focus champ', widget.sessions >= 10, Icons.emoji_events)
      ]),
      const SizedBox(height: 24),
      _goalCard(completed, total)
    ]);
  }

  Widget profile() => ListView(padding: const EdgeInsets.all(20), children: [
        const Text('Profile',
            style: TextStyle(
                fontSize: 28, fontWeight: FontWeight.w800, color: ink)),
        const SizedBox(height: 22),
        Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(20)),
            child: Row(children: [
              const CircleAvatar(
                  radius: 28,
                  backgroundColor: sky,
                  child: Text('🐻‍❄️', style: TextStyle(fontSize: 26))),
              const SizedBox(width: 12),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(widget.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 18, color: ink)),
                const Text('Building better study habits',
                    style: TextStyle(color: muted))
              ])
            ])),
        const SizedBox(height: 18),
        const Card(
            child: ListTile(
                leading: Icon(Icons.notifications_active_outlined, color: blue),
                title: Text('Study reminders'),
                subtitle:
                    Text('Set a deadline on a task to plan your study time.'))),
        const Card(
            child: ListTile(
                leading: Icon(Icons.storage_outlined, color: blue),
                title: Text('Your data stays on this device'),
                subtitle: Text('Tasks and progress are saved locally.'))),
        const SizedBox(height: 10),
        OutlinedButton.icon(
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout),
            label: const Text('Log out'))
      ]);
  Future<void> _toggle(StudyTask t) async {
    t.done = !t.done;
    await widget.onSave(t);
  }

  Future<void> _showTask({StudyTask? task}) async {
    final result = await showDialog<StudyTask>(
        context: context, builder: (_) => TaskForm(task: task));
    if (result != null) await widget.onSave(result);
  }
}

class TaskForm extends StatefulWidget {
  const TaskForm({super.key, this.task});
  final StudyTask? task;
  @override
  State<TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends State<TaskForm> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.task?.title);
  late final _note = TextEditingController(text: widget.task?.note);
  late String subject = widget.task?.subject ?? 'Mathematics';
  late DateTime due =
      widget.task?.due ?? DateTime.now().add(const Duration(days: 1));
  final subjects = [
    'Mathematics',
    'Science',
    'English',
    'Economics',
    'History',
    'Other'
  ];
  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
          title: Text(widget.task == null ? 'Add a task' : 'Edit task',
              style: const TextStyle(fontWeight: FontWeight.bold, color: ink)),
          content: Form(
              key: _form,
              child: SingleChildScrollView(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextFormField(
                    controller: _title,
                    autofocus: true,
                    decoration: _dec('Task title', Icons.edit_note),
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? 'Add a title' : null),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                    value: subject,
                    decoration: _dec('Subject', Icons.menu_book_outlined),
                    items: subjects
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) => setState(() => subject = v ?? subject)),
                const SizedBox(height: 12),
                TextFormField(
                    controller: _note,
                    maxLines: 2,
                    decoration: _dec('Notes (optional)', Icons.notes)),
                const SizedBox(height: 10),
                ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.calendar_month, color: blue),
                    title: const Text('Deadline'),
                    subtitle: Text('${due.day}/${due.month}/${due.year}'),
                    onTap: () async {
                      final d = await showDatePicker(
                          context: context,
                          initialDate: due,
                          firstDate: DateTime.now()
                              .subtract(const Duration(days: 365)),
                          lastDate:
                              DateTime.now().add(const Duration(days: 3650)));
                      if (d != null)
                        setState(() => due = DateTime(
                            d.year, d.month, d.day, due.hour, due.minute));
                    })
              ]))),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () {
                  if (_form.currentState!.validate())
                    Navigator.pop(
                        context,
                        StudyTask(
                            id: widget.task?.id ??
                                DateTime.now()
                                    .microsecondsSinceEpoch
                                    .toString(),
                            title: _title.text.trim(),
                            subject: subject,
                            note: _note.text.trim(),
                            due: due,
                            done: widget.task?.done ?? false));
                },
                child: const Text('Save'))
          ]);
}

class TaskTile extends StatelessWidget {
  const TaskTile(
      {super.key,
      required this.task,
      required this.onToggle,
      required this.onEdit,
      required this.onDelete});
  final StudyTask task;
  final VoidCallback onToggle, onEdit, onDelete;
  @override
  Widget build(BuildContext context) => Card(
      margin: const EdgeInsets.only(bottom: 9),
      child: ListTile(
          leading: Checkbox(
              value: task.done,
              onChanged: (_) => onToggle(),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5))),
          title: Text(task.title,
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: task.done ? muted : ink,
                  decoration: task.done ? TextDecoration.lineThrough : null)),
          subtitle: Text(
              '${task.subject}  ·  Due ${task.due.day}/${task.due.month}/${task.due.year}',
              style: const TextStyle(color: muted, fontSize: 12)),
          trailing: PopupMenuButton<String>(
              onSelected: (v) => v == 'edit' ? onEdit() : onDelete(),
              itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Delete'))
                  ])));
}

class FocusPage extends StatefulWidget {
  const FocusPage({super.key, required this.tasks, required this.onDone});
  final List<StudyTask> tasks;
  final Future<void> Function() onDone;
  @override
  State<FocusPage> createState() => _FocusPageState();
}

class _FocusPageState extends State<FocusPage> {
  int seconds = 25 * 60;
  Timer? timer;
  bool running = false;
  StudyTask? selected;
  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  String get time =>
      '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
  void start() {
    if (running) {
      timer?.cancel();
      setState(() => running = false);
      return;
    }
    setState(() => running = true);
    timer = Timer.periodic(const Duration(seconds: 1), (t) async {
      if (seconds <= 1) {
        t.cancel();
        setState(() {
          seconds = 0;
          running = false;
        });
        await widget.onDone();
        if (mounted)
          showDialog(
              context: context,
              builder: (_) => AlertDialog(
                      title: const Text('Great job! 🎉'),
                      content: const Text(
                          'You completed a 25 minute focus session.'),
                      actions: [
                        FilledButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Done'))
                      ]));
      } else {
        setState(() => seconds--);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.tasks.where((t) => !t.done).toList();
    return ListView(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
        children: [
          const Text('Focus time',
              style: TextStyle(
                  fontSize: 28, fontWeight: FontWeight.w800, color: ink)),
          const SizedBox(height: 5),
          const Text('One thing at a time. You’ve got this.',
              style: TextStyle(color: muted)),
          const SizedBox(height: 26),
          if (active.isNotEmpty)
            DropdownButtonFormField<StudyTask>(
                value: selected != null && active.contains(selected)
                    ? selected
                    : null,
                decoration: _dec('Choose a task (optional)', Icons.menu_book),
                items: active
                    .map((t) => DropdownMenuItem(
                        value: t,
                        child: Text(t.title, overflow: TextOverflow.ellipsis)))
                    .toList(),
                onChanged: (v) => setState(() => selected = v)),
          const SizedBox(height: 26),
          Center(
              child: SizedBox(
                  width: 250,
                  height: 250,
                  child: Stack(alignment: Alignment.center, children: [
                    SizedBox.expand(
                        child: CircularProgressIndicator(
                            value: seconds / (25 * 60),
                            strokeWidth: 13,
                            backgroundColor: sky,
                            color: blue,
                            strokeCap: StrokeCap.round)),
                    Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(time,
                          style: const TextStyle(
                              fontSize: 52,
                              fontWeight: FontWeight.w800,
                              color: ink)),
                      Text(selected?.subject ?? '25 minute focus',
                          style: const TextStyle(color: muted))
                    ])
                  ]))),
          const SizedBox(height: 24),
          FilledButton.icon(
              onPressed: start,
              icon: Icon(running ? Icons.pause : Icons.play_arrow),
              label: Text(running
                  ? 'Pause session'
                  : seconds < 25 * 60
                      ? 'Resume focus'
                      : 'Start focusing')),
          TextButton(
              onPressed: () {
                timer?.cancel();
                setState(() {
                  seconds = 25 * 60;
                  running = false;
                });
              },
              child: const Text('Reset timer')),
          const SizedBox(height: 18),
          Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: sky, borderRadius: BorderRadius.circular(18)),
              child: const Row(children: [
                Icon(Icons.lightbulb_outline, color: blue),
                SizedBox(width: 10),
                Expanded(
                    child: Text(
                        'Tip: silence notifications and keep only your chosen task in front of you.',
                        style: TextStyle(color: ink, height: 1.35)))
              ]))
        ]);
  }
}

Widget _goalCard(int done, int total) => Container(
    padding: const EdgeInsets.all(17),
    decoration:
        BoxDecoration(color: ink, borderRadius: BorderRadius.circular(21)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Row(children: [
        Icon(Icons.track_changes, color: Color(0xFFFFD56A)),
        SizedBox(width: 8),
        Text('Your daily goal',
            style: TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16))
      ]),
      const SizedBox(height: 12),
      Text('$done / ${total == 0 ? 3 : total} tasks completed',
          style: const TextStyle(color: Colors.white70)),
      const SizedBox(height: 10),
      ClipRRect(
          borderRadius: BorderRadius.circular(9),
          child: LinearProgressIndicator(
              value: total == 0 ? 0 : done / total,
              minHeight: 8,
              backgroundColor: Colors.white24,
              color: const Color(0xFFFFD56A)))
    ]));
Widget _stat(String value, String label, IconData icon) => Expanded(
    child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(17)),
        child: Column(children: [
          Icon(icon, color: blue),
          const SizedBox(height: 8),
          Text(value,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontWeight: FontWeight.w800, fontSize: 17, color: ink)),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: muted))
        ])));
Widget _badge(String name, bool earned, IconData icon) => Container(
    width: 148,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(16)),
    child: Column(children: [
      Icon(icon,
          size: 30,
          color: earned ? const Color(0xFFE8B544) : const Color(0xFFCBD1DC)),
      const SizedBox(height: 8),
      Text(name,
          style: TextStyle(
              color: earned ? ink : muted, fontWeight: FontWeight.w600))
    ]));
Widget _empty(String title, String body) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(18)),
    child: Column(children: [
      const Icon(Icons.auto_awesome, color: blue),
      const SizedBox(height: 6),
      Text(title,
          style: const TextStyle(color: ink, fontWeight: FontWeight.bold)),
      const SizedBox(height: 4),
      Text(body,
          textAlign: TextAlign.center, style: const TextStyle(color: muted))
    ]));
InputDecoration _dec(String hint, IconData icon) => InputDecoration(
    hintText: hint,
    prefixIcon: Icon(icon, color: muted),
    filled: true,
    fillColor: const Color(0xFFF4F6FA),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
    enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: const Color(0xFFE6EAF1))));
String DateFormatText(DateTime d) {
  const days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday'
  ];
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December'
  ];
  return '${days[d.weekday - 1]}, ${months[d.month - 1]} ${d.day}';
}

String _duration(int minutes) =>
    minutes < 60 ? '${minutes}m' : '${minutes ~/ 60}h ${minutes % 60}m';
