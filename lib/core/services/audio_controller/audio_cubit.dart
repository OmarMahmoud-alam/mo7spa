/* import 'dart:developer';

import 'package:audio_service/audio_service.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/shared/widgets/video_player.dart';

part 'audio_state.dart';

class AudioCubit extends Cubit<AudioHandler?> {
  AudioCubit() : super(null) {
    initAudioService();
  }
  static AudioCubit get(context) => BlocProvider.of(context);
  VideoAudioHandler? audioHandler;

  /// Initialize AudioService if not already running
  Future<void> initAudioService() async {
    try {
      audioHandler = await AudioService.init(
        builder: () => VideoAudioHandler(),
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'com.yourapp.channel.audio',
          androidNotificationChannelName: 'Video Player',
          androidNotificationOngoing: true,
          androidShowNotificationBadge: true,
        ),
      );

      emit(audioHandler); // store the handler in state
    } catch (e) {
      log('Audio service initialization error: $e', name: 'AudioService');
    }
  }

  /// Stop AudioService
  Future<void> stopAudioService() async {
    await AudioService.stop();
    emit(null);
  }
}
 */
