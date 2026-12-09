import 'package:studyhub/models/task_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class TaskService {
  late final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Future<void> Function(String, Map<String, dynamic>)? _updateFields;

  TaskService({
    Future<void> Function(String, Map<String, dynamic>)? updateFields,
  }) : _updateFields = updateFields;

  Future<void> _updateExisting(String taskId, Map<String, dynamic> fields) =>
      _firestore.collection('tasks').doc(taskId).update(fields);

  Future<void> setTaskCompleted(String taskId, bool completed) {
    return (_updateFields ?? _updateExisting)(taskId, {
      'isCompleted': completed,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  Stream<List<TaskModel>> getTasksStream(String userId) {
    return _firestore
        .collection('tasks')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          final tasks =
              snapshot.docs
                  .map(
                    (doc) => TaskModel.fromJson({...doc.data(), 'id': doc.id}),
                  )
                  .toList();
          // Sort in memory while index builds
          tasks.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return tasks;
        });
  }

  Future<List<TaskModel>> getAllTasks(String userId) async {
    try {
      final snapshot =
          await _firestore
              .collection('tasks')
              .where('userId', isEqualTo: userId)
              .orderBy('createdAt', descending: true)
              .get();

      return snapshot.docs
          .map((doc) => TaskModel.fromJson({...doc.data(), 'id': doc.id}))
          .toList();
    } catch (e) {
      print('Error getting tasks: $e');
      return [];
    }
  }

  Future<void> saveTask(TaskModel task) async {
    try {
      await _firestore.collection('tasks').doc(task.id).set(task.toJson());
    } catch (e) {
      print('Error saving task: $e');
      rethrow;
    }
  }

  Future<void> deleteTask(String userId, String taskId) async {
    try {
      await _firestore.collection('tasks').doc(taskId).delete();
    } catch (e) {
      print('Error deleting task: $e');
      rethrow;
    }
  }
}
