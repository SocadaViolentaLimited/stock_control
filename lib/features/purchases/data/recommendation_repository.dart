import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../shared/models/recommendation.dart';

class RecommendationRepository {
  final SupabaseClient _client = Supabase.instance.client;

  Future<List<Recommendation>> getRecommendations() async {
    final response = await _client
        .from('purchase_recommendations')
        .select()
        .order('recommended_qty', ascending: false); // Сначала самые дефицитные

    return (response as List).map((json) => Recommendation.fromJson(json)).toList();
  }
}