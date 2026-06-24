import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../config/app_config.dart';
import '../network/dio_client.dart';

final appConfigProvider = Provider<AppConfig>(
  (ref) => AppConfig.fromEnvironment(production: true),
);

final dioProvider = Provider<Dio>((ref) {
  final config = ref.watch(appConfigProvider);
  return DioClient.create(config);
});

final eventsFeedBoxProvider = Provider<Box<String>>(
  (ref) => Hive.box<String>('events_feed'),
);

final eventDetailsBoxProvider = Provider<Box<String>>(
  (ref) => Hive.box<String>('event_details'),
);

final categoriesBoxProvider = Provider<Box<String>>(
  (ref) => Hive.box<String>('categories'),
);
