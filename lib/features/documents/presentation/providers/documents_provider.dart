import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../models/user_document_model.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/repositories/document_repository.dart';

final documentRepositoryProvider = Provider<DocumentRepository>((ref) {
  return DocumentRepository();
});

class DocumentsState {
  final bool isLoading;
  final List<UserDocument> documents;
  final String? error;

  const DocumentsState({
    this.isLoading = true,
    this.documents = const [],
    this.error,
  });

  DocumentsState copyWith({
    bool? isLoading,
    List<UserDocument>? documents,
    String? error,
  }) {
    return DocumentsState(
      isLoading: isLoading ?? this.isLoading,
      documents: documents ?? this.documents,
      error: error,
    );
  }
}

class DocumentsController extends StateNotifier<DocumentsState> {
  final DocumentRepository _repository;
  final String? _userId;

  DocumentsController(this._repository, this._userId)
      : super(DocumentsState(isLoading: _userId != null)) {
    if (_userId != null) {
      loadDocuments();
    }
  }

  Future<void> loadDocuments() async {
    if (_userId == null) {
      state = const DocumentsState(isLoading: false, documents: []);
      return;
    }
    try {
      state = state.copyWith(isLoading: true, error: null);
      final documents = await _repository.getUserDocuments();
      state = state.copyWith(isLoading: false, documents: documents, error: null);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<bool> uploadDocument({
    required File file,
    required String title,
    required String fileType,
  }) async {
    try {
      state = state.copyWith(isLoading: true, error: null);
      final newDoc = await _repository.uploadDocument(
        file: file,
        title: title,
        fileType: fileType,
      );
      state = state.copyWith(
        isLoading: false,
        documents: [newDoc, ...state.documents],
        error: null,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<void> deleteDocument(String id, String fileUrl) async {
    try {
      state = state.copyWith(isLoading: true, error: null);
      await _repository.deleteDocument(id, fileUrl);
      final updatedList = state.documents.where((d) => d.id != id).toList();
      state = state.copyWith(isLoading: false, documents: updatedList, error: null);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}

final documentsProvider =
    StateNotifierProvider<DocumentsController, DocumentsState>((ref) {
      final repository = ref.watch(documentRepositoryProvider);
      final userId = ref.watch(authProvider).userId;
      return DocumentsController(repository, userId);
    });
