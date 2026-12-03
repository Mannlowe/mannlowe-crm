import '../../../../core/network/api_client.dart';
import '../../../../core/network/remote_collection.dart';
import '../../domain/entities/feedback.dart';
import '../models/feedback_json.dart';

class FeedbackRemoteDataSource {
  FeedbackRemoteDataSource(ApiClient api)
      : feedback = RemoteCollection(api, 'feedback', decode: FeedbackJson.decode, encode: FeedbackJson.encode);
  final RemoteCollection<Feedback> feedback;
}
