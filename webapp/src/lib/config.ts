const CDN_HOSTNAME = process.env.NEXT_PUBLIC_BUNNY_CDN_HOSTNAME || 'vz-bf01ee84-2b6.b-cdn.net';

export const BunnyConfig = {
  cdnHostname: CDN_HOSTNAME,

  getPlaybackUrl(videoId: string): string {
    return `https://${CDN_HOSTNAME}/${videoId}/playlist.m3u8`;
  },

  getThumbnailUrl(videoId: string): string {
    return `https://${CDN_HOSTNAME}/${videoId}/thumbnail.jpg`;
  },
};

export const AppConfig = {
  appName: 'CaffeinaTv',
  tagline: 'Notizie in 60 secondi',
};
