// AOS26: student group routes (AD-39) for FakeApiClient.

part of 'fake_api_client.dart';

class FakeGroup {
  FakeGroup(this.id, this.name, Iterable<int> studentIds, {this.academyId = 1, this.marks = const {}, this.before})
      : studentIds = {...studentIds};

  final int id;
  final int academyId;
  String name;
  final Set<int> studentIds;

  /// The average of the last 30 days, by student id.
  final Map<int, int> marks;

  /// The average of the 30 days before.
  final int? before;
}

mixin _FakeGroups on _FakeApiBase {
  static final _groupPath = RegExp(r'^/groups/(\d+)$');
  static final _studentGroupPath = RegExp(r'^/students/(\d+)/group$');

  /// None at first, like an academy that has just updated the app.
  final List<FakeGroup> groups = [];

  Map<String, dynamic> _results(Iterable<int> marks, int? before) => {
        'averagePercent': marks.isEmpty ? null : (marks.reduce((a, b) => a + b) / marks.length).round(),
        'beforePercent': before,
        'taken': marks.length,
        'missed': 0,
      };

  /// A student is in one group.
  void _setMembers(FakeGroup group, Iterable<int> ids) {
    for (final g in groups) {
      g.studentIds.removeAll(ids);
    }
    group.studentIds
      ..clear()
      ..addAll(ids);
  }

  http.Response? _routeGroups(String method, String path, Map<String, dynamic> body, FakeAcademy a) {
    final mine = [for (final g in groups) if (g.academyId == a.id) g]..sort((x, y) => x.name.compareTo(y.name));
    final own = [for (final s in students) if (s.academyId == a.id && !s.student.archived) s.student];

    if (method == 'GET' && path == '/groups') {
      return _jsonOk({
        'days': 30,
        'groups': [
          for (final g in mine)
            {'id': g.id, 'name': g.name, 'students': g.studentIds.length, ..._results(g.marks.values, g.before)},
        ],
        'students': [
          for (final s in own)
            {
              'id': s.id,
              'name': s.name,
              'rollNo': s.rollNo,
              'level': s.level,
              'levelName': s.levelName,
              'groupId': mine.where((g) => g.studentIds.contains(s.id)).firstOrNull?.id,
            },
        ],
      });
    }

    final id = _groupPath.firstMatch(path)?.group(1);
    final group = mine.where((g) => '${g.id}' == id).firstOrNull;
    if ((method == 'POST' && path == '/groups') || (method == 'PUT' && id != null)) {
      final name = body['name'] as String;
      List<int> idsIn(String field) => [for (final n in body[field] as List? ?? const []) (n as num).toInt()];
      if (mine.any((g) => g != group && g.name.toLowerCase() == name.toLowerCase())) {
        return _jsonError(409, 'DUPLICATE', 'You already have a group with this name.', field: 'name');
      }
      if (id != null && group == null) return _jsonError(404, ApiErrorCodes.notFound, 'No such group.');
      final saved = group ?? FakeGroup(groups.length + 1, name, const [], academyId: a.id);
      if (group == null) groups.add(saved);
      saved.name = name;
      _setMembers(
        saved,
        body.containsKey('studentIds')
            ? idsIn('studentIds')
            : {...saved.studentIds, ...idsIn('addStudentIds')}.difference({...idsIn('removeStudentIds')}),
      );
      return _jsonOk({
        'group': {'id': saved.id, 'name': name},
      }, group == null ? 201 : 200);
    }

    if (_studentGroupPath.firstMatch(path) case final m? when method == 'PUT') {
      final studentId = int.parse(m.group(1)!);
      final to = (body['groupId'] as num?)?.toInt();
      for (final g in mine) {
        g.id == to ? g.studentIds.add(studentId) : g.studentIds.remove(studentId);
      }
      return _jsonOk({'groupId': to});
    }

    if (id == null) return null;
    if (group == null) return _jsonError(404, ApiErrorCodes.notFound, 'No such group.');
    if (method == 'DELETE') {
      groups.remove(group);
      return http.Response('', 204);
    }
    final members = [for (final s in own) if (group.studentIds.contains(s.id)) s]
      ..sort((x, y) => (group.marks[x.id] ?? 101).compareTo(group.marks[y.id] ?? 101));
    return _jsonOk({
      'group': {
        'days': 30,
        'id': group.id,
        'name': group.name,
        ..._results(group.marks.values, group.before),
        'students': [
          for (final s in members)
            {
              'id': s.id,
              'name': s.name,
              'levelName': s.levelName,
              'status': s.status.wire,
              'statusWords': s.statusWords,
              ..._results([?group.marks[s.id]], null),
            },
        ],
      },
    });
  }
}
