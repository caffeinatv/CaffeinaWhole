import { supabase } from '../supabase';
import { BunnyConfig } from '../config';
import { VideoModel } from '../types';

function parseVideoFromRpc(json: Record<string, unknown>): VideoModel {
  const bunnyId = json.bunny_video_id as string;
  const tags: string[] = Array.isArray(json.tags) ? (json.tags as string[]) : [];

  return {
    id: json.id as string,
    bunny_video_id: bunnyId,
    playbackUrl: BunnyConfig.getPlaybackUrl(bunnyId),
    thumbnailUrl: BunnyConfig.getThumbnailUrl(bunnyId),
    caption: (json.caption as string) ?? null,
    creator_name: (json.creator_name as string) ?? null,
    creator_id: (json.creator_id as string) ?? null,
    duration_seconds: (json.duration_seconds as number) ?? 0,
    like_count: (json.like_count as number) ?? 0,
    comment_count: (json.comment_count as number) ?? 0,
    view_count: (json.view_count as number) ?? 0,
    published_at: (json.published_at as string) ?? null,
    tags,
    score: json.score != null ? Number(json.score) : undefined,
    isLiked: false,
    isSaved: false,
  };
}

export async function getForYouFeed(
  sessionId: string,
  userId: string | null = null,
  limit = 10,
  offset = 0
): Promise<VideoModel[]> {
  try {
    const { data, error } = await supabase.rpc('get_for_you_feed', {
      p_session_id: sessionId,
      p_user_id: userId,
      p_limit: limit,
      p_offset: offset,
    });

    if (error || !data) {
      console.warn('FeedEngine: RPC failed:', error);
      return fallbackFeed(limit, offset);
    }
    return (data as Record<string, unknown>[]).map(parseVideoFromRpc);
  } catch (e) {
    console.warn('FeedEngine: RPC failed:', e);
    return fallbackFeed(limit, offset);
  }
}

export async function getFollowingFeed(
  sessionId: string,
  userId: string | null = null,
  limit = 10,
  offset = 0
): Promise<VideoModel[]> {
  try {
    const { data, error } = await supabase.rpc('get_following_feed', {
      p_session_id: sessionId,
      p_user_id: userId,
      p_limit: limit,
      p_offset: offset,
    });

    if (error || !data) return [];
    return (data as Record<string, unknown>[]).map(parseVideoFromRpc);
  } catch {
    return [];
  }
}

async function fallbackFeed(limit = 10, offset = 0): Promise<VideoModel[]> {
  try {
    const { data, error } = await supabase
      .from('videos')
      .select()
      .eq('is_published', true)
      .order('published_at', { ascending: false })
      .range(offset, offset + limit - 1);

    if (error || !data) return [];
    return data.map((json) => {
      const r = json as Record<string, unknown>;
      r.tags = [];
      return parseVideoFromRpc(r);
    });
  } catch {
    return [];
  }
}
