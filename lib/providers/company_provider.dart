import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/company_repository.dart';

final companyRepositoryProvider = Provider<CompanyRepository>((ref) {
  return CompanyRepository();
});

final companyConfigProvider = StreamProvider<Map<String, dynamic>?>((ref) {
  final repo = ref.read(companyRepositoryProvider);
  return repo.companyConfigStream();
});

final companyControllerProvider = Provider<CompanyRepository>((ref) {
  return ref.read(companyRepositoryProvider);
});
