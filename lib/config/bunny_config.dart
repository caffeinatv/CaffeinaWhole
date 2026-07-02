class BunnyConfig {
  static const String apiKey = 'b87fb037-7105-4086-a2b94b1f0cee-9a31-44d2';
  static const int libraryId = 606865;
  static const String cdnHostname = 'vz-bf01ee84-2b6.b-cdn.net';

  /// Returns the HLS playlist URL for a given Bunny video ID
  static String getPlaybackUrl(String videoId) {
    return 'https://$cdnHostname/$videoId/playlist.m3u8';
  }

  /// Returns the thumbnail URL for a given Bunny video ID
  static String getThumbnailUrl(String videoId) {
    return 'https://$cdnHostname/$videoId/thumbnail.jpg';
  }
}
