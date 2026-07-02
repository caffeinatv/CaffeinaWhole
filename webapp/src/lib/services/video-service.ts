import { supabase } from '../supabase';
import { BunnyConfig } from '../config';
import { VideoModel, CommentModel } from '../types';

function parseVideo(json: Record<string, unknown>): VideoModel {
  const bunnyId = json.bunny_video_id as string;
  const tagNames: string[] = [];
  if (Array.isArray(json.video_tags)) {
    for (const vt of json.video_tags as Record<string, unknown>[]) {
      const tags = vt.tags as Record<string, unknown> | null;
      if (tags?.name) tagNames.push(tags.name as string);
    }
  }
  if (Array.isArray(json.tags)) {
    for (const t of json.tags as string[]) tagNames.push(t);
  }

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
    tags: tagNames,
    score: json.score != null ? Number(json.score) : undefined,
    isLiked: false,
    isSaved: false,
  };
}

export async function getExploreVideos(limit = 20, offset = 0): Promise<VideoModel[]> {
  const { data, error } = await supabase
    .from('videos')
    .select('*, video_tags(tag_id, tags(name))')
    .eq('is_published', true)
    .order('published_at', { ascending: false })
    .range(offset, offset + limit - 1);

  if (error) {
    console.error('getExploreVideos error:', error.message);
    return [];
  }
  if (!data) return [];
  return data.map((json) => parseVideo(json as Record<string, unknown>));
}

// ─── LIKE ────────────────────────────────────────────────────────
export async function likeVideo(videoId: string, userId: string | null, sessionId: string): Promise<boolean> {
  const { error: insertError } = await supabase.from('video_likes').insert({
    video_id: videoId,
    user_id: userId,
    session_id: sessionId,
  });

  if (insertError) {
    console.error('likeVideo insert error:', insertError.message);
    return false;
  }

  // Increment counter via RPC
  const { error: rpcError } = await supabase.rpc('increment_video_counter', {
    p_video_id: videoId,
    p_column: 'like_count',
  });

  if (rpcError) {
    console.warn('likeVideo rpc error (non-critical):', rpcError.message);
  }
  return true;
}

export async function unlikeVideo(videoId: string, userId: string | null, sessionId: string): Promise<boolean> {
  let query = supabase.from('video_likes').delete().eq('video_id', videoId);
  if (userId) {
    query = query.eq('user_id', userId);
  } else {
    query = query.eq('session_id', sessionId);
  }
  const { error: deleteError } = await query;

  if (deleteError) {
    console.error('unlikeVideo delete error:', deleteError.message);
    return false;
  }

  // Decrement counter via RPC
  const { error: rpcError } = await supabase.rpc('decrement_video_counter', {
    p_video_id: videoId,
    p_column: 'like_count',
  });

  if (rpcError) {
    console.warn('unlikeVideo rpc error (non-critical):', rpcError.message);
  }
  return true;
}

export async function isVideoLiked(videoId: string, userId: string | null, sessionId: string): Promise<boolean> {
  let query = supabase.from('video_likes').select('id').eq('video_id', videoId);
  if (userId) {
    query = query.eq('user_id', userId);
  } else {
    query = query.eq('session_id', sessionId);
  }
  const { data, error } = await query.maybeSingle();
  if (error) {
    console.warn('isVideoLiked error:', error.message);
    return false;
  }
  return data != null;
}

// ─── COMMENTS ────────────────────────────────────────────────────
export async function getComments(videoId: string, limit = 50, offset = 0): Promise<CommentModel[]> {
  const { data, error } = await supabase
    .from('video_comments')
    .select()
    .eq('video_id', videoId)
    .order('created_at', { ascending: false })
    .range(offset, offset + limit - 1);

  if (error) {
    console.error('getComments error:', error.message);
    return [];
  }
  if (!data) return [];
  return data.map((json) => ({
    id: json.id,
    video_id: json.video_id,
    user_id: json.user_id ?? null,
    session_id: json.session_id ?? null,
    display_name: json.display_name ?? 'Guest',
    content: json.content,
    created_at: json.created_at,
  }));
}

export async function postComment(
  videoId: string,
  content: string,
  userId: string | null,
  sessionId: string,
  displayName = 'Guest'
): Promise<CommentModel | null> {
  const { data, error: insertError } = await supabase
    .from('video_comments')
    .insert({
      video_id: videoId,
      user_id: userId,
      session_id: sessionId,
      display_name: displayName,
      content,
    })
    .select()
    .single();

  if (insertError) {
    console.error('postComment insert error:', insertError.message);
    return null;
  }

  // Increment comment counter
  const { error: rpcError } = await supabase.rpc('increment_video_counter', {
    p_video_id: videoId,
    p_column: 'comment_count',
  });
  if (rpcError) {
    console.warn('postComment rpc error (non-critical):', rpcError.message);
  }

  if (!data) return null;
  return {
    id: data.id,
    video_id: data.video_id,
    user_id: data.user_id ?? null,
    session_id: data.session_id ?? null,
    display_name: data.display_name ?? 'Guest',
    content: data.content,
    created_at: data.created_at,
  };
}

// ─── VIEWS ───────────────────────────────────────────────────────
export async function recordView(
  videoId: string,
  userId: string | null,
  sessionId: string,
  watchDurationMs = 0,
  completed = false
): Promise<void> {
  const { error: insertError } = await supabase.from('video_views').insert({
    video_id: videoId,
    user_id: userId,
    session_id: sessionId,
    watch_duration_ms: watchDurationMs,
    completed,
  });

  if (insertError) {
    // Silently fail for view tracking (same as Flutter)
    return;
  }

  // Increment view counter
  await supabase.rpc('increment_video_counter', {
    p_video_id: videoId,
    p_column: 'view_count',
  });
}

// ─── SAVE ────────────────────────────────────────────────────────
export async function saveVideo(videoId: string, userId: string): Promise<boolean> {
  const { error } = await supabase.from('video_saves').insert({
    video_id: videoId,
    user_id: userId,
  });

  if (error) {
    console.error('saveVideo error:', error.message);
    return false;
  }
  return true;
}

export async function unsaveVideo(videoId: string, userId: string): Promise<boolean> {
  const { error } = await supabase
    .from('video_saves')
    .delete()
    .eq('video_id', videoId)
    .eq('user_id', userId);

  if (error) {
    console.error('unsaveVideo error:', error.message);
    return false;
  }
  return true;
}

export async function isVideoSaved(videoId: string, userId: string): Promise<boolean> {
  const { data, error } = await supabase
    .from('video_saves')
    .select('id')
    .eq('video_id', videoId)
    .eq('user_id', userId)
    .maybeSingle();

  if (error) {
    console.warn('isVideoSaved error:', error.message);
    return false;
  }
  return data != null;
}

// ─── REPORT ──────────────────────────────────────────────────────
export async function reportComment(
  commentId: string,
  reportedSessionId: string | null,
  reporterSessionId: string
): Promise<boolean> {
  const { error } = await supabase.from('content_reports').insert({
    content_type: 'comment',
    content_id: commentId,
    reported_session_id: reportedSessionId,
    reporter_session_id: reporterSessionId,
    reason: 'Flagged as objectionable',
    status: 'pending',
  });

  if (error) {
    console.error('reportComment error:', error.message);
    return false;
  }
  return true;
}
