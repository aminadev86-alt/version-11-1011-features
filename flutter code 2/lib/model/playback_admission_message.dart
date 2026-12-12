class PlaybackAdmissionMessage {
  final String title, description;
  const PlaybackAdmissionMessage(this.title, this.description);
  factory PlaybackAdmissionMessage.fromServer(String? message) {
    final value = (message ?? '').trim().toLowerCase();
    if (value.contains('please_get_subscription') ||
        value.contains('subscription required') || value.contains('subscription expired')) {
      return const PlaybackAdmissionMessage('Subscription required',
          'This account needs an active subscription on this service to play this title.');
    }
    if (value.contains('device') && (value.contains('limit') ||
        value.contains('maximum') || value.contains('max_'))) {
      return const PlaybackAdmissionMessage('Device limit reached',
          'Manage your active devices, then try again.');
    }
    return const PlaybackAdmissionMessage('Playback unavailable',
        'We could not confirm playback access. Please try again.');
  }
}
