import 'package:appwrite/appwrite.dart';
import 'enviroment.dart';
import 'note_model.dart';

class AppwriteService {
  AppwriteService._();
  static final AppwriteService I = AppwriteService._();

  late final Client _client;
  late final Account _account;
  late final Databases _db;
  late final Realtime _realtime;

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    _client = Client()
      ..setEndpoint(Environment.appwritePublicEndpoint)
      ..setProject(Environment.appwriteProjectId);

    _account = Account(_client);
    _db = Databases(_client);
    _realtime = Realtime(_client);

    try {
      await _account.get();
    } catch (_) {
      await _account.createAnonymousSession();
    }

    _initialized = true;
  }

  Future<T> _safe<T>(Future<T> f) async {
    try {
      return await f;
    } on AppwriteException catch (e) {
      final msg = (e.message ?? '').trim();
      throw msg.isNotEmpty ? 'Appwrite: $msg' : 'Appwrite error (${e.code})';
    } catch (e) {
      rethrow;
    }
  }

  Future<List<Note>> listNotes() async {
    final res = await _safe(_db.listDocuments(
      databaseId: Environment.databaseId,
      collectionId: Environment.collectionId,
      queries: [Query.orderDesc(r'$createdAt'), Query.limit(200)],
    ));
    return res.documents.map((d) => Note.fromMap(d.data)).toList();
  }

  Future<Note> createNote({required String title, required String content}) async {
    final doc = await _safe(_db.createDocument(
      databaseId: Environment.databaseId,
      collectionId: Environment.collectionId,
      documentId: ID.unique(),
      data: {'title': title, 'content': content},
      permissions: [
        Permission.read(Role.users()),
        Permission.update(Role.users()),
        Permission.delete(Role.users()),
      ],
    ));
    return Note.fromMap(doc.data);
  }

  Future<Note> updateNote(Note n) async {
    final doc = await _safe(_db.updateDocument(
      databaseId: Environment.databaseId,
      collectionId: Environment.collectionId,
      documentId: n.id,
      data: n.toMap(),
    ));
    return Note.fromMap(doc.data);
  }

  Future<void> deleteNote(String id) async {
    await _safe(_db.deleteDocument(
      databaseId: Environment.databaseId,
      collectionId: Environment.collectionId,
      documentId: id,
    ));
  }

  RealtimeSubscription subscribeNotes(void Function() onChange) {
    final sub = _realtime.subscribe([
      'databases.${Environment.databaseId}.collections.${Environment.collectionId}.documents'
    ]);
    sub.stream.listen((_) => onChange(), onError: (err) {
      // ignore: avoid_print
      print('Realtime error: $err');
    });
    return sub;
  }
}