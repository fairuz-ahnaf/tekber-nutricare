import '../models/expert_models.dart';

abstract interface class ExpertRepository {
  Future<List<ExpertPatient>> patients();
  Future<PatientDetail> detail(ExpertPatient patient, DateTime end);
  Future<ExpertRow> profile();
  Future<void> saveProfile(ExpertRow values);
  Future<void> addExpertise(String name);
  Future<void> startSession(int id);
  Future<void> endSession(int id);
  Future<ExpertRow> saveResume(
    ExpertPatient patient,
    ExpertRow session,
    ResumeInput input, {
    required bool publish,
  });
}
