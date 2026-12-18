import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/property_model.dart';
import '../repositories/property_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

final propertyRepositoryProvider = Provider<PropertyRepository>((ref) {
  return PropertyRepository();
});

enum PropertyListStatus { initial, loading, loaded, error }

class PropertyListState {
  final PropertyListStatus status;
  final List<PropertyModel> properties;
  final String? error;

  const PropertyListState({
    this.status = PropertyListStatus.initial,
    this.properties = const [],
    this.error,
  });

  PropertyListState copyWith({
    PropertyListStatus? status,
    List<PropertyModel>? properties,
    String? error,
  }) =>
      PropertyListState(
        status: status ?? this.status,
        properties: properties ?? this.properties,
        error: error,
      );
}

class PropertyNotifier extends StateNotifier<PropertyListState> {
  final PropertyRepository _repository;

  PropertyNotifier(this._repository) : super(const PropertyListState()) {
    loadProperties();
  }

  void loadProperties() {
    state = state.copyWith(status: PropertyListStatus.loading);
    _repository.getProperties().listen(
      (properties) {
        state = state.copyWith(
          status: PropertyListStatus.loaded,
          properties: properties,
        );
      },
      onError: (error) {
        state = state.copyWith(
          status: PropertyListStatus.error,
          error: error.toString(),
        );
      },
    );
  }

  Future<PropertyModel> addProperty(PropertyModel property) async {
    return _repository.addProperty(property);
  }

  Future<void> updateProperty(PropertyModel property) async {
    await _repository.updateProperty(property);
  }

  Future<void> deleteProperty(String id) async {
    await _repository.deleteProperty(id);
  }

  Future<List<PropertyModel>> searchProperties(String query) async {
    return _repository.searchProperties(query).first;
  }
}

final propertyProvider =
    StateNotifierProvider<PropertyNotifier, PropertyListState>((ref) {
  return PropertyNotifier(ref.read(propertyRepositoryProvider));
});

// For individual property details
final propertyDetailProvider = StreamProvider.family<PropertyModel, String>(
  (ref, id) {
    final repo = ref.read(propertyRepositoryProvider);
    return repo.getPropertyByIdStream(id);
  },
);
