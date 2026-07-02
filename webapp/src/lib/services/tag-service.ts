import { supabase } from '../supabase';
import { TagModel } from '../types';

export async function getAllTags(): Promise<TagModel[]> {
  const { data, error } = await supabase.from('tags').select().order('name');
  if (error) {
    console.error('getAllTags error:', error.message);
    return [];
  }
  if (!data) return [];
  return data.map((json) => ({ id: json.id, name: json.name, isFollowed: false }));
}

export async function getVideoTags(videoId: string): Promise<TagModel[]> {
  const { data, error } = await supabase
    .from('video_tags')
    .select('tag_id, tags(id, name)')
    .eq('video_id', videoId);

  if (error) {
    console.error('getVideoTags error:', error.message);
    return [];
  }
  if (!data) return [];
  return data.map((json) => {
    const tag = json.tags as unknown as { id: number; name: string };
    return { id: tag.id, name: tag.name, isFollowed: false };
  });
}

export async function getFollowedTagIds(userId: string | null, sessionId: string): Promise<number[]> {
  let query = supabase.from('user_followed_tags').select('tag_id');
  if (userId) {
    query = query.eq('user_id', userId);
  } else {
    query = query.eq('session_id', sessionId);
  }
  const { data, error } = await query;
  if (error) {
    console.error('getFollowedTagIds error:', error.message);
    return [];
  }
  if (!data) return [];
  return data.map((row) => row.tag_id as number);
}

export async function followTag(tagId: number, userId: string | null, sessionId: string): Promise<boolean> {
  const { error } = await supabase.from('user_followed_tags').insert({
    tag_id: tagId,
    user_id: userId,
    session_id: sessionId,
  });
  if (error) {
    console.error('followTag error:', error.message);
    return false;
  }
  return true;
}

export async function unfollowTag(tagId: number, userId: string | null, sessionId: string): Promise<boolean> {
  let query = supabase.from('user_followed_tags').delete().eq('tag_id', tagId);
  if (userId) {
    query = query.eq('user_id', userId);
  } else {
    query = query.eq('session_id', sessionId);
  }
  const { error } = await query;
  if (error) {
    console.error('unfollowTag error:', error.message);
    return false;
  }
  return true;
}

export async function hasFollowedTags(userId: string | null, sessionId: string): Promise<boolean> {
  const ids = await getFollowedTagIds(userId, sessionId);
  return ids.length > 0;
}
