import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const configuredSupabaseUrl = String.fromEnvironment('SUPABASE_URL');
const configuredSupabaseKey = String.fromEnvironment('SUPABASE_ANON_KEY');
bool get hasSupabase =>
    configuredSupabaseUrl.isNotEmpty && configuredSupabaseKey.isNotEmpty;

class StudyTask {
  final String id;
  String title;
  int minutes, day;
  bool done;
  StudyTask(
      {required this.id,
      required this.title,
      this.minutes = 25,
      this.day = 1,
      this.done = false});
  Map<String, dynamic> toJson() =>
      {'id': id, 'title': title, 'minutes': minutes, 'day': day, 'done': done};
  factory StudyTask.fromJson(Map<String, dynamic> j) => StudyTask(
      id: j['id'],
      title: j['title'],
      minutes: j['minutes'] ?? 25,
      day: j['day'] ?? 1,
      done: j['done'] ?? false);
}

class StudyNote {
  final String id, title, content;
  String? remoteId;
  StudyNote(
      {required this.id,
      required this.title,
      required this.content,
      this.remoteId});
  Map<String, dynamic> toJson() =>
      {'id': id, 'title': title, 'content': content, 'remoteId': remoteId};
  factory StudyNote.fromJson(Map<String, dynamic> j) => StudyNote(
      id: j['id'],
      title: j['title'],
      content: j['content'],
      remoteId: j['remoteId']);
}

class Workspace extends ChangeNotifier {
  Workspace(this.prefs);
  final SharedPreferences prefs;
  final http.Client _http = http.Client();
  String mode = 'tutor',
      error = '',
      apiUrl = '',
      sessionId = '',
      workspaceToken = '',
      owner = 'guest';
  String? serverMode;
  bool busy = false, connecting = false;
  int minutes = 45, days = 5;
  List<StudyTask> tasks = [];
  List<StudyNote> notes = [];
  List<Map<String, dynamic>> runs = [];
  List<String> pendingDeletes = [];
  Map<String, dynamic>? result;
  String lastPrompt = '';
  String get storageKey => 'baymax.workspace.v2.$owner';
  int get done => tasks.where((t) => t.done).length;
  int get plannedMinutes =>
      tasks.where((t) => !t.done).fold(0, (n, t) => n + t.minutes);

  void load() {
    owner = hasSupabase
        ? (Supabase.instance.client.auth.currentUser?.id ?? 'guest')
        : 'guest';
    apiUrl = prefs.getString('baymax.api') ??
        const String.fromEnvironment('API_BASE_URL',
            defaultValue: 'http://127.0.0.1:8000');
    final raw = prefs.getString(storageKey);
    if (raw != null) {
      try {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        tasks = (j['tasks'] as List? ?? [])
            .map((t) => StudyTask.fromJson(Map<String, dynamic>.from(t)))
            .toList();
        notes = (j['notes'] as List? ?? [])
            .map((n) => StudyNote.fromJson(Map<String, dynamic>.from(n)))
            .toList();
        runs = (j['runs'] as List? ?? [])
            .map((r) => Map<String, dynamic>.from(r))
            .toList();
        pendingDeletes = List<String>.from(j['pendingDeletes'] ?? []);
        sessionId = j['sessionId'] ?? '';
        workspaceToken = j['workspaceToken'] ?? '';
        result = runs.isEmpty ? null : runs.first;
      } catch (_) {
        error =
            'The saved workspace could not be read. Export a backup before clearing app data.';
      }
    }
  }

  Future<void> save() async {
    await prefs.setString(
        storageKey,
        jsonEncode({
          'tasks': tasks.map((t) => t.toJson()).toList(),
          'notes': notes.map((n) => n.toJson()).toList(),
          'runs': runs.take(30).toList(),
          'pendingDeletes': pendingDeletes,
          'sessionId': sessionId,
          'workspaceToken': workspaceToken
        }));
  }

  Future<void> switchIdentity() async {
    await save();
    tasks = [];
    notes = [];
    runs = [];
    pendingDeletes = [];
    sessionId = '';
    workspaceToken = '';
    result = null;
    error = '';
    load();
    notifyListeners();
  }

  void chooseMode(String value) {
    mode = value;
    error = '';
    notifyListeners();
  }

  void setBudget(int value) {
    minutes = value;
    notifyListeners();
  }

  void setDays(int value) {
    days = value;
    notifyListeners();
  }

  void toggleTask(StudyTask task) {
    task.done = !task.done;
    save();
    notifyListeners();
  }

  void updateTask(StudyTask task, String title, int minutes, int day) {
    task.title = title;
    task.minutes = minutes;
    task.day = day;
    save();
    notifyListeners();
  }

  void removeTask(StudyTask task) {
    tasks.remove(task);
    save();
    notifyListeners();
  }

  void addTask(String title, {int duration = 25, int day = 1}) {
    tasks.add(StudyTask(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: title,
        minutes: duration,
        day: day));
    save();
    notifyListeners();
  }

  void addNote(String title, String content) {
    notes.insert(
        0,
        StudyNote(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            title: title,
            content: content));
    save();
    notifyListeners();
  }

  void removeNote(StudyNote note) {
    if (note.remoteId != null) pendingDeletes.add(note.remoteId!);
    notes.remove(note);
    save();
    notifyListeners();
  }

  void viewRun(Map<String, dynamic> run) {
    result = run;
    notifyListeners();
  }

  int approveTasks() {
    final proposed = (result?['proposed_tasks'] as List? ?? []);
    int count = 0;
    for (final p in proposed) {
      if (!tasks.any((t) => t.title == p['title'] && t.day == p['day'])) {
        tasks.add(StudyTask(
            id: '${DateTime.now().microsecondsSinceEpoch}-$count',
            title: p['title'],
            minutes: p['minutes'] ?? 25,
            day: p['day'] ?? 1));
        count++;
      }
    }
    save();
    notifyListeners();
    return count;
  }

  Map<String, String> get headers {
    final token = hasSupabase
        ? Supabase.instance.client.auth.currentSession?.accessToken
        : null;
    return {
      'Content-Type': 'application/json',
      if (workspaceToken.isNotEmpty) 'X-Workspace-Token': workspaceToken,
      if (token != null) 'Authorization': 'Bearer $token'
    };
  }

  Future<dynamic> request(String method, String path,
      [Map<String, dynamic>? body]) async {
    final uri = Uri.parse('$apiUrl$path');
    final http.Response response;
    if (method == 'POST') {
      response = await _http
          .post(uri, headers: headers, body: jsonEncode(body ?? {}))
          .timeout(const Duration(seconds: 90));
    } else if (method == 'DELETE') {
      response = await _http
          .delete(uri, headers: headers)
          .timeout(const Duration(seconds: 15));
    } else {
      response = await _http
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 15));
    }
    dynamic data;
    try {
      data = jsonDecode(response.body);
    } catch (_) {
      throw Exception(
          'The server returned an unreadable response. Check the API address.');
    }
    if (response.statusCode >= 400) {
      throw Exception(data is Map && data['detail'] is String
          ? data['detail']
          : 'Request failed (${response.statusCode}).');
    }
    return data;
  }

  Future<void> configure(String url) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw Exception(
          'Enter an http:// or https:// API address without credentials or query parameters.');
    }
    final clean = url.trim().replaceAll(RegExp(r'/+$'), '');
    if (clean != apiUrl) {
      apiUrl = clean;
      sessionId = '';
      workspaceToken = '';
      pendingDeletes = [];
      for (final n in notes) {
        n.remoteId = null;
      }
      await save();
      await prefs.setString('baymax.api', apiUrl);
    }
    connecting = true;
    error = '';
    notifyListeners();
    try {
      final health = await request('GET', '/health');
      serverMode = health['demo'] == true ? 'Preview' : 'Live';
    } catch (e) {
      serverMode = null;
      rethrow;
    } finally {
      connecting = false;
      notifyListeners();
    }
  }

  Future<void> run(String message) async {
    if (message.trim().length < 2 || busy) return;
    busy = true;
    error = '';
    lastPrompt = message.trim();
    notifyListeners();
    try {
      final health = await request('GET', '/health');
      serverMode = health['demo'] == true ? 'Preview' : 'Live';
      if (sessionId.isEmpty) {
        final s = await request('POST', '/sessions');
        sessionId = s['session_id'];
        workspaceToken = s['workspace_token'];
        await save();
      }
      for (final id in List<String>.from(pendingDeletes)) {
        await request('DELETE', '/sessions/$sessionId/notes/$id');
        pendingDeletes.remove(id);
        await save();
      }
      for (final note in notes.where((n) => n.remoteId == null)) {
        final n = await request('POST', '/sessions/$sessionId/notes',
            {'title': note.title, 'content': note.content});
        note.remoteId = n['id'];
        await save();
      }
      final data = Map<String, dynamic>.from(await request(
          'POST', '/sessions/$sessionId/run', {
        'message': lastPrompt,
        'mode': mode,
        'minutes_per_day': minutes,
        'days': days
      }));
      data['prompt'] = lastPrompt;
      result = data;
      runs.insert(0, data);
      await save();
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  String exportMarkdown() {
    final b = StringBuffer('# BAYMAX workspace\n\n## Study plan\n');
    for (final t in tasks) {
      b.writeln(
          '- [${t.done ? 'x' : ' '}] Day ${t.day}: ${t.title} (${t.minutes} min)');
    }
    b.writeln('\n## Notes');
    for (final n in notes) {
      b.writeln('\n### ${n.title}\n${n.content}');
    }
    return b.toString();
  }

  @override
  void dispose() {
    _http.close();
    super.dispose();
  }
}
